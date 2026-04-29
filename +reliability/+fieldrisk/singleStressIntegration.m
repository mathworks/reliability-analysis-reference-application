function result = singleStressIntegration(altResult, useStress, missionTime, varargin)
% singleStressIntegration Compute failure probability at a single constant stress
%
%   result = singleStressIntegration(altResult, useStress, missionTime)
%   result = singleStressIntegration(altResult, 55, 20000, 'Shape', 2.5)
%
% Inputs:
%   altResult    - Fitted ALT model result (from reliability.acceleration)
%   useStress    - Single stress value (temperature in °C)
%   missionTime  - Mission time
%
% Name-Value Parameters:
%   Shape        - Weibull shape (default: from altResult)
%   Distribution - 'Weibull' or 'Lognormal' (default: 'Weibull')
%   Confidence   - Confidence level (default: 0.90)
%
% Output:
%   result - struct with:
%     .failureProbability - Point estimate
%     .reliability        - 1 - failureProbability
%     .ppm                - Parts per million
%     .characteristicLife - Life at the specified stress
%     .accelerationFactor - AF from highest test temp to use stress
%     .fBounds            - [lower, upper] bounds on failure probability
%     .rBounds            - [lower, upper] bounds on reliability
%
% Example:
%   altRes = reliability.acceleration.arrhenius([], ...
%       'Temperatures', [85 105 125], 'LifeValues', [50000 20000 8000]);
%   r = reliability.fieldrisk.singleStressIntegration(altRes, 55, 20000);
%   fprintf('Failure probability = %.4e (%.0f PPM)\n', r.failureProbability, r.ppm);
%
% See also: reliability.fieldrisk.fieldFailureProbability,
%           reliability.fieldrisk.useConditionProjection,
%           reliability.acceleration.arrhenius

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'altResult', @isstruct);
    addRequired(p, 'useStress', ...
        @(x) isscalar(x) && isnumeric(x));
    addRequired(p, 'missionTime', ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Shape', [], ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Distribution', 'Weibull', ...
        @(x) ismember(x, {'Weibull', 'Lognormal'}));
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, altResult, useStress, missionTime, varargin{:});

    distribution = p.Results.Distribution;
    confidence   = p.Results.Confidence;

    % Resolve shape parameter
    shape = resolveShape(p.Results.Shape, altResult);

    % Validate altResult
    if ~isfield(altResult, 'model')
        error('reliability:fieldrisk:singleStressIntegration:MissingModel', ...
            'altResult must have a .model field (function handle).');
    end

    % --- Characteristic life at use stress ---
    charLife = altResult.model(useStress);

    % --- Failure probability ---
    failureProbability = computeCDF(missionTime, charLife, shape, distribution);
    failureProbability = min(max(failureProbability, 0), 1);

    % --- Acceleration factor ---
    if isfield(altResult, 'temperatures') && ~isempty(altResult.temperatures)
        maxTestStress = max(altResult.temperatures);
        lifeAtTest = altResult.model(maxTestStress);
        accelerationFactor = charLife / lifeAtTest;
    else
        accelerationFactor = NaN;
    end

    % --- Confidence bounds ---
    [fLower, fUpper] = computeFBounds(altResult, useStress, missionTime, ...
        shape, distribution, confidence, k_B);

    % --- Assemble result ---
    result.failureProbability = failureProbability;
    result.reliability        = 1 - failureProbability;
    result.ppm                = failureProbability * 1e6;
    result.characteristicLife = charLife;
    result.accelerationFactor = accelerationFactor;
    result.fBounds            = [fLower, fUpper];
    result.rBounds            = [1 - fUpper, 1 - fLower];
end

%--------------------------------------------------------------------------
function [fLower, fUpper] = computeFBounds(altResult, useStress, missionTime, ...
    shape, distribution, ~, k_B)
% computeFBounds Compute confidence bounds on failure probability

    if isfield(altResult, 'eaBounds') && numel(altResult.eaBounds) == 2 && ...
            isfield(altResult, 'preExponential')
        A = altResult.preExponential;
        T_K = useStress + 273.15;
        lifeLow  = A * exp(altResult.eaBounds(1) / (k_B * T_K));
        lifeHigh = A * exp(altResult.eaBounds(2) / (k_B * T_K));
        lives = sort([lifeLow, lifeHigh]);

        fAtLow  = computeCDF(missionTime, lives(1), shape, distribution);
        fAtHigh = computeCDF(missionTime, lives(2), shape, distribution);

        % Lower life gives higher failure prob
        fLower = min(fAtLow, fAtHigh);
        fUpper = max(fAtLow, fAtHigh);
    else
        charLife = altResult.model(useStress);
        fPt = computeCDF(missionTime, charLife, shape, distribution);
        fLower = fPt;
        fUpper = fPt;
    end

    fLower = min(max(fLower, 0), 1);
    fUpper = min(max(fUpper, 0), 1);
end

%--------------------------------------------------------------------------
function F = computeCDF(t, charLife, shape, distribution)
% computeCDF Compute CDF at time t given life distribution parameters

    if charLife <= 0
        F = 1;
        return;
    end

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
