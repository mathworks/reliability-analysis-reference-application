function result = confidence_interval(x, n, varargin)
%CONFIDENCE_INTERVAL Compatibility shim: forwards to confidenceInterval.
%   result = confidence_interval(x, n)
%   result = confidence_interval(x, n, 'method', 'wilson', 'confidence', 0.95)
%   result = confidence_interval(x, n, options)
%
%   Accepts old-style calling conventions and forwards to
%   reliability.stats.confidenceInterval(x, n, confidence, 'Method', ...).

    % Parse old-style arguments: may be Name-Value pairs or an options struct
    [conf, method] = parseOldArgs(varargin{:});

    args = {};
    if ~isempty(method)
        args = {'Method', method};
    end

    result = reliability.stats.confidenceInterval(x, n, conf, args{:});

    % Add aliases the app expects
    result.point_estimate = result.estimate;
    result.width          = result.upper - result.lower;
end

function [conf, method] = parseOldArgs(varargin)
    conf   = 0.90;   % default
    method = '';

    if nargin == 0
        return;
    end

    % Single struct argument
    if nargin == 1 && isstruct(varargin{1})
        opts = varargin{1};
        if isfield(opts, 'confidence'), conf   = opts.confidence; end
        if isfield(opts, 'method'),     method = opts.method;     end
        return;
    end

    % Name-Value pairs (case-insensitive keys)
    k = 1;
    while k <= nargin
        key = lower(varargin{k});
        switch key
            case 'confidence'
                conf = varargin{k+1};   k = k + 2;
            case 'method'
                method = varargin{k+1}; k = k + 2;
            otherwise
                k = k + 1;
        end
    end
end
