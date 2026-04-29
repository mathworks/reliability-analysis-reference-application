function result = compareDistributions(data, varargin)
% compareDistributions Compare multiple distribution fits using AIC/BIC
%
%   result = compareDistributions(data)
%   result = compareDistributions(times, censored)
%   result = compareDistributions(..., 'Distributions', {'Weibull','Lognormal'})
%   result = compareDistributions(..., 'Confidence', 0.90)
%
% Inputs:
%   data     - reliability.utils.ReliabilityData object, OR
%   times    - (Nx1) time-to-event vector
%   censored - (Nx1) logical censoring indicator (true=censored)
%
% Name-Value Parameters:
%   Distributions - Cell array of distribution names
%                   (default: {'Weibull','Lognormal','Exponential'})
%   Confidence    - Confidence level for parameter bounds (default: 0.90)
%
% Output:
%   result - struct with fields:
%     .fits          - Cell array of individual fit result structs
%     .names         - Distribution names (cell array of char)
%     .AIC           - AIC values (numeric vector)
%     .BIC           - BIC values (numeric vector)
%     .deltaAIC      - Delta AIC relative to best
%     .akaikeWeights - Akaike weights
%     .bestByAIC     - Best distribution name by AIC
%     .bestByBIC     - Best distribution name by BIC
%     .rankingTable  - Summary table sorted by AIC
%
% Example:
%   t = [100; 200; 150; 300; 250; 180; 220; 280; 320; 160];
%   c = [false; false; true; false; false; true; false; false; false; false];
%   comp = reliability.lifedist.compareDistributions(t, c);
%   disp(comp.rankingTable);
%
% See also: reliability.lifedist.fitWeibull, reliability.lifedist.fitLognormal,
%           reliability.lifedist.fitExponential

    [times, censored, nvArgs] = parseInputs(data, varargin{:});

    p = inputParser;
    addParameter(p, 'Distributions', {'Weibull', 'Lognormal', 'Exponential'}, ...
        @(x) iscell(x) && all(cellfun(@(s) ischar(s) || isstring(s), x)));
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, nvArgs{:});

    distNames  = p.Results.Distributions;
    confidence = p.Results.Confidence;
    nDist      = numel(distNames);

    % --- Fit each distribution ---
    fits    = cell(1, nDist);
    aicVals = nan(1, nDist);
    bicVals = nan(1, nDist);
    llVals  = nan(1, nDist);
    fitOK   = false(1, nDist);

    for i = 1:nDist
        try
            switch lower(distNames{i})
                case 'weibull'
                    fits{i} = reliability.lifedist.fitWeibull( ...
                        times, censored, 'Confidence', confidence);
                case 'lognormal'
                    fits{i} = reliability.lifedist.fitLognormal( ...
                        times, censored, 'Confidence', confidence);
                case 'exponential'
                    fits{i} = reliability.lifedist.fitExponential( ...
                        times, censored, 'Confidence', confidence);
                otherwise
                    warning('reliability:lifedist:compareDistributions:UnknownDist', ...
                        'Unknown distribution: %s. Skipping.', distNames{i});
                    continue;
            end
            aicVals(i) = fits{i}.AIC;
            bicVals(i) = fits{i}.BIC;
            llVals(i)  = fits{i}.logLikelihood;
            fitOK(i)   = true;
        catch ME
            warning('reliability:lifedist:compareDistributions:FitFailed', ...
                'Failed to fit %s: %s', distNames{i}, ME.message);
        end
    end

    % --- Compute delta AIC and Akaike weights (over successful fits) ---
    deltaAIC = nan(1, nDist);
    akaikeW  = nan(1, nDist);

    if any(fitOK)
        minAIC = min(aicVals(fitOK));
        deltaAIC(fitOK) = aicVals(fitOK) - minAIC;

        expDelta = exp(-deltaAIC(fitOK) / 2);
        sumExp   = sum(expDelta);
        wTemp    = expDelta / sumExp;

        idx = find(fitOK);
        for j = 1:numel(idx)
            akaikeW(idx(j)) = wTemp(j);
        end
    end

    % --- Best by AIC and BIC ---
    if any(fitOK)
        [~, bestAICidx] = min(aicVals);
        [~, bestBICidx] = min(bicVals);
        bestByAIC = distNames{bestAICidx};
        bestByBIC = distNames{bestBICidx};
    else
        bestByAIC = '';
        bestByBIC = '';
    end

    % --- Ranking table sorted by AIC ---
    [~, sortIdx] = sort(aicVals);
    Distribution  = distNames(sortIdx)';
    AIC           = aicVals(sortIdx)';
    BIC           = bicVals(sortIdx)';
    DeltaAIC      = deltaAIC(sortIdx)';
    AkaikeWeight  = akaikeW(sortIdx)';
    LogLikelihood = llVals(sortIdx)';

    rankingTable = table(Distribution, AIC, BIC, DeltaAIC, AkaikeWeight, ...
        LogLikelihood);

    % --- Assemble result ---
    result.fits          = fits;
    result.names         = distNames;
    result.AIC           = aicVals;
    result.BIC           = bicVals;
    result.deltaAIC      = deltaAIC;
    result.akaikeWeights = akaikeW;
    result.bestByAIC     = bestByAIC;
    result.bestByBIC     = bestByBIC;
    result.rankingTable  = rankingTable;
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
            error('reliability:lifedist:compareDistributions:MissingCensored', ...
                'When passing numeric times, censored indicator is required.');
        end
        times    = data(:);
        censored = logical(varargin{1}(:));
        nvArgs   = varargin(2:end);
    else
        error('reliability:lifedist:compareDistributions:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:compareDistributions:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end
end
