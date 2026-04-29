function result = fieldFailureProbability(altResult, stressDistribution, varargin)
% fieldFailureProbability Compute field failure probability by integrating ALT model with stress distribution
%
%   result = fieldFailureProbability(altResult, stressDistribution)
%   result = fieldFailureProbability(altResult, stressDistribution, 'MissionTime', 50000)
%
% Inputs:
%   altResult        - Fitted acceleration model result from reliability.acceleration
%                      (must have .model and .activationEnergy fields, or be an arrhenius result)
%   stressDistribution - Struct defining the field stress distribution:
%     For discrete:  .type='discrete', .values=[T1,T2,...], .probabilities=[p1,p2,...]
%     For normal:    .type='normal', .mean=mu, .std=sigma
%     For lognormal: .type='lognormal', .mu=mu, .sigma=sigma
%     For uniform:   .type='uniform', .lower=a, .upper=b
%
% Name-Value Parameters:
%   MissionTime    - Mission/warranty time (default: 1)
%   Distribution   - Life distribution type at each stress ('Weibull' or 'Lognormal', default: 'Weibull')
%   Shape          - Weibull shape parameter (default: from altResult if available)
%   UseConditionRef - Reference use temperature in °C for the life model (default: 25)
%   NumPoints      - Number of integration points for continuous distributions (default: 100)
%
% Output:
%   result - struct with:
%     .failureProbability  - Overall field failure probability
%     .reliability         - 1 - failureProbability
%     .ppm                 - Parts per million
%     .stressContributions - Contribution to failure from each stress level/bin
%     .effectiveAF         - Effective (weighted) acceleration factor
%     .missionTime         - Mission time used
%     .stressDistribution  - Input stress distribution
%
% Example:
%   altRes = reliability.acceleration.arrhenius([], ...
%       'Temperatures', [85 105 125], 'LifeValues', [50000 20000 8000]);
%   sd = struct('type', 'normal', 'mean', 40, 'std', 10);
%   r = reliability.fieldrisk.fieldFailureProbability(altRes, sd, 'MissionTime', 20000);
%
% See also: reliability.fieldrisk.monteCarloSimulation,
%           reliability.fieldrisk.singleStressIntegration,
%           reliability.acceleration.arrhenius

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'altResult', @isstruct);
    addRequired(p, 'stressDistribution', @isstruct);
    addParameter(p, 'MissionTime', 1, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'Distribution', 'Weibull', ...
        @(x) ismember(x, {'Weibull', 'Lognormal'}));
    addParameter(p, 'Shape', [], ...
        @(x) isscalar(x) && isnumeric(x) && x > 0);
    addParameter(p, 'UseConditionRef', 25, ...
        @(x) isscalar(x) && isnumeric(x));
    addParameter(p, 'NumPoints', 100, ...
        @(x) isscalar(x) && isnumeric(x) && x >= 2);
    parse(p, altResult, stressDistribution, varargin{:});

    missionTime  = p.Results.MissionTime;
    distribution = p.Results.Distribution;
    numPoints    = p.Results.NumPoints;
    shape        = p.Results.Shape;

    % Extract shape from altResult if not provided
    shape = resolveShape(shape, altResult);

    % Validate altResult
    if ~isfield(altResult, 'model')
        error('reliability:fieldrisk:fieldFailureProbability:MissingModel', ...
            'altResult must have a .model field (function handle).');
    end

    % --- Compute stress points and weights ---
    [stressValues, weights] = discretizeStress(stressDistribution, numPoints);

    % --- Compute failure probability at each stress level ---
    nStress = numel(stressValues);
    fProb = zeros(nStress, 1);

    for k = 1:nStress
        charLife = altResult.model(stressValues(k));
        if charLife <= 0
            fProb(k) = 1;
        else
            fProb(k) = computeCDF(missionTime, charLife, shape, distribution);
        end
    end

    % --- Integrate over stress distribution ---
    stressContributions = weights(:) .* fProb(:);
    failureProbability  = sum(stressContributions);
    failureProbability  = min(max(failureProbability, 0), 1);

    % --- Effective acceleration factor ---
    lifeAtRef = altResult.model(p.Results.UseConditionRef);
    weightedLife = sum(weights(:) .* arrayfun(@(s) altResult.model(s), stressValues(:)));
    if weightedLife > 0
        effectiveAF = lifeAtRef / weightedLife;
    else
        effectiveAF = Inf;
    end

    % --- Assemble result ---
    result.failureProbability = failureProbability;
    result.reliability        = 1 - failureProbability;
    result.ppm                = failureProbability * 1e6;
    result.stressContributions = stressContributions;
    result.effectiveAF        = effectiveAF;
    result.missionTime        = missionTime;
    result.stressDistribution = stressDistribution;
end

%--------------------------------------------------------------------------
function [stressValues, weights] = discretizeStress(sd, numPoints)
% discretizeStress Convert stress distribution to discrete points and weights

    switch lower(sd.type)
        case 'discrete'
            stressValues = sd.values(:);
            weights      = sd.probabilities(:);
            if abs(sum(weights) - 1) > 1e-6
                error('reliability:fieldrisk:fieldFailureProbability:BadProbabilities', ...
                    'Discrete probabilities must sum to 1 (got %.6f).', sum(weights));
            end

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
            error('reliability:fieldrisk:fieldFailureProbability:UnknownDistType', ...
                'Unknown stress distribution type ''%s''. Use discrete, normal, lognormal, or uniform.', ...
                sd.type);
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

    % Default shape if nothing available
    shape = 1;
end
