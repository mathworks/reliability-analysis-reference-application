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

    axHandle   = p.Results.Axes;
    titleStr   = p.Results.Title;

    % --- Create figure/axes ---
    hFig = [];
    if isempty(axHandle)
        hFig = figure('Name', 'Probability Plot', 'NumberTitle', 'off');
        axHandle = axes(hFig);
    end
    probplot(axHandle, distribution, times, censored);
    grid(axHandle, 'on');

    % Restyle failures (blue filled circles) and rename the reference line
    failLine = findobj(axHandle, 'Tag', 'data');
    if ~isempty(failLine)
        failLine.Marker          = 'o';
        failLine.MarkerEdgeColor = 'b';
        failLine.MarkerFaceColor = 'b';
        failLine.MarkerSize      = 5;
        failLine.DisplayName     = 'Failures';
    end
    refLine = findobj(axHandle, 'Tag', 'reference');
    if ~isempty(refLine)
        refLine.DisplayName = 'Quantile Line';
    end

    if isempty(titleStr) || strlength(string(titleStr)) == 0
        title(axHandle, sprintf('%s Probability Plot', distribution));
    else
        title(axHandle, titleStr);
    end
    xlabel(axHandle, 'Time to Failure');

    % Sized for readability on small embedded UIAxes; still looks fine
    % when the function is called standalone on a full figure.
    axHandle.FontSize         = 12;
    axHandle.Title.FontSize   = 13;
    axHandle.XLabel.FontSize  = 12;
    axHandle.YLabel.FontSize  = 12;

    % UIAxes labels minor log ticks (1500, 2000, ...) which collide on
    % narrow embedded axes; rotate them so they remain readable.
    axHandle.XTickLabelRotation = 30;

    legend(axHandle, 'Location', 'southeast', 'FontSize', 11);

    plotData.t        = times;
    plotData.censored = censored;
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
