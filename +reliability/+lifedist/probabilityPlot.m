function [hFig, plotData] = probabilityPlot(data, varargin)
% probabilityPlot Create probability plot for lifetime data
%
%   [hFig, plotData] = probabilityPlot(data, 'Weibull')
%   probabilityPlot(times, censored, 'Lognormal')
%   probabilityPlot(..., 'ShowFit', true, 'ShowBounds', true)
%
% Inputs:
%   data         - reliability.utils.ReliabilityData object, OR
%   times        - (Nx1) time-to-event vector (followed by censored)
%   distribution - 'Weibull', 'Lognormal', or 'Exponential'
%
% Name-Value Parameters:
%   ShowFit    - Overlay fitted line (default: true)
%   ShowBounds - Show confidence bounds on fitted line (default: true)
%   Confidence - Confidence level (default: 0.90)
%   Axes       - Existing axes handle (default: create new figure)
%   Title      - Plot title (default: auto-generated)
%
% Output:
%   hFig     - Figure handle (empty if Axes was provided)
%   plotData - struct with plotting coordinates:
%     .time, .plotX, .plotY, .failureIdx, .censoredIdx
%     .fitX, .fitY (if ShowFit)
%     .lowerY, .upperY (if ShowBounds)
%
% Example:
%   t = [100; 200; 150; 300; 250; 180; 220; 280; 320; 160];
%   c = [false; false; true; false; false; true; false; false; false; false];
%   [hFig, pd] = reliability.lifedist.probabilityPlot(t, c, 'Weibull');
%
% See also: reliability.lifedist.fitWeibull, reliability.lifedist.kaplanMeier

    [times, censored, distribution, nvArgs] = parseInputs(data, varargin{:});

    p = inputParser;
    addParameter(p, 'ShowFit', true, @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'ShowBounds', true, @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    addParameter(p, 'Axes', [], @(x) isempty(x) || isgraphics(x, 'axes'));
    addParameter(p, 'Title', '');
    parse(p, nvArgs{:});

    showFit    = logical(p.Results.ShowFit);
    showBounds = logical(p.Results.ShowBounds);
    confidence = p.Results.Confidence;
    axHandle   = p.Results.Axes;
    titleStr   = p.Results.Title;

    % --- Sort data ---
    t = times(:);
    c = censored(:);
    [t, sortIdx] = sort(t);
    c = c(sortIdx);
    n = numel(t);

    % --- Compute plotting positions (adjusted ranks for censored data) ---
    % Use Kaplan-Meier-based plotting positions (median rank via
    % Bernard's approximation on adjusted ranks)
    [plotF, isFailure] = computePlottingPositions(t, c);

    failIdx = find(isFailure);
    censIdx = find(~isFailure);

    % --- Transform coordinates based on distribution ---
    [xAll, yAll, xLabel, yLabel] = transformCoords(t, plotF, distribution);

    % --- Fit distribution for overlay ---
    fitResult = [];
    if showFit || showBounds
        fitResult = fitDistribution(times, censored, distribution, confidence);
    end

    % --- Create figure/axes ---
    hFig = [];
    if isempty(axHandle)
        hFig = figure('Name', 'Probability Plot', 'NumberTitle', 'off');
        axHandle = axes(hFig);
    end

    hold(axHandle, 'on');

    % --- Plot failure points ---
    plot(axHandle, xAll(failIdx), yAll(failIdx), 'bo', ...
        'MarkerSize', 6, 'MarkerFaceColor', 'b', 'DisplayName', 'Failures');

    % --- Plot censored points ---
    if ~isempty(censIdx)
        plot(axHandle, xAll(censIdx), yAll(censIdx), 'r^', ...
            'MarkerSize', 6, 'MarkerFaceColor', 'none', ...
            'DisplayName', 'Censored');
    end

    % --- Overlay fitted line ---
    fitX = []; fitY = [];
    lowerY = []; upperY = [];

    if showFit && ~isempty(fitResult)
        tRange = linspace(min(t)*0.8, max(t)*1.2, 200)';
        fittedF = computeFittedCDF(tRange, distribution, fitResult);

        % Remove endpoints where F=0 or F=1
        validIdx = fittedF > 1e-10 & fittedF < (1 - 1e-10);
        tRange = tRange(validIdx);
        fittedF = fittedF(validIdx);

        [fitX, fitY] = transformCoords(tRange, fittedF, distribution);
        plot(axHandle, fitX, fitY, 'k-', 'LineWidth', 1.5, ...
            'DisplayName', 'Fitted line');
    end

    if showBounds && ~isempty(fitResult)
        if isempty(tRange)
            tRange = linspace(min(t)*0.8, max(t)*1.2, 200)';
        end
        [fLower, fUpper] = computeConfBounds(tRange, distribution, ...
            fitResult, confidence);

        validLow = fLower > 1e-10 & fLower < (1 - 1e-10);
        validUp  = fUpper > 1e-10 & fUpper < (1 - 1e-10);
        validBoth = validLow & validUp;

        tBnd = tRange(validBoth);
        [~, lowerY] = transformCoords(tBnd, fLower(validBoth), distribution);
        [xBnd, upperY] = transformCoords(tBnd, fUpper(validBoth), distribution);

        % Enforce non-crossing after coordinate transform
        tmp = min(lowerY, upperY);
        upperY = max(lowerY, upperY);
        lowerY = tmp;

        plot(axHandle, xBnd, lowerY, 'k--', 'LineWidth', 0.8, ...
            'DisplayName', sprintf('%.0f%% bounds', confidence*100));
        plot(axHandle, xBnd, upperY, 'k--', 'LineWidth', 0.8, ...
            'HandleVisibility', 'off');
    end

    hold(axHandle, 'off');

    % --- Labels and title ---
    xlabel(axHandle, xLabel);
    ylabel(axHandle, yLabel);
    if isempty(titleStr) || strlength(string(titleStr)) == 0
        titleStr = sprintf('%s Probability Plot', distribution);
    end
    title(axHandle, titleStr);
    legend(axHandle, 'Location', 'best');
    grid(axHandle, 'on');

    % --- Assemble plotData ---
    plotData.time        = t;
    plotData.plotX        = xAll;
    plotData.plotY        = yAll;
    plotData.failureIdx  = failIdx;
    plotData.censoredIdx = censIdx;
    plotData.plottingF   = plotF;

    if showFit
        plotData.fitX = fitX;
        plotData.fitY = fitY;
    end
    if showBounds
        plotData.lowerY = lowerY;
        plotData.upperY = upperY;
    end
end

%--------------------------------------------------------------------------
function [plotF, isFailure] = computePlottingPositions(t, c)
% computePlottingPositions Adjusted rank plotting positions for censored data
%   Uses the mean order number / Bernard's approximation approach

    n = numel(t);
    isFailure = ~c;

    % Adjusted rank method (Kaplan-Meier-based plotting positions)
    % For each observation, compute adjusted rank using reverse rank method
    plotF = zeros(n, 1);

    % Compute increment for each failure
    % Adjusted rank increment: (N+1 - prev_rank) / (1 + number_after)
    prevRank = 0;
    for i = 1:n
        if isFailure(i)
            nRemaining = n - i;
            increment = (n + 1 - prevRank) / (1 + nRemaining + 1);
            prevRank = prevRank + increment;
            plotF(i) = prevRank;
        end
    end

    % Assign censored observations the same rank as the preceding failure
    lastFrank = 0;
    for i = 1:n
        if isFailure(i)
            lastFrank = plotF(i);
        else
            plotF(i) = lastFrank;
        end
    end

    % Convert to probability using Bernard's approximation
    % F_i = (rank_i - 0.3) / (N + 0.4)
    plotF = (plotF - 0.3) / (n + 0.4);
    plotF = max(plotF, 1e-10);
    plotF = min(plotF, 1 - 1e-10);
end

%--------------------------------------------------------------------------
function [x, y, xLabel, yLabel] = transformCoords(t, F, distribution)
% transformCoords Transform to probability plot coordinates

    switch lower(distribution)
        case 'weibull'
            x = log(t);
            y = log(-log(1 - F));
            xLabel = 'ln(Time)';
            yLabel = 'ln(-ln(1-F))';
        case 'lognormal'
            x = log(t);
            y = norminv(F);
            xLabel = 'ln(Time)';
            yLabel = 'Normal Quantile';
        case 'exponential'
            x = t;
            y = -log(1 - F);
            xLabel = 'Time';
            yLabel = '-ln(1-F)';
        otherwise
            error('reliability:lifedist:probabilityPlot:UnknownDist', ...
                'Unknown distribution: %s', distribution);
    end
end

%--------------------------------------------------------------------------
function fitResult = fitDistribution(times, censored, distribution, confidence)
% fitDistribution Fit the specified distribution

    switch lower(distribution)
        case 'weibull'
            fitResult = reliability.lifedist.fitWeibull( ...
                times, censored, 'Confidence', confidence);
        case 'lognormal'
            fitResult = reliability.lifedist.fitLognormal( ...
                times, censored, 'Confidence', confidence);
        case 'exponential'
            fitResult = reliability.lifedist.fitExponential( ...
                times, censored, 'Confidence', confidence);
        otherwise
            fitResult = [];
    end
end

%--------------------------------------------------------------------------
function F = computeFittedCDF(t, distribution, fitResult)
% computeFittedCDF Compute CDF from fitted parameters

    switch lower(distribution)
        case 'weibull'
            F = 1 - exp(-(t ./ fitResult.scale).^fitResult.shape);
        case 'lognormal'
            F = normcdf((log(t) - fitResult.mu) ./ fitResult.sigma);
        case 'exponential'
            F = 1 - exp(-fitResult.rate .* t);
    end
end

%--------------------------------------------------------------------------
function [fLower, fUpper] = computeConfBounds(t, distribution, fitResult, confidence)
% computeConfBounds Approximate confidence bounds on CDF using parameter bounds

    switch lower(distribution)
        case 'weibull'
            % Use parameter bound combinations for approximate CDF bounds
            % Lower CDF: higher scale, lower shape -> lower F
            % Upper CDF: lower scale, higher shape -> higher F
            fLower = 1 - exp(-(t ./ fitResult.scaleBounds(2)).^fitResult.shapeBounds(1));
            fUpper = 1 - exp(-(t ./ fitResult.scaleBounds(1)).^fitResult.shapeBounds(2));
        case 'lognormal'
            z = norminv(1 - (1-confidence)/2);
            % Approximate: shift mu by its CI range
            fLower = normcdf((log(t) - fitResult.muBounds(2)) ./ fitResult.sigmaBounds(2));
            fUpper = normcdf((log(t) - fitResult.muBounds(1)) ./ fitResult.sigmaBounds(1));
        case 'exponential'
            % Lower CDF bound uses lower rate, upper uses upper rate
            fLower = 1 - exp(-fitResult.rateBounds(1) .* t);
            fUpper = 1 - exp(-fitResult.rateBounds(2) .* t);
    end

    fLower = max(fLower, 0);
    fUpper = min(fUpper, 1);

    % Ensure lower <= upper
    needSwap = fLower > fUpper;
    if any(needSwap)
        temp = fLower(needSwap);
        fLower(needSwap) = fUpper(needSwap);
        fUpper(needSwap) = temp;
    end
end

%--------------------------------------------------------------------------
function [times, censored, distribution, nvArgs] = parseInputs(data, varargin)
% parseInputs Accept ReliabilityData or (times, censored) followed by distribution

    if isa(data, 'reliability.utils.ReliabilityData')
        times    = data.Time;
        censored = data.Censored;
        if isempty(varargin)
            error('reliability:lifedist:probabilityPlot:MissingDist', ...
                'distribution argument is required.');
        end
        distribution = char(varargin{1});
        nvArgs = varargin(2:end);
    elseif isnumeric(data)
        if numel(varargin) < 2
            error('reliability:lifedist:probabilityPlot:MissingArgs', ...
                'censored and distribution arguments are required.');
        end
        times        = data(:);
        censored     = logical(varargin{1}(:));
        distribution = char(varargin{2});
        nvArgs       = varargin(3:end);
    else
        error('reliability:lifedist:probabilityPlot:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:probabilityPlot:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end
end
