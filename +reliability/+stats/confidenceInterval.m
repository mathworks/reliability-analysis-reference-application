function result = confidenceInterval(x, n, confidence, varargin)
% confidenceInterval Confidence intervals for binomial proportions
%
%   result = confidenceInterval(x, n, confidence)
%   result = confidenceInterval(x, n, confidence, 'Method', 'wilson')
%
%   Computes confidence intervals for a binomial proportion using one of
%   three methods: Clopper-Pearson (exact), Wilson, or Agresti-Coull.
%
% Inputs:
%   x          - Number of successes, must be in [0, n]
%   n          - Total sample size, must be positive integer
%   confidence - Confidence level (e.g., 0.95), must be in (0, 1)
%
% Name-Value Parameters:
%   Method - 'clopper-pearson' (exact), 'wilson', or 'agresti-coull'
%            (default: 'clopper-pearson')
%
% Output:
%   result - struct with:
%     .lower      - Lower bound of the confidence interval
%     .upper      - Upper bound of the confidence interval
%     .estimate   - Point estimate (x/n)
%     .method     - Method used
%     .confidence - Confidence level
%
% Examples:
%   % Exact interval for 3 successes in 20 trials at 95% confidence
%   r = reliability.stats.confidenceInterval(3, 20, 0.95)
%
%   % Wilson interval
%   r = reliability.stats.confidenceInterval(3, 20, 0.95, 'Method', 'wilson')
%
%   % Zero successes
%   r = reliability.stats.confidenceInterval(0, 50, 0.95)
%
% See also reliability.stats.binomialReliability, reliability.stats.sampleSize

    % --- Input Parsing ---
    p = inputParser;
    addRequired(p, 'x', @(v) validateattributes(v, {'numeric'}, ...
        {'scalar', 'nonnegative', 'integer'}, 'confidenceInterval', 'x'));
    addRequired(p, 'n', @(v) validateattributes(v, {'numeric'}, ...
        {'scalar', 'positive', 'integer'}, 'confidenceInterval', 'n'));
    addRequired(p, 'confidence', @(v) validateattributes(v, {'numeric'}, ...
        {'scalar', 'positive', '<', 1}, 'confidenceInterval', 'confidence'));
    addParameter(p, 'Method', 'clopper-pearson', @(v) any(validatestring(v, ...
        {'clopper-pearson', 'wilson', 'agresti-coull'})));
    parse(p, x, n, confidence, varargin{:});

    method = validatestring(p.Results.Method, ...
        {'clopper-pearson', 'wilson', 'agresti-coull'});

    % --- Validate x <= n ---
    if x > n
        error('confidenceInterval:invalidInput', ...
            'Number of successes x (%d) cannot exceed sample size n (%d).', x, n);
    end

    alpha = 1 - confidence;
    phat = x / n;

    % --- Compute interval based on method ---
    switch method
        case 'clopper-pearson'
            [lower, upper] = clopperPearson(x, n, alpha);
        case 'wilson'
            [lower, upper] = wilson(x, n, alpha);
        case 'agresti-coull'
            [lower, upper] = agrestiCoull(x, n, alpha);
    end

    % --- Clamp to [0, 1] ---
    lower = max(0, lower);
    upper = min(1, upper);

    % --- Build result struct ---
    result.lower      = lower;
    result.upper      = upper;
    result.estimate   = phat;
    result.method     = method;
    result.confidence = confidence;
end

function [lower, upper] = clopperPearson(x, n, alpha)
% Clopper-Pearson exact confidence interval using Beta distribution quantiles
    if x == 0
        lower = 0;
    else
        lower = betainv(alpha/2, x, n - x + 1);
    end

    if x == n
        upper = 1;
    else
        upper = betainv(1 - alpha/2, x + 1, n - x);
    end
end

function [lower, upper] = wilson(x, n, alpha)
% Wilson score interval
    z = norminv(1 - alpha/2);
    phat = x / n;
    denom = 1 + z^2 / n;
    center = (phat + z^2 / (2*n)) / denom;
    margin = z * sqrt(phat*(1 - phat)/n + z^2/(4*n^2)) / denom;
    lower = center - margin;
    upper = center + margin;
end

function [lower, upper] = agrestiCoull(x, n, alpha)
% Agresti-Coull interval
    z = norminv(1 - alpha/2);
    ntilde = n + z^2;
    ptilde = (x + z^2/2) / ntilde;
    margin = z * sqrt(ptilde * (1 - ptilde) / ntilde);
    lower = ptilde - margin;
    upper = ptilde + margin;
end
