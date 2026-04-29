function result = sample_size_classical(R, conf, varargin)
%SAMPLE_SIZE_CLASSICAL Compatibility shim: forwards to sampleSize with Method='classical'.
%   result = sample_size_classical(R, conf)
%   result = sample_size_classical(R, conf, 'failures_allowed', 0, ...)

    args = {'Method', 'classical'};

    if nargin >= 3 && isstruct(varargin{1})
        args = [args, convertOptions(varargin{1})];
    elseif nargin >= 3
        args = [args, convertOptions(varargin)];
    end

    result = reliability.stats.sampleSize(R, conf, args{:});

    % Add snake_case aliases
    result.num_failures      = result.numFailures;
    result.test_duration     = result.testDuration;
    result.sample_size       = result.n;
    result.confidence_achieved = result.confidence;
end

function nvPairs = convertOptions(in)
    % Accept struct or cell array of NV pairs
    if isstruct(in)
        opts = in;
    elseif iscell(in)
        opts = struct();
        for k = 1:2:numel(in)-1
            key = lower(in{k});
            key = strrep(key, ' ', '_');
            opts.(key) = in{k+1};
        end
    else
        nvPairs = {};
        return;
    end

    map = { ...
        'num_failures',     'NumFailures'; ...
        'failures_allowed', 'NumFailures'; ...
        'test_duration',    'TestDuration'; ...
        'shape',            'Shape' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end
