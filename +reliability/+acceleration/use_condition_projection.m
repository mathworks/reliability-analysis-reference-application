function result = use_condition_projection(altResult, temp, varargin)
%USE_CONDITION_PROJECTION Compatibility shim: forwards to fieldrisk.useConditionProjection.
%   result = use_condition_projection(altResult, temp)
%   result = use_condition_projection(altResult, temp, opts)
%   result = use_condition_projection(altResult, temp, 'Shape', 2, ...)
%
%   Accepts old-style arguments and forwards to
%   reliability.fieldrisk.useConditionProjection(altResult, useStress, ...).

    percentiles = [];
    extraArgs = {};
    if nargin >= 3 && isstruct(varargin{1})
        [extraArgs, percentiles] = convertOptions(varargin{1}, altResult);
    elseif nargin >= 3
        extraArgs = varargin;
    end

    % The app passes temperature in Kelvin, but the core's altResult.model
    % expects Celsius (it adds 273.15 internally).  Convert K → C to avoid
    % double conversion.  Also convert altResult.temperatures (stored in K
    % by the arrhenius_fit shim) so the core's AF calculation is correct.
    tempC = temp;
    altResultC = altResult;
    if temp > 200  % Kelvin input detected
        tempC = temp - 273.15;
    end
    if isfield(altResultC, 'temperatures') && all(altResultC.temperatures > 200)
        altResultC.temperatures = altResultC.temperatures - 273.15;
    end

    result = reliability.fieldrisk.useConditionProjection(altResultC, tempC, extraArgs{:});

    % Add snake_case aliases
    result.characteristic_life  = result.characteristicLife;
    result.life_bounds          = result.lifeBounds;
    result.median_life          = result.medianLife;
    result.use_stress           = result.useStress;
    result.use_shape            = result.useShape;
    result.use_scale            = result.characteristicLife;
    result.acceleration_factor  = result.accelerationFactor;
    result.hazard_rate          = result.hazardRate;
    result.time_points          = result.timePoints;
    if isfield(result, 'B1Life'),  result.b1_life  = result.B1Life;  end
    if isfield(result, 'B10Life'), result.b10_life  = result.B10Life; end
    if isfield(result, 'MTTF'),    result.mttf      = result.MTTF;    end

    % Compute percentile lives (B-lives) from Weibull inverse CDF
    if isempty(percentiles)
        percentiles = [0.001, 0.01, 0.05, 0.10, 0.50];
    end
    eta   = result.characteristicLife;
    beta  = result.useShape;
    result.percentile_lives = eta .* (-log(1 - percentiles(:))).^(1 / beta);

    % Add function handles for reliability/unreliability at arbitrary time
    % R(t) = exp(-(t/η)^β)  — Weibull survival function at use conditions
    result.reliability_at_time   = @(t) exp(-(t ./ eta).^beta);
    result.unreliability_at_time = @(t) 1 - exp(-(t ./ eta).^beta);
end

function [nvPairs, percentiles] = convertOptions(opts, altResult)
    percentiles = [];

    % Resolve use_shape: may be numeric or a string method name
    if isfield(opts, 'use_shape')
        val = opts.use_shape;
        if isnumeric(val) && isscalar(val) && val > 0
            opts.shape = val;
        elseif ischar(val) || isstring(val)
            opts.shape = resolveShapeMethod(val, altResult);
        end
        opts = rmfield(opts, 'use_shape');
    end

    % Convert alpha to Confidence (confidence = 1 - alpha)
    if isfield(opts, 'alpha')
        opts.confidence = 1 - opts.alpha;
        opts = rmfield(opts, 'alpha');
    end

    % Extract percentiles for post-processing (not a core parameter)
    if isfield(opts, 'percentiles')
        percentiles = opts.percentiles;
        opts = rmfield(opts, 'percentiles');
    end

    map = { ...
        'shape',        'Shape'; ...
        'distribution', 'Distribution'; ...
        'confidence',   'Confidence'; ...
        'time_points',  'TimePoints'; ...
        'num_points',   'NumPoints' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end

function shape = resolveShapeMethod(method, altResult)
% resolveShapeMethod Resolve a string shape method to a numeric value
    shapes = extractShapes(altResult);
    if isempty(shapes)
        shape = 1;  % fallback
        return;
    end
    switch lower(char(method))
        case {'common', 'mean'}
            shape = mean(shapes);
        case 'min'
            shape = min(shapes);
        case 'max'
            shape = max(shapes);
        otherwise
            shape = mean(shapes);
    end
end

function shapes = extractShapes(altResult)
% extractShapes Get shape values from per-temperature fits
    shapes = [];
    if isfield(altResult, 'fitsAtEachTemp') && ~isempty(altResult.fitsAtEachTemp)
        for k = 1:numel(altResult.fitsAtEachTemp)
            fitK = altResult.fitsAtEachTemp{k};
            if isstruct(fitK) && isfield(fitK, 'shape')
                shapes(end+1) = fitK.shape; %#ok<AGROW>
            end
        end
    end
end
