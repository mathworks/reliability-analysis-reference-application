function result = useConditionProjection(altResult, useStress, varargin)
% useConditionProjection Project accelerated test results to use conditions
%
%   result = useConditionProjection(altResult, useStress)
%   result = useConditionProjection(altResult, useStress, 'Confidence', 0.95)
%
% Inputs:
%   altResult - Fitted acceleration model result (from reliability.acceleration)
%   useStress - Use condition stress value (e.g., temperature in °C)
%
% Name-Value Parameters:
%   Shape        - Weibull shape parameter (default: from altResult)
%   Distribution - 'Weibull' or 'Lognormal' (default: 'Weibull')
%   Confidence   - Confidence level (default: 0.90)
%   TimePoints   - Time points for CDF/reliability curve (default: auto-generated)
%   NumPoints    - Number of time points if auto-generated (default: 200)
%
% Output:
%   result - struct with:
%     .useStress          - Use condition stress
%     .characteristicLife - Projected characteristic life at use conditions
%     .lifeBounds         - [lower, upper] confidence bounds on life
%     .medianLife         - Median life (B50)
%     .B1Life             - B1 life (1% failure)
%     .B10Life            - B10 life (10% failure)
%     .MTTF              - Mean time to failure
%     .timePoints         - Time vector for curves
%     .reliability        - Reliability curve R(t)
%     .cdf                - CDF curve F(t) = 1 - R(t)
%     .hazardRate         - Hazard rate h(t)
%     .accelerationFactor - AF from highest test stress to use
%
% Example:
%   altRes = reliability.acceleration.arrhenius([], ...
%       'Temperatures', [85 105 125], 'LifeValues', [50000 20000 8000]);
%   r = reliability.fieldrisk.useConditionProjection(altRes, 40);
%   fprintf('Projected life at 40°C: %.0f hours\n', r.characteristicLife);
%
% See also: reliability.fieldrisk.fieldFailureProbability,
%           reliability.fieldrisk.singleStressIntegration,
%           reliability.acceleration.accelerationFactor

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'altResult', @isstruct);
    addRequired(p, 'useStress', ...
        @(x) isscalar(x) && isnumeric(x));
    addParameter(p, 'Shape', [], ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Distribution', 'Weibull', ...
        @(x) ismember(x, {'Weibull', 'Lognormal'}));
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    addParameter(p, 'TimePoints', [], ...
        @(x) isnumeric(x) && isvector(x));
    addParameter(p, 'NumPoints', 200, ...
        @(x) isscalar(x) && isnumeric(x) && x >= 2);
    parse(p, altResult, useStress, varargin{:});

    distribution = p.Results.Distribution;
    confidence   = p.Results.Confidence;
    numPts       = p.Results.NumPoints;

    % Resolve shape parameter
    shape = resolveShape(p.Results.Shape, altResult);

    % Validate altResult
    if ~isfield(altResult, 'model')
        error('reliability:fieldrisk:useConditionProjection:MissingModel', ...
            'altResult must have a .model field (function handle).');
    end

    % --- Characteristic life at use stress ---
    eta = altResult.model(useStress);

    % --- Confidence bounds on life ---
    lifeBounds = computeLifeBounds(altResult, useStress, confidence, k_B);

    % --- Life metrics (Weibull) ---
    switch distribution
        case 'Weibull'
            medianLife = eta * log(2)^(1 / shape);
            B1Life     = eta * (-log(0.99))^(1 / shape);
            B10Life    = eta * (-log(0.90))^(1 / shape);
            MTTF       = eta * gamma(1 + 1 / shape);
        case 'Lognormal'
            mu_ln = log(eta);
            sigma_ln = 1 / shape;
            medianLife = exp(mu_ln);
            B1Life     = exp(mu_ln + sigma_ln * norminv(0.01));
            B10Life    = exp(mu_ln + sigma_ln * norminv(0.10));
            MTTF       = exp(mu_ln + sigma_ln^2 / 2);
    end

    % --- Time points ---
    if ~isempty(p.Results.TimePoints)
        timePoints = p.Results.TimePoints(:);
    else
        tMax = 3 * eta;
        timePoints = linspace(0, tMax, numPts)';
    end

    % --- Reliability, CDF, hazard curves ---
    nT = numel(timePoints);
    reliabilityCurve = zeros(nT, 1);
    cdfCurve         = zeros(nT, 1);
    hazardCurve      = zeros(nT, 1);

    switch distribution
        case 'Weibull'
            for i = 1:nT
                t = timePoints(i);
                if t <= 0
                    reliabilityCurve(i) = 1;
                    cdfCurve(i) = 0;
                    hazardCurve(i) = 0;
                else
                    reliabilityCurve(i) = exp(-(t / eta)^shape);
                    cdfCurve(i) = 1 - reliabilityCurve(i);
                    hazardCurve(i) = (shape / eta) * (t / eta)^(shape - 1);
                end
            end
        case 'Lognormal'
            mu_ln = log(eta);
            sigma_ln = 1 / shape;
            for i = 1:nT
                t = timePoints(i);
                if t <= 0
                    reliabilityCurve(i) = 1;
                    cdfCurve(i) = 0;
                    hazardCurve(i) = 0;
                else
                    cdfCurve(i) = normcdf(log(t), mu_ln, sigma_ln);
                    reliabilityCurve(i) = 1 - cdfCurve(i);
                    pdf_t = normpdf(log(t), mu_ln, sigma_ln) / t;
                    if reliabilityCurve(i) > 0
                        hazardCurve(i) = pdf_t / reliabilityCurve(i);
                    else
                        hazardCurve(i) = Inf;
                    end
                end
            end
    end

    % --- Acceleration factor from highest test stress to use ---
    if isfield(altResult, 'temperatures') && ~isempty(altResult.temperatures)
        maxTestStress = max(altResult.temperatures);
        lifeAtTest = altResult.model(maxTestStress);
        accelerationFactor = eta / lifeAtTest;
    else
        accelerationFactor = NaN;
    end

    % --- Assemble result ---
    result.useStress          = useStress;
    result.useShape           = shape;
    result.characteristicLife = eta;
    result.lifeBounds         = lifeBounds;
    result.medianLife         = medianLife;
    result.B1Life             = B1Life;
    result.B10Life            = B10Life;
    result.MTTF              = MTTF;
    result.timePoints         = timePoints;
    result.reliability        = reliabilityCurve;
    result.cdf                = cdfCurve;
    result.hazardRate         = hazardCurve;
    result.accelerationFactor = accelerationFactor;
end

%--------------------------------------------------------------------------
function bounds = computeLifeBounds(altResult, useStress, ~, k_B)
% computeLifeBounds Compute confidence bounds on projected life

    if isfield(altResult, 'eaBounds') && numel(altResult.eaBounds) == 2 && ...
            isfield(altResult, 'preExponential')
        A = altResult.preExponential;
        T_K = useStress + 273.15;
        lifeLow  = A * exp(altResult.eaBounds(1) / (k_B * T_K));
        lifeHigh = A * exp(altResult.eaBounds(2) / (k_B * T_K));
        bounds = sort([lifeLow, lifeHigh]);
    else
        eta = altResult.model(useStress);
        bounds = [eta, eta];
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
