function result = arrhenius_fit(time, censor, temp, varargin)
%ARRHENIUS_FIT Compatibility shim: forwards to arrhenius.
%   result = arrhenius_fit(time, censor, temp)
%   result = arrhenius_fit(time, censor, temp, opts)
%   result = arrhenius_fit(time, censor, temp, 'Distribution', 'Weibull', ...)
%
%   Accepts old-style positional arguments (time, censor, temperature) and
%   builds a struct-array input for reliability.acceleration.arrhenius.
%   If time/censor/temp are cell arrays (one cell per temperature group),
%   each cell is treated as a separate temperature group. If they are plain
%   vectors, temp should be a scalar or a vector the same length as time.

    % Collect extra Name-Value args from opts struct or varargin
    extraArgs = {};
    if nargin >= 4 && isstruct(varargin{1})
        extraArgs = convertOptions(varargin{1});
    elseif nargin >= 4
        extraArgs = varargin;
    end

    % Build struct-array input expected by arrhenius()
    if iscell(time) && iscell(censor) && isnumeric(temp)
        % Cell-array interface: one cell per temperature group
        nGroups = numel(time);
        dataArr = struct('temperature', {}, 'times', {}, 'censored', {});
        for k = 1:nGroups
            dataArr(k).temperature = temp(k);
            dataArr(k).times       = time{k}(:);
            dataArr(k).censored    = double(censor{k}(:));
        end
        result = reliability.acceleration.arrhenius(dataArr, extraArgs{:});
    else
        % Flat vectors: build ReliabilityData with StressLevel
        data = reliability.utils.ReliabilityData( ...
            time(:), logical(censor(:)), 'StressLevel', temp(:));
        result = reliability.acceleration.arrhenius(data, extraArgs{:});
    end

    % Add snake_case aliases
    result.activation_energy = result.activationEnergy;
    result.pre_exponential   = result.preExponential;
    result.ea_bounds         = result.eaBounds;
    result.r_squared         = result.rSquared;
    result.temp_kelvin       = result.tempKelvin;
    result.life_values       = result.lifeValues;

    % --- Additional fields expected by the app ---

    % SE derived from confidence bounds: SE = (upper - lower) / (2*z)
    conf = result.confidence;
    z = norminv((1 + conf) / 2);

    % Activation energy SE and CI
    result.ea_se  = (result.eaBounds(2) - result.eaBounds(1)) / (2 * z);
    result.ea_ci  = result.eaBounds;

    % Intercept (ln A) and its SE/CI
    result.intercept    = result.intercept;  % already set by core
    result.intercept_se = (result.interceptBounds(2) - result.interceptBounds(1)) / (2 * z);
    result.intercept_ci = result.interceptBounds;

    % Fit quality
    result.rmse        = sqrt(mean(result.residuals.^2));
    result.convergence = 'Converged';  % linear regression always converges

    % Counts
    result.n_stress_levels = numel(result.temperatures);
    result.n_observations  = result.nObservations;
    result.n_failures      = result.nFailures;

    % Per-temperature shape and scale estimates + SE
    nTemps = numel(result.fitsAtEachTemp);
    shapeEst = zeros(nTemps, 1);
    shapeSE  = zeros(nTemps, 1);
    scaleEst = zeros(nTemps, 1);
    scaleSE  = zeros(nTemps, 1);
    for k = 1:nTemps
        fitK = result.fitsAtEachTemp{k};
        if isfield(fitK, 'shape')
            shapeEst(k) = fitK.shape;
        end
        if isfield(fitK, 'shapeBounds')
            shapeSE(k) = (fitK.shapeBounds(2) - fitK.shapeBounds(1)) / (2 * z);
        end
        if isfield(fitK, 'scale')
            scaleEst(k) = fitK.scale;
        end
        if isfield(fitK, 'scaleBounds')
            scaleSE(k) = (fitK.scaleBounds(2) - fitK.scaleBounds(1)) / (2 * z);
        end
    end
    result.shape_estimates = shapeEst;
    result.shape_se        = shapeSE;
    result.scale_estimates = scaleEst;
    result.scale_se        = scaleSE;

    % App uses result.temperatures with "- 273.15" so it expects Kelvin
    result.temperatures = result.tempKelvin;
end

function nvPairs = convertOptions(opts)
    map = { ...
        'distribution', 'Distribution'; ...
        'life_metric',  'LifeMetric'; ...
        'confidence',   'Confidence' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end
