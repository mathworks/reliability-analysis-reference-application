function result = sampleSize(reliability, confidence, varargin)
% sampleSize Determine sample size for reliability demonstration testing
%
%   result = sampleSize(reliability, confidence)
%   result = sampleSize(reliability, confidence, 'Method', 'classical', ...)
%
%   Computes the minimum sample size required to demonstrate a target
%   reliability at a specified confidence level using either classical
%   (chi-square) or Bayesian (Beta-Binomial) methods.
%
% Inputs:
%   reliability - Target reliability (e.g., 0.99), must be in (0, 1)
%   confidence  - Confidence level (e.g., 0.90), must be in (0, 1)
%
% Name-Value Parameters:
%   Method        - 'classical' (chi-square) or 'bayesian' (default: 'classical')
%   NumFailures   - Allowable number of failures (default: 0)
%   TestDuration  - Test duration relative to design life (default: 1.0)
%   Shape         - Weibull shape parameter for test duration adjustment (default: 1)
%   PriorAlpha    - Bayesian prior alpha for Beta distribution (default: 1)
%   PriorBeta     - Bayesian prior beta for Beta distribution (default: 1)
%
% Output:
%   result - struct with fields:
%     .n            - Required sample size
%     .reliability  - Target reliability
%     .confidence   - Confidence level
%     .method       - Method used
%     .numFailures  - Allowable failures
%     .testDuration - Test duration ratio
%
% Examples:
%   % Demonstrate R=0.99 at 90% confidence with zero failures
%   r = reliability.stats.sampleSize(0.99, 0.90)
%
%   % Allow 1 failure
%   r = reliability.stats.sampleSize(0.99, 0.90, 'NumFailures', 1)
%
%   % Bayesian with informative prior
%   r = reliability.stats.sampleSize(0.99, 0.90, 'Method', 'bayesian', ...
%       'PriorAlpha', 2, 'PriorBeta', 1)
%
%   % Accelerated test at 1.5x design life with Weibull shape=2
%   r = reliability.stats.sampleSize(0.99, 0.90, 'TestDuration', 1.5, 'Shape', 2)
%
% See also reliability.stats.zeroFailureTest, reliability.stats.binomialReliability

    % --- Input Parsing ---
    p = inputParser;
    addRequired(p, 'reliability', @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive', '<', 1}, 'sampleSize', 'reliability'));
    addRequired(p, 'confidence', @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive', '<', 1}, 'sampleSize', 'confidence'));
    addParameter(p, 'Method', 'classical', @(x) any(validatestring(x, ...
        {'classical', 'bayesian'})));
    addParameter(p, 'NumFailures', 0, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'nonnegative', 'integer'}, 'sampleSize', 'NumFailures'));
    addParameter(p, 'TestDuration', 1.0, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'sampleSize', 'TestDuration'));
    addParameter(p, 'Shape', 1, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'sampleSize', 'Shape'));
    addParameter(p, 'PriorAlpha', 1, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'sampleSize', 'PriorAlpha'));
    addParameter(p, 'PriorBeta', 1, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'sampleSize', 'PriorBeta'));
    parse(p, reliability, confidence, varargin{:});

    method       = validatestring(p.Results.Method, {'classical', 'bayesian'});
    numFailures  = p.Results.NumFailures;
    testDuration = p.Results.TestDuration;
    shape        = p.Results.Shape;
    priorAlpha   = p.Results.PriorAlpha;
    priorBeta    = p.Results.PriorBeta;

    % --- Adjust reliability for test duration ---
    if testDuration ~= 1.0
        effectiveReliability = reliability^((1/testDuration)^shape);
    else
        effectiveReliability = reliability;
    end

    % --- Compute sample size ---
    switch method
        case 'classical'
            n = classicalSampleSize(effectiveReliability, confidence, numFailures);
        case 'bayesian'
            n = bayesianSampleSize(effectiveReliability, confidence, ...
                numFailures, priorAlpha, priorBeta);
    end

    % --- Build result struct ---
    result.n            = n;
    result.reliability  = reliability;
    result.confidence   = confidence;
    result.method       = method;
    result.numFailures  = numFailures;
    result.testDuration = testDuration;
end

function n = classicalSampleSize(reliability, confidence, numFailures)
% Classical chi-square based sample size determination
    if numFailures == 0
        n = ceil(log(1 - confidence) / log(reliability));
    else
        chi2val = chi2inv(confidence, 2 * (numFailures + 1));
        n = ceil(chi2val / (2 * (-log(reliability))));
    end
end

function n = bayesianSampleSize(reliability, confidence, numFailures, priorAlpha, priorBeta)
% Bayesian Beta-Binomial sample size determination
%   With k failures in n tests, posterior is Beta(priorAlpha + n - k, priorBeta + k).
%   We need P(p >= reliability | data) >= confidence.
%   P(p >= reliability) = 1 - betacdf(reliability, a_post, b_post)
    k = numFailures;
    n = 1;
    maxIter = 1e6;
    for n = 1:maxIter
        aPost = priorAlpha + n - k;
        bPost = priorBeta + k;
        if aPost <= 0
            continue;
        end
        probAbove = 1 - betacdf(reliability, aPost, bPost);
        if probAbove >= confidence
            return;
        end
    end
    warning('sampleSize:convergence', ...
        'Bayesian method did not converge within %d iterations.', maxIter);
end
