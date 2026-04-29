function result = sensitivityAnalysis(altResult, stressDistribution, varargin)
% sensitivityAnalysis Sensitivity analysis to identify critical risk drivers
%
%   result = sensitivityAnalysis(altResult, stressDistribution)
%   result = sensitivityAnalysis(altResult, stressDistribution, 'PerturbPct', 20)
%
% Inputs:
%   altResult          - Fitted ALT model result (from reliability.acceleration)
%   stressDistribution - Stress distribution struct (same as fieldFailureProbability)
%
% Name-Value Parameters:
%   MissionTime     - Mission time (default: 1)
%   Shape           - Weibull shape (default: from altResult)
%   Distribution    - 'Weibull' or 'Lognormal' (default: 'Weibull')
%   PerturbPct      - Perturbation percentage for one-at-a-time sensitivity (default: 10)
%   NumSimulations  - Monte Carlo simulations per scenario (default: 5000)
%   Parameters      - Cell of parameter names to analyze
%                      (default: {'Ea', 'Shape', 'MissionTime', 'StressMean'})
%
% Output:
%   result - struct with:
%     .parameters         - Parameter names analyzed
%     .baselineRisk       - Baseline failure probability
%     .sensitivities      - Struct array with fields per parameter:
%       .name             - Parameter name
%       .baseValue        - Baseline value
%       .perturbedValue   - Perturbed value (high)
%       .perturbedRisk    - Risk at perturbed value (high)
%       .percentChange    - Percent change in risk from baseline
%       .elasticity       - (% change in risk) / (% change in parameter)
%     .ranking            - Parameters ranked by |elasticity|
%     .tornadoData        - Data for tornado diagram [lowRisk, highRisk] per param
%
% Example:
%   altRes = reliability.acceleration.arrhenius([], ...
%       'Temperatures', [85 105 125], 'LifeValues', [50000 20000 8000]);
%   sd = struct('type', 'normal', 'mean', 40, 'std', 10);
%   r = reliability.fieldrisk.sensitivityAnalysis(altRes, sd, 'MissionTime', 20000);
%
% See also: reliability.fieldrisk.fieldFailureProbability,
%           reliability.fieldrisk.monteCarloSimulation

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'altResult', @isstruct);
    addRequired(p, 'stressDistribution', @isstruct);
    addParameter(p, 'MissionTime', 1, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Shape', [], ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Distribution', 'Weibull', ...
        @(x) ismember(x, {'Weibull', 'Lognormal'}));
    addParameter(p, 'PerturbPct', 10, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'NumSimulations', 5000, ...
        @(x) isscalar(x) && isnumeric(x) && x >= 1);
    addParameter(p, 'Parameters', {{'Ea', 'Shape', 'MissionTime', 'StressMean'}}, ...
        @iscell);
    parse(p, altResult, stressDistribution, varargin{:});

    missionTime  = p.Results.MissionTime;
    distribution = p.Results.Distribution;
    perturbPct   = p.Results.PerturbPct;
    paramNames   = p.Results.Parameters;

    % Unwrap cell if nested
    if isscalar(paramNames) && iscell(paramNames{1})
        paramNames = paramNames{1};
    end

    % Resolve shape parameter
    shape = resolveShape(p.Results.Shape, altResult);

    % --- Compute baseline risk ---
    baseResult = reliability.fieldrisk.fieldFailureProbability(altResult, ...
        stressDistribution, ...
        'MissionTime', missionTime, ...
        'Distribution', distribution, ...
        'Shape', shape);
    baselineRisk = baseResult.failureProbability;

    % --- Sensitivity for each parameter ---
    nParams = numel(paramNames);
    sensitivities = struct('name', {}, 'baseValue', {}, 'perturbedValue', {}, ...
        'perturbedRisk', {}, 'percentChange', {}, 'elasticity', {});
    tornadoData = zeros(nParams, 2); % [lowRisk, highRisk]

    for k = 1:nParams
        paramName = paramNames{k};
        [baseVal, riskLow, riskHigh] = perturbAndCompute( ...
            paramName, altResult, stressDistribution, ...
            missionTime, shape, distribution, perturbPct, k_B);

        if baselineRisk > 0
            pctChangeHigh = (riskHigh - baselineRisk) / baselineRisk * 100;
        else
            pctChangeHigh = 0;
        end

        elasticity = pctChangeHigh / perturbPct;

        sensitivities(k).name           = paramName;
        sensitivities(k).baseValue      = baseVal;
        sensitivities(k).perturbedValue = baseVal * (1 + perturbPct / 100);
        sensitivities(k).perturbedRisk  = riskHigh;
        sensitivities(k).percentChange  = pctChangeHigh;
        sensitivities(k).elasticity     = elasticity;

        tornadoData(k, :) = [riskLow, riskHigh];
    end

    % --- Rank by |elasticity| ---
    absElast = abs([sensitivities.elasticity]);
    [~, sortIdx] = sort(absElast, 'descend');
    ranking = paramNames(sortIdx);

    % --- Assemble result ---
    result.parameters    = paramNames;
    result.baselineRisk  = baselineRisk;
    result.sensitivities = sensitivities;
    result.ranking       = ranking;
    result.tornadoData   = tornadoData;
end

%--------------------------------------------------------------------------
function [baseVal, riskLow, riskHigh] = perturbAndCompute( ...
    paramName, altResult, stressDistribution, missionTime, shape, distribution, perturbPct, k_B)
% perturbAndCompute Perturb a single parameter and compute risk at low/high values

    factorLow  = 1 - perturbPct / 100;
    factorHigh = 1 + perturbPct / 100;

    switch paramName
        case 'Ea'
            baseVal = altResult.activationEnergy;
            riskLow  = computeWithEa(altResult, stressDistribution, ...
                baseVal * factorLow, missionTime, shape, distribution, k_B);
            riskHigh = computeWithEa(altResult, stressDistribution, ...
                baseVal * factorHigh, missionTime, shape, distribution, k_B);

        case 'Shape'
            baseVal = shape;
            riskLow  = computeRisk(altResult, stressDistribution, ...
                missionTime, baseVal * factorLow, distribution);
            riskHigh = computeRisk(altResult, stressDistribution, ...
                missionTime, baseVal * factorHigh, distribution);

        case 'MissionTime'
            baseVal = missionTime;
            riskLow  = computeRisk(altResult, stressDistribution, ...
                missionTime * factorLow, shape, distribution);
            riskHigh = computeRisk(altResult, stressDistribution, ...
                missionTime * factorHigh, shape, distribution);

        case 'StressMean'
            baseVal = extractStressMean(stressDistribution);
            sdLow  = shiftStressMean(stressDistribution, factorLow);
            sdHigh = shiftStressMean(stressDistribution, factorHigh);
            riskLow  = computeRisk(altResult, sdLow, missionTime, shape, distribution);
            riskHigh = computeRisk(altResult, sdHigh, missionTime, shape, distribution);

        otherwise
            baseVal  = NaN;
            riskLow  = NaN;
            riskHigh = NaN;
    end
end

%--------------------------------------------------------------------------
function risk = computeRisk(altResult, stressDistribution, missionTime, shape, distribution)
% computeRisk Wrapper to compute field failure probability

    r = reliability.fieldrisk.fieldFailureProbability(altResult, stressDistribution, ...
        'MissionTime', missionTime, 'Shape', shape, 'Distribution', distribution);
    risk = r.failureProbability;
end

%--------------------------------------------------------------------------
function risk = computeWithEa(altResult, stressDistribution, Ea_new, missionTime, shape, distribution, k_B)
% computeWithEa Compute risk with a perturbed activation energy

    altMod = altResult;
    A = altResult.preExponential;
    altMod.activationEnergy = Ea_new;
    altMod.model = @(T_celsius) A .* exp(Ea_new ./ (k_B .* (T_celsius + 273.15)));

    r = reliability.fieldrisk.fieldFailureProbability(altMod, stressDistribution, ...
        'MissionTime', missionTime, 'Shape', shape, 'Distribution', distribution);
    risk = r.failureProbability;
end

%--------------------------------------------------------------------------
function mu = extractStressMean(sd)
% extractStressMean Get the central tendency of the stress distribution

    switch lower(sd.type)
        case 'discrete'
            mu = sum(sd.values(:) .* sd.probabilities(:));
        case 'normal'
            mu = sd.mean;
        case 'lognormal'
            mu = exp(sd.mu + sd.sigma^2 / 2);
        case 'uniform'
            mu = (sd.lower + sd.upper) / 2;
        otherwise
            mu = NaN;
    end
end

%--------------------------------------------------------------------------
function sd = shiftStressMean(sd, factor)
% shiftStressMean Shift the mean of a stress distribution by a multiplicative factor

    switch lower(sd.type)
        case 'discrete'
            currentMean = sum(sd.values(:) .* sd.probabilities(:));
            shift = currentMean * (factor - 1);
            sd.values = sd.values + shift;
        case 'normal'
            sd.mean = sd.mean * factor;
        case 'lognormal'
            shift = log(factor);
            sd.mu = sd.mu + shift;
        case 'uniform'
            mid = (sd.lower + sd.upper) / 2;
            halfRange = (sd.upper - sd.lower) / 2;
            newMid = mid * factor;
            sd.lower = newMid - halfRange;
            sd.upper = newMid + halfRange;
    end
end

%--------------------------------------------------------------------------
function shape = resolveShape(shape, altResult)
% resolveShape Extract shape parameter from altResult if not explicitly given

    if ~isempty(shape)
        return;
    end

    if isfield(altResult, 'fitsAtEachTemp') && ~isempty(altResult.fitsAtEachTemp)
        shapes = zeros(numel(altResult.fitsAtEachTemp), 1);
        for k = 1:numel(altResult.fitsAtEachTemp)
            fit_k = altResult.fitsAtEachTemp{k};
            if isfield(fit_k, 'shape')
                shapes(k) = fit_k.shape;
            else
                shapes(k) = NaN;
            end
        end
        shapes = shapes(~isnan(shapes));
        if ~isempty(shapes)
            shape = mean(shapes);
            return;
        end
    end

    shape = 1;
end
