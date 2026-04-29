function result = acceleration_factor(T_use, T_stress, params, varargin)
%ACCELERATION_FACTOR Compatibility shim: forwards to accelerationFactor.
%   result = acceleration_factor(T_use, T_stress, params)
%   result = acceleration_factor(T_use, T_stress, params, opts)
%
%   Accepts old-style positional arguments and forwards to
%   reliability.acceleration.accelerationFactor.
%
%   params can be:
%     - A fitted result struct (from arrhenius_fit / arrhenius) — passed
%       directly as the model argument.
%     - A struct with fields like .model, .Ea, .Exponent, .CurrentExponent
%       — unpacked into Name-Value pairs.
%     - A struct with .Ea (and optionally .Ea_se) from the app, with
%       model_type specified in the options struct.

    extraArgs = {};
    if nargin >= 4 && isstruct(varargin{1})
        extraArgs = convertOptions(varargin{1});
    elseif nargin >= 4
        extraArgs = varargin;
    end

    % Determine how to call the new function
    if isstruct(params) && isfield(params, 'activationEnergy')
        % params is a fitted arrhenius result — pass as model
        result = reliability.acceleration.accelerationFactor( ...
            params, T_use, T_stress, extraArgs{:});
    elseif isstruct(params) && isfield(params, 'model')
        % params is an options struct with .model, .Ea, etc.
        modelName = params.model;
        nvArgs = {};
        if isfield(params, 'Ea')
            nvArgs = [nvArgs, {'Ea', params.Ea}];
        end
        if isfield(params, 'Exponent')
            nvArgs = [nvArgs, {'Exponent', params.Exponent}];
        end
        if isfield(params, 'CurrentExponent')
            nvArgs = [nvArgs, {'CurrentExponent', params.CurrentExponent}];
        end
        result = reliability.acceleration.accelerationFactor( ...
            modelName, T_use, T_stress, nvArgs{:}, extraArgs{:});
    elseif isstruct(params) && isfield(params, 'Ea')
        % App-style params: {Ea, Ea_se, ...} with model_type in opts
        modelName = resolveModelType(extraArgs);
        nvArgs = {'Ea', params.Ea};
        if isfield(params, 'Exponent')
            nvArgs = [nvArgs, {'Exponent', params.Exponent}];
        end
        if isfield(params, 'CurrentExponent')
            nvArgs = [nvArgs, {'CurrentExponent', params.CurrentExponent}];
        end
        result = reliability.acceleration.accelerationFactor( ...
            modelName, T_use, T_stress, nvArgs{:});
    elseif ischar(params) || isstring(params)
        % params is a model name string
        result = reliability.acceleration.accelerationFactor( ...
            params, T_use, T_stress, extraArgs{:});
    else
        % Fallback: pass params as-is (model argument)
        result = reliability.acceleration.accelerationFactor( ...
            params, T_use, T_stress, extraArgs{:});
    end

    % Compute AF confidence interval from Ea_se if available
    if isstruct(params) && isfield(params, 'Ea_se') && ~isempty(params.Ea_se)
        kB = 8.617e-5;
        alpha = resolveAlpha(extraArgs);
        z = norminv(1 - alpha/2);
        Ea_lo = params.Ea - z * params.Ea_se;
        Ea_hi = params.Ea + z * params.Ea_se;
        T_use_K = T_use + 273.15;
        T_stress_K = T_stress + 273.15;
        AF_lo = exp((Ea_lo / kB) * (1/T_use_K - 1/T_stress_K));
        AF_hi = exp((Ea_hi / kB) * (1/T_use_K - 1/T_stress_K));
        result.AF_lower = min(AF_lo, AF_hi);
        result.AF_upper = max(AF_lo, AF_hi);
    end

    % Ensure AF_lower / AF_upper always exist
    if ~isfield(result, 'AF_lower')
        result.AF_lower = [];
    end
    if ~isfield(result, 'AF_upper')
        result.AF_upper = [];
    end

    % Add snake_case aliases
    result.stress_use  = result.stressUse;
    result.stress_test = result.stressTest;
end

function nvPairs = convertOptions(opts)
    map = { ...
        'Ea',               'Ea'; ...
        'exponent',         'Exponent'; ...
        'current_exponent', 'CurrentExponent'; ...
        'model_type',       'ModelType'; ...
        'alpha',            'Alpha'; ...
        'temp_unit',        'TempUnit' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end

function modelName = resolveModelType(extraArgs)
%resolveModelType Extract model_type from converted extraArgs cell array.
    modelName = 'arrhenius'; % default
    for k = 1:2:numel(extraArgs)-1
        if strcmpi(extraArgs{k}, 'ModelType')
            raw = extraArgs{k+1};
            if isstring(raw), raw = char(raw); end
            switch lower(raw)
                case 'arrhenius'
                    modelName = 'arrhenius';
                case 'coffinmanson'
                    modelName = 'coffinManson';
                case 'black'
                    modelName = 'black';
                otherwise
                    modelName = lower(raw);
            end
            return;
        end
    end
end

function alpha = resolveAlpha(extraArgs)
%resolveAlpha Extract alpha from converted extraArgs cell array.
    alpha = 0.1; % default
    for k = 1:2:numel(extraArgs)-1
        if strcmpi(extraArgs{k}, 'Alpha')
            alpha = extraArgs{k+1};
            return;
        end
    end
end
