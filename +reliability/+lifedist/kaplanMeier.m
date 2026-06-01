function result = kaplanMeier(data, varargin)
% kaplanMeier Kaplan-Meier non-parametric survival estimation
%
%   result = kaplanMeier(data)
%   result = kaplanMeier(times, censored)
%   result = kaplanMeier(..., 'Confidence', 0.95)
%
% Inputs:
%   data     - reliability.utils.ReliabilityData object, OR
%   times    - (Nx1) time-to-event vector
%   censored - (Nx1) logical censoring indicator (true=censored)
%
% Name-Value Parameters:
%   Confidence - Confidence level for survival bounds (default: 0.95)
%
% Output:
%   result - struct with fields:
%     .time           - Unique event (failure) times
%     .survival       - Survival probability at each time
%     .lower          - Lower confidence bound (Greenwood)
%     .upper          - Upper confidence bound (Greenwood)
%     .atRisk         - Number at risk at each event time
%     .events         - Number of events (failures) at each time
%     .censored       - Number censored at each time
%     .medianSurvival - Median survival time (where S(t) crosses 0.5)
%     .confidence     - Confidence level used
%
% Example:
%   t = [100; 200; 150; 300; 250; 180; 220];
%   c = [false; false; true; false; false; true; false];
%   km = reliability.lifedist.kaplanMeier(t, c);
%   stairs(km.time, km.survival);
%
% See also: reliability.lifedist.fitWeibull, reliability.lifedist.probabilityPlot

    [times, censored, nvArgs] = parseInputs(data, varargin{:});

    p = inputParser;
    addParameter(p, 'Confidence', 0.95, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, nvArgs{:});
    confidence = p.Results.Confidence;

    % --- Survival + Greenwood CI via toolbox (ecdf with 'Censoring') ---
    n = numel(times);
    if all(censored)
        result.time           = max(times);
        result.survival       = 1;
        result.lower          = 1;
        result.upper          = 1;
        result.atRisk         = n;
        result.events         = 0;
        result.censored       = n;
        result.medianSurvival = NaN;
        result.confidence     = confidence;
        return;
    end

    [outSurv, outTime, outLower, outUpper] = ecdf(times, ...
        'Censoring', censored, 'Function', 'survivor', 'alpha', 1 - confidence);

    % Drop leading duplicate (ecdf emits S=1 at min(t))
    outTime  = outTime(2:end);
    outSurv  = outSurv(2:end);
    outLower = outLower(2:end);
    outUpper = outUpper(2:end);

    % Replace NaN bounds with the survival value (degenerate CI at endpoints)
    nanLo = isnan(outLower); outLower(nanLo) = outSurv(nanLo);
    nanHi = isnan(outUpper); outUpper(nanHi) = outSurv(nanHi);

    % --- Per-event-time at-risk / events / censored counts ---
    [sortedT, sortIdx] = sort(times(:));
    sortedC = censored(sortIdx);
    nEvents     = zeros(numel(outTime), 1);
    nCensored   = zeros(numel(outTime), 1);
    atRiskCount = zeros(numel(outTime), 1);
    for i = 1:numel(outTime)
        atRiskCount(i) = sum(sortedT >= outTime(i));
        mask           = (sortedT == outTime(i));
        nEvents(i)     = sum(mask & ~sortedC);
        nCensored(i)   = sum(mask &  sortedC);
    end

    % --- Median survival ---
    belowHalf = find(outSurv <= 0.5, 1, 'first');
    if isempty(belowHalf)
        medianSurvival = NaN; % survival never drops to 0.5
    else
        medianSurvival = outTime(belowHalf);
    end

    % --- Assemble result ---
    result.time           = outTime;
    result.survival       = outSurv;
    result.lower          = outLower;
    result.upper          = outUpper;
    result.atRisk         = atRiskCount;
    result.events         = nEvents;
    result.censored       = nCensored;
    result.medianSurvival = medianSurvival;
    result.confidence     = confidence;
end

%--------------------------------------------------------------------------
function [times, censored, nvArgs] = parseInputs(data, varargin)
% parseInputs Accept ReliabilityData object or (times, censored) pair

    if isa(data, 'reliability.utils.ReliabilityData')
        times    = data.Time;
        censored = data.Censored;
        nvArgs   = varargin;
    elseif isnumeric(data)
        if isempty(varargin)
            error('reliability:lifedist:kaplanMeier:MissingCensored', ...
                'When passing numeric times, censored indicator is required.');
        end
        times    = data(:);
        censored = logical(varargin{1}(:));
        nvArgs   = varargin(2:end);
    else
        error('reliability:lifedist:kaplanMeier:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:kaplanMeier:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end
end
