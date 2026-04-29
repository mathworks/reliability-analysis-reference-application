function [hFig, plotData] = probability_plot(time, censor, distribution, varargin)
%PROBABILITY_PLOT Compatibility shim: forwards to probabilityPlot.
%   [hFig, plotData] = probability_plot(time, censor, distribution)
%   [hFig, plotData] = probability_plot(time, censor, result)
%
%   Accepts old-style positional arguments. If the third argument is a
%   fit result struct (with a .distribution field), extracts the
%   distribution name from it. Forwards to reliability.lifedist.probabilityPlot.

    % If third arg is a fit result struct, extract distribution name
    if isstruct(distribution) && isfield(distribution, 'distribution')
        dist = distribution.distribution;
    else
        dist = distribution;
    end

    [hFig, plotData] = reliability.lifedist.probabilityPlot( ...
        time, double(censor), dist, varargin{:});
end
