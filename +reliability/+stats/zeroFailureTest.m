function result = zeroFailureTest(reliability, confidence, varargin)
% zeroFailureTest Plan a zero-failure reliability demonstration test
%
%   result = zeroFailureTest(reliability, confidence)
%   result = zeroFailureTest(reliability, confidence, 'DesignLife', 1000, ...)
%
%   Plans a zero-failure demonstration test by computing the minimum sample
%   size required to demonstrate the target reliability at the given
%   confidence level, with optional Weibull shape adjustment for
%   accelerated testing.
%
% Inputs:
%   reliability - Target reliability (e.g., 0.99), must be in (0, 1)
%   confidence  - Confidence level (e.g., 0.90), must be in (0, 1)
%
% Name-Value Parameters:
%   DesignLife    - Design life in time units (default: 1)
%   TestDuration  - Planned test duration per unit (default: same as DesignLife)
%   Shape         - Weibull shape parameter (default: 1, exponential)
%   Units         - String for time units (default: 'hours')
%
% Output:
%   result - struct with:
%     .n                   - Required sample size
%     .testDuration        - Test duration per unit
%     .totalTestTime       - n * testDuration
%     .reliability         - Demonstrated reliability
%     .confidence          - Confidence level
%     .accelerationBenefit - Sample size ratio (baseline/actual) if test > design life
%
% Examples:
%   % Basic zero-failure test plan
%   r = reliability.stats.zeroFailureTest(0.99, 0.90)
%
%   % With design life and extended test duration
%   r = reliability.stats.zeroFailureTest(0.99, 0.90, ...
%       'DesignLife', 1000, 'TestDuration', 1500, 'Shape', 2, 'Units', 'hours')
%
% See also reliability.stats.sampleSize, reliability.stats.binomialReliability

    % --- Input Parsing ---
    p = inputParser;
    addRequired(p, 'reliability', @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive', '<', 1}, 'zeroFailureTest', 'reliability'));
    addRequired(p, 'confidence', @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive', '<', 1}, 'zeroFailureTest', 'confidence'));
    addParameter(p, 'DesignLife', 1, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'zeroFailureTest', 'DesignLife'));
    addParameter(p, 'TestDuration', [], @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'zeroFailureTest', 'TestDuration'));
    addParameter(p, 'Shape', 1, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive'}, 'zeroFailureTest', 'Shape'));
    addParameter(p, 'Units', 'hours', @(x) validateattributes(x, {'char', 'string'}, ...
        {'scalartext'}, 'zeroFailureTest', 'Units'));
    parse(p, reliability, confidence, varargin{:});

    designLife   = p.Results.DesignLife;
    testDuration = p.Results.TestDuration;
    shape        = p.Results.Shape;
    units        = char(p.Results.Units);

    if isempty(testDuration)
        testDuration = designLife;
    end

    % --- Compute duration ratio ---
    durationRatio = testDuration / designLife;

    % --- Adjust reliability for test duration using Weibull model ---
    % If testing longer than design life, effective reliability per test is higher
    % effective_reliability = reliability^((1/durationRatio)^shape)
    if durationRatio ~= 1.0
        effectiveReliability = reliability^((1/durationRatio)^shape);
    else
        effectiveReliability = reliability;
    end

    % --- Sample size for zero failures (classical) ---
    n = ceil(log(1 - confidence) / log(effectiveReliability));

    % --- Baseline sample size (no acceleration) ---
    nBaseline = ceil(log(1 - confidence) / log(reliability));

    % --- Acceleration benefit ---
    if durationRatio > 1.0
        accelerationBenefit = nBaseline / n;
    else
        accelerationBenefit = 1.0;
    end

    % --- Build result struct ---
    result.n                   = n;
    result.testDuration        = testDuration;
    result.totalTestTime       = n * testDuration;
    result.reliability         = reliability;
    result.confidence          = confidence;
    result.designLife          = designLife;
    result.shape               = shape;
    result.units               = units;
    result.accelerationBenefit = accelerationBenefit;
end
