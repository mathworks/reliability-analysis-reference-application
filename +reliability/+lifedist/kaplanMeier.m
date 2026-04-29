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

    z = norminv(1 - (1 - confidence)/2);

    % --- Sort data ---
    t = times(:);
    c = censored(:);
    [t, sortIdx] = sort(t);
    c = c(sortIdx);

    n = numel(t);

    % --- Find unique times and classify events/censored at each ---
    allTimes = unique(t);
    nTimes = numel(allTimes);

    eventTimes  = zeros(nTimes, 1);
    nEvents     = zeros(nTimes, 1);
    nCensAtTime = zeros(nTimes, 1);

    for i = 1:nTimes
        mask = (t == allTimes(i));
        eventTimes(i)  = allTimes(i);
        nEvents(i)     = sum(mask & ~c);
        nCensAtTime(i) = sum(mask & c);
    end

    % --- Kaplan-Meier estimator ---
    atRisk  = zeros(nTimes, 1);
    surv    = zeros(nTimes, 1);
    cumRisk = n; % running count of subjects at risk

    % Greenwood cumulative sum for variance
    greenwoodSum = zeros(nTimes, 1);
    Sprev = 1;

    % Only keep time points where events occur for the KM curve,
    % but censored-only times affect the at-risk count
    keepIdx = false(nTimes, 1);

    for i = 1:nTimes
        atRisk(i) = cumRisk;
        d_i = nEvents(i);
        c_i = nCensAtTime(i);

        if d_i > 0
            Sprev = Sprev * (1 - d_i / cumRisk);
            keepIdx(i) = true;
        end
        surv(i) = Sprev;

        % Greenwood term (only add for event times)
        if d_i > 0 && cumRisk > d_i
            if i == 1
                greenwoodSum(i) = d_i / (cumRisk * (cumRisk - d_i));
            else
                greenwoodSum(i) = greenwoodSum(i-1) + d_i / (cumRisk * (cumRisk - d_i));
            end
        else
            if i == 1
                greenwoodSum(i) = 0;
            else
                greenwoodSum(i) = greenwoodSum(i-1);
            end
        end

        cumRisk = cumRisk - d_i - c_i;
    end

    % --- Confidence bounds (Greenwood pointwise) ---
    SE = surv .* sqrt(greenwoodSum);
    lower = max(0, surv - z .* SE);
    upper = min(1, surv + z .* SE);

    % --- Filter to event times only for output ---
    if any(keepIdx)
        outTime     = eventTimes(keepIdx);
        outSurv     = surv(keepIdx);
        outLower    = lower(keepIdx);
        outUpper    = upper(keepIdx);
        outAtRisk   = atRisk(keepIdx);
        outEvents   = nEvents(keepIdx);
        outCensored = nCensAtTime(keepIdx);
    else
        % No failures: return single point
        outTime     = max(t);
        outSurv     = 1;
        outLower    = 1;
        outUpper    = 1;
        outAtRisk   = n;
        outEvents   = 0;
        outCensored = sum(c);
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
    result.atRisk         = outAtRisk;
    result.events         = outEvents;
    result.censored       = outCensored;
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
