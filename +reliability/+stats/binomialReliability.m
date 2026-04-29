function result = binomialReliability(failures, total, varargin)
% binomialReliability Compute binomial reliability metrics
%
%   result = binomialReliability(failures, total)
%   result = binomialReliability(failures, total, 'Confidence', 0.90)
%
%   Computes point estimates and confidence bounds for reliability based on
%   binomial test data (number of failures out of total units tested).
%   Uses the Clopper-Pearson exact method for confidence intervals.
%
% Inputs:
%   failures - Number of failures, must be in [0, total]
%   total    - Total number of units tested, must be positive integer
%
% Name-Value Parameters:
%   Confidence - Confidence level (default: 0.90), must be in (0, 1)
%
% Output:
%   result - struct with:
%     .reliability       - Point estimate R = 1 - failures/total
%     .unreliability     - Point estimate F = failures/total
%     .lowerReliability  - Lower confidence bound on reliability
%     .upperReliability  - Upper confidence bound on reliability
%     .confidence        - Confidence level used
%     .failures          - Input failures
%     .total             - Input total
%     .ppm               - Parts per million (unreliability * 1e6)
%     .dpmo              - Defects per million opportunities
%
% Examples:
%   % No failures in 100 units
%   r = reliability.stats.binomialReliability(0, 100)
%
%   % 2 failures in 500 units at 95% confidence
%   r = reliability.stats.binomialReliability(2, 500, 'Confidence', 0.95)
%
% See also reliability.stats.confidenceInterval, reliability.stats.sampleSize

    % --- Input Parsing ---
    p = inputParser;
    addRequired(p, 'failures', @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'nonnegative', 'integer'}, 'binomialReliability', 'failures'));
    addRequired(p, 'total', @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive', 'integer'}, 'binomialReliability', 'total'));
    addParameter(p, 'Confidence', 0.90, @(x) validateattributes(x, {'numeric'}, ...
        {'scalar', 'positive', '<', 1}, 'binomialReliability', 'Confidence'));
    parse(p, failures, total, varargin{:});

    confidence = p.Results.Confidence;

    % --- Validate failures <= total ---
    if failures > total
        error('binomialReliability:invalidInput', ...
            'Number of failures (%d) cannot exceed total (%d).', failures, total);
    end

    % --- Point estimates ---
    unreliability = failures / total;
    reliabilityEst = 1 - unreliability;

    % --- Clopper-Pearson interval on unreliability ---
    alpha = 1 - confidence;

    % Lower bound on unreliability
    if failures == 0
        lowerUnreliability = 0;
    else
        lowerUnreliability = betainv(alpha/2, failures, total - failures + 1);
    end

    % Upper bound on unreliability
    if failures == total
        upperUnreliability = 1;
    else
        upperUnreliability = betainv(1 - alpha/2, failures + 1, total - failures);
    end

    % --- Transform to reliability bounds ---
    lowerReliability = 1 - upperUnreliability;
    upperReliability = 1 - lowerUnreliability;

    % --- Clamp to [0, 1] ---
    lowerReliability = max(0, lowerReliability);
    upperReliability = min(1, upperReliability);

    % --- Parts per million ---
    ppm  = unreliability * 1e6;
    dpmo = ppm;  % For binomial, DPMO equals PPM

    % --- Build result struct ---
    result.reliability      = reliabilityEst;
    result.unreliability    = unreliability;
    result.lowerReliability = lowerReliability;
    result.upperReliability = upperReliability;
    result.confidence       = confidence;
    result.failures         = failures;
    result.total            = total;
    result.ppm              = ppm;
    result.dpmo             = dpmo;
end
