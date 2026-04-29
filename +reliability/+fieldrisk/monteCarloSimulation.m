function result = monteCarloSimulation(altResult, stressDistribution, varargin)
% monteCarloSimulation Monte Carlo simulation for field failure risk with uncertainty
%
%   result = monteCarloSimulation(altResult, stressDistribution)
%   result = monteCarloSimulation(altResult, stressDistribution, 'NumSimulations', 10000)
%
% Inputs:
%   altResult          - Fitted ALT model result (from reliability.acceleration)
%   stressDistribution - Stress distribution struct (same as fieldFailureProbability)
%
% Name-Value Parameters:
%   NumSimulations  - Number of Monte Carlo iterations (default: 10000)
%   MissionTime     - Mission time (default: 1)
%   Shape           - Weibull shape (default: from altResult)
%   Distribution    - 'Weibull' or 'Lognormal' (default: 'Weibull')
%   BootstrapCI     - Confidence level for bootstrap CI (default: 0.90)
%   Seed            - Random seed for reproducibility (default: none)
%   UseConditionRef - Reference use temperature in °C (default: 25)
%   EaUncertainty   - Std dev of Ea uncertainty in eV (default: estimated from altResult)
%   ShapeUncertainty - Std dev of shape parameter uncertainty (default: 0)
%
% Output:
%   result - struct with:
%     .meanFailureProbability   - Mean failure probability across simulations
%     .medianFailureProbability - Median failure probability
%     .ciLower                  - Lower confidence bound
%     .ciUpper                  - Upper confidence bound
%     .ppmMean                  - Mean PPM
%     .ppmBounds                - [lower, upper] PPM bounds
%     .failureProbabilities     - Full vector of simulation results
%     .numSimulations           - Number of simulations
%     .confidence               - Confidence level
%     .convergenceDiagnostic    - Running mean showing convergence
%
% Example:
%   altRes = reliability.acceleration.arrhenius([], ...
%       'Temperatures', [85 105 125], 'LifeValues', [50000 20000 8000]);
%   sd = struct('type', 'normal', 'mean', 40, 'std', 10);
%   r = reliability.fieldrisk.monteCarloSimulation(altRes, sd, ...
%       'MissionTime', 20000, 'NumSimulations', 5000, 'Seed', 42);
%
% See also: reliability.fieldrisk.fieldFailureProbability,
%           reliability.fieldrisk.sensitivityAnalysis

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'altResult', @isstruct);
    addRequired(p, 'stressDistribution', @isstruct);
    addParameter(p, 'NumSimulations', 10000, ...
        @(x) isscalar(x) && isnumeric(x) && x >= 1);
    addParameter(p, 'MissionTime', 1, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Shape', [], ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Distribution', 'Weibull', ...
        @(x) ismember(x, {'Weibull', 'Lognormal'}));
    addParameter(p, 'BootstrapCI', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    addParameter(p, 'Seed', [], ...
        @(x) isscalar(x) && isnumeric(x));
    addParameter(p, 'UseConditionRef', 25, ...
        @(x) isscalar(x) && isnumeric(x));
    addParameter(p, 'EaUncertainty', [], ...
        @(x) isscalar(x) && isnumeric(x) && x >= 0);
    addParameter(p, 'ShapeUncertainty', 0, ...
        @(x) isscalar(x) && isnumeric(x) && x >= 0);
    parse(p, altResult, stressDistribution, varargin{:});

    nSim         = round(p.Results.NumSimulations);
    missionTime  = p.Results.MissionTime;
    distribution = p.Results.Distribution;
    ciLevel      = p.Results.BootstrapCI;
    shapeSE      = p.Results.ShapeUncertainty;

    % Set random seed if specified
    if ~isempty(p.Results.Seed)
        rng(p.Results.Seed);
    end

    % Resolve shape parameter
    shape = resolveShape(p.Results.Shape, altResult);

    % Resolve Ea uncertainty
    eaSE = resolveEaUncertainty(p.Results.EaUncertainty, altResult, ciLevel);

    % Validate altResult
    if ~isfield(altResult, 'model') || ~isfield(altResult, 'activationEnergy')
        error('reliability:fieldrisk:monteCarloSimulation:MissingFields', ...
            'altResult must have .model and .activationEnergy fields.');
    end

    Ea_hat = altResult.activationEnergy;
    A_hat  = altResult.preExponential;

    % --- Discretize stress distribution ---
    [stressValues, weights] = discretizeStress(stressDistribution, 100);
    nStress = numel(stressValues);

    % --- Monte Carlo loop ---
    failProbs = zeros(nSim, 1);

    for i = 1:nSim
        % Sample perturbed Ea
        Ea_i = Ea_hat + eaSE * randn();

        % Sample perturbed shape
        if shapeSE > 0
            shape_i = shape + shapeSE * randn();
            shape_i = max(shape_i, 0.1); % ensure positive
        else
            shape_i = shape;
        end

        % Build perturbed model: life(T) = A * exp(Ea_i / (k_B * T_K))
        pFieldSum = 0;
        for j = 1:nStress
            T_K = stressValues(j) + 273.15;
            life_j = A_hat * exp(Ea_i / (k_B * T_K));

            if life_j <= 0
                F_j = 1;
            else
                F_j = computeCDF(missionTime, life_j, shape_i, distribution);
            end
            pFieldSum = pFieldSum + weights(j) * F_j;
        end

        failProbs(i) = min(max(pFieldSum, 0), 1);
    end

    % --- Compute statistics ---
    sortedProbs = sort(failProbs);
    alphaCI = 1 - ciLevel;
    idxLower = max(1, floor(alphaCI / 2 * nSim));
    idxUpper = min(nSim, ceil((1 - alphaCI / 2) * nSim));

    ciLower = sortedProbs(idxLower);
    ciUpper = sortedProbs(idxUpper);

    % Convergence diagnostic: running mean
    convergence = cumsum(failProbs) ./ (1:nSim)';

    % --- Assemble result ---
    result.meanFailureProbability   = mean(failProbs);
    result.medianFailureProbability = median(failProbs);
    result.ciLower                  = ciLower;
    result.ciUpper                  = ciUpper;
    result.ppmMean                  = mean(failProbs) * 1e6;
    result.ppmBounds                = [ciLower, ciUpper] * 1e6;
    result.failureProbabilities     = failProbs;
    result.numSimulations           = nSim;
    result.confidence               = ciLevel;
    result.convergenceDiagnostic    = convergence;
end

%--------------------------------------------------------------------------
function eaSE = resolveEaUncertainty(eaSE_input, altResult, ciLevel)
% resolveEaUncertainty Estimate Ea standard error from altResult bounds

    if ~isempty(eaSE_input)
        eaSE = eaSE_input;
        return;
    end

    if isfield(altResult, 'eaBounds') && numel(altResult.eaBounds) == 2
        conf = ciLevel;
        if isfield(altResult, 'confidence')
            conf = altResult.confidence;
        end
        z = norminv(1 - (1 - conf) / 2);
        eaSE = (altResult.eaBounds(2) - altResult.eaBounds(1)) / (2 * z);
        eaSE = max(eaSE, 0);
    else
        eaSE = 0;
    end
end

%--------------------------------------------------------------------------
function [stressValues, weights] = discretizeStress(sd, numPoints)
% discretizeStress Convert stress distribution to discrete points and weights

    switch lower(sd.type)
        case 'discrete'
            stressValues = sd.values(:);
            weights      = sd.probabilities(:);

        case 'normal'
            lo = sd.mean - 4 * sd.std;
            hi = sd.mean + 4 * sd.std;
            stressValues = linspace(lo, hi, numPoints)';
            weights = normpdf(stressValues, sd.mean, sd.std);
            weights = weights / sum(weights);

        case 'lognormal'
            lo = exp(sd.mu - 4 * sd.sigma);
            hi = exp(sd.mu + 4 * sd.sigma);
            stressValues = linspace(lo, hi, numPoints)';
            weights = lognpdf(stressValues, sd.mu, sd.sigma);
            weights = weights / sum(weights);

        case 'uniform'
            stressValues = linspace(sd.lower, sd.upper, numPoints)';
            weights = ones(numPoints, 1) / numPoints;

        otherwise
            error('reliability:fieldrisk:monteCarloSimulation:UnknownDistType', ...
                'Unknown stress distribution type ''%s''.', sd.type);
    end
end

%--------------------------------------------------------------------------
function F = computeCDF(t, charLife, shape, distribution)
% computeCDF Compute CDF at time t given life distribution parameters

    switch distribution
        case 'Weibull'
            F = 1 - exp(-(t / charLife)^shape);
        case 'Lognormal'
            mu_ln = log(charLife);
            F = normcdf(log(t), mu_ln, 1/shape);
        otherwise
            F = 1 - exp(-(t / charLife)^shape);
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
