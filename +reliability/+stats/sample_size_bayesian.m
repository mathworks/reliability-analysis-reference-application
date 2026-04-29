function result = sample_size_bayesian(R, conf, varargin)
%SAMPLE_SIZE_BAYESIAN Compatibility shim: forwards to sampleSize with Method='bayesian'.
%   result = sample_size_bayesian(R, conf)
%   result = sample_size_bayesian(R, conf, 'prior_alpha', 2, 'prior_beta', 1, ...)

    args = {'Method', 'bayesian'};
    priorAlpha = 1;
    priorBeta  = 1;

    if nargin >= 3 && isstruct(varargin{1})
        [extra, priorAlpha, priorBeta] = convertOptions(varargin{1});
        args = [args, extra];
    elseif nargin >= 3
        [extra, priorAlpha, priorBeta] = convertOptions(varargin);
        args = [args, extra];
    end

    result = reliability.stats.sampleSize(R, conf, args{:});

    % Add snake_case aliases
    result.num_failures          = result.numFailures;
    result.test_duration         = result.testDuration;
    result.sample_size           = result.n;
    result.confidence_achieved   = result.confidence;
    result.prior_mean_reliability = priorAlpha / (priorAlpha + priorBeta);
end

function [nvPairs, pAlpha, pBeta] = convertOptions(in)
    pAlpha = 1; pBeta = 1;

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

    if isfield(opts, 'prior_alpha'), pAlpha = opts.prior_alpha; end
    if isfield(opts, 'prior_beta'),  pBeta  = opts.prior_beta;  end

    map = { ...
        'num_failures',     'NumFailures'; ...
        'failures_allowed', 'NumFailures'; ...
        'test_duration',    'TestDuration'; ...
        'shape',            'Shape'; ...
        'prior_alpha',      'PriorAlpha'; ...
        'prior_beta',       'PriorBeta' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end
