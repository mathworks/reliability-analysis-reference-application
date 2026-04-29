function result = field_failure_probability(altResult, stressDist, varargin)
%FIELD_FAILURE_PROBABILITY Compatibility shim: forwards to fieldFailureProbability.
%   result = field_failure_probability(altResult, stressDist)
%   result = field_failure_probability(altResult, stressDist, timePoints)
%   result = field_failure_probability(altResult, stressDist, timePoints, opts)
%   result = field_failure_probability(altResult, stressDist, 'MissionTime', 5000, ...)
%
%   When timePoints is supplied as a numeric 3rd argument, the function
%   evaluates the field failure probability at each time point and returns
%   time-series arrays (field_cdf, field_reliability, field_hazard_rate).

    tStart = tic;

    % --- Parse arguments: detect timePoints as optional 3rd positional arg ---
    timePoints = [];
    extraArgs  = {};
    optsStruct = struct();

    idx = 1;
    if ~isempty(varargin)
        % Check if 3rd arg is a numeric vector (timePoints)
        if isnumeric(varargin{1}) && ~isscalar(varargin{1})
            timePoints = varargin{1}(:);
            idx = 2;
        elseif isnumeric(varargin{1}) && isscalar(varargin{1})
            % Could be a single time point
            timePoints = varargin{1};
            idx = 2;
        end
    end

    if idx <= numel(varargin) && isstruct(varargin{idx})
        optsStruct = varargin{idx};
        extraArgs  = convertOptions(optsStruct);
    elseif idx <= numel(varargin)
        extraArgs = varargin(idx:end);
    end

    % --- Build .model function handle from app-style parameters if missing ---
    % The Field Risk app builds alt_results with {use_scale, use_shape,
    % activation_energy, use_temperature} but no .model.  Construct the
    % Arrhenius model function so the core can evaluate life at any stress.
    if ~isfield(altResult, 'model') && isfield(altResult, 'activation_energy') && ...
       isfield(altResult, 'use_scale') && isfield(altResult, 'use_temperature')
        kB = 8.617e-5;
        Ea      = altResult.activation_energy;
        eta_ref = altResult.use_scale;
        T_ref_K = altResult.use_temperature;
        A       = eta_ref / exp(Ea / (kB * T_ref_K));
        altResult.model = @(T_K) A * exp(Ea / (kB * T_K));
        % Also set activationEnergy for the core
        if ~isfield(altResult, 'activationEnergy')
            altResult.activationEnergy = Ea;
        end
    end

    % --- Pass use_shape through to the core as 'Shape' NV pair if present ---
    if isfield(altResult, 'use_shape') && altResult.use_shape > 0
        hasShape = false;
        for k = 1:2:numel(extraArgs)-1
            if strcmpi(extraArgs{k}, 'Shape'), hasShape = true; break; end
        end
        if ~hasShape
            extraArgs = [extraArgs, {'Shape', altResult.use_shape}];
        end
    end

    % --- Resolve metadata from altResult and options ---
    % Shape parameter
    baselineShape = 1;
    if isfield(altResult, 'fitsAtEachTemp') && ~isempty(altResult.fitsAtEachTemp)
        shapes = [];
        for k = 1:numel(altResult.fitsAtEachTemp)
            fitK = altResult.fitsAtEachTemp{k};
            if isstruct(fitK) && isfield(fitK, 'shape')
                shapes(end+1) = fitK.shape; %#ok<AGROW>
            end
        end
        if ~isempty(shapes)
            baselineShape = mean(shapes);
        end
    end
    % Override from options if provided
    for k = 1:2:numel(extraArgs)-1
        if strcmpi(extraArgs{k}, 'Shape')
            baselineShape = extraArgs{k+1};
        end
    end

    % Scale parameter (characteristic life at use condition)
    baselineScale = NaN;
    if isfield(altResult, 'model') && isfield(stressDist, 'mean')
        baselineScale = altResult.model(stressDist.mean);
    elseif isfield(altResult, 'model')
        baselineScale = altResult.model(25);  % default use ref
    end

    % Acceleration model name
    accelModel = 'Arrhenius';
    if isfield(altResult, 'modelName')
        accelModel = altResult.modelName;
    end

    % Activation energy
    activationEnergy = 0;
    if isfield(altResult, 'activationEnergy')
        activationEnergy = altResult.activationEnergy;
    elseif isfield(altResult, 'activation_energy')
        activationEnergy = altResult.activation_energy;
    end

    % Use temperature
    useTemperature = NaN;
    if isfield(stressDist, 'mean')
        useTemperature = stressDist.mean;
    end

    % Method
    method = 'integration';
    if isfield(optsStruct, 'method')
        method = optsStruct.method;
    end

    % Confidence level
    confidenceLevel = 0.90;
    if isfield(optsStruct, 'alpha')
        confidenceLevel = 1 - optsStruct.alpha;
    end
    if isfield(optsStruct, 'confidence')
        confidenceLevel = optsStruct.confidence;
    end

    % --- If no timePoints, do single-point call ---
    if isempty(timePoints)
        result = reliability.fieldrisk.fieldFailureProbability(altResult, stressDist, extraArgs{:});

        % Add snake_case aliases
        result.failure_probability  = result.failureProbability;
        result.stress_contributions = result.stressContributions;
        result.effective_af         = result.effectiveAF;
        result.mission_time         = result.missionTime;
        result.stress_distribution  = result.stressDistribution;

        % Add metadata fields
        result.field_cdf                  = result.failureProbability;
        result.field_reliability          = result.reliability;
        result.field_hazard_rate          = 0;
        result.field_cdf_ci              = [];
        result.time_points               = result.missionTime;
        result.field_stress_distribution = result.stressDistribution;
        result.baseline_shape            = baselineShape;
        result.baseline_scale            = baselineScale;
        result.acceleration_model        = accelModel;
        result.activation_energy         = activationEnergy;
        result.use_temperature           = useTemperature;
        result.method                    = method;
        result.confidence_level          = confidenceLevel;
        result.computation_time          = toc(tStart);
        return;
    end

    % --- Time-series evaluation: call core at each time point ---
    nT = numel(timePoints);
    fieldCdf        = zeros(nT, 1);
    fieldReliability = zeros(nT, 1);
    fieldHazard     = zeros(nT, 1);

    for i = 1:nT
        t = timePoints(i);
        if t <= 0
            fieldCdf(i) = 0;
            fieldReliability(i) = 1;
            fieldHazard(i) = 0;
        else
            coreArgs = extraArgs;
            % Replace or add MissionTime
            found = false;
            for k = 1:2:numel(coreArgs)-1
                if strcmpi(coreArgs{k}, 'MissionTime')
                    coreArgs{k+1} = t;
                    found = true;
                    break;
                end
            end
            if ~found
                coreArgs{end+1} = 'MissionTime'; %#ok<AGROW>
                coreArgs{end+1} = t;              %#ok<AGROW>
            end

            r = reliability.fieldrisk.fieldFailureProbability(altResult, stressDist, coreArgs{:});
            fieldCdf(i) = r.failureProbability;
            fieldReliability(i) = r.reliability;
        end
    end

    % Compute hazard rate as numerical derivative of CDF
    for i = 1:nT
        if i == 1
            if nT > 1
                dt = timePoints(2) - timePoints(1);
                if dt > 0
                    fieldHazard(i) = (fieldCdf(2) - fieldCdf(1)) / dt / max(fieldReliability(i), eps);
                end
            end
        else
            dt = timePoints(i) - timePoints(i-1);
            if dt > 0
                dF = fieldCdf(i) - fieldCdf(i-1);
                fieldHazard(i) = (dF / dt) / max(fieldReliability(i), eps);
            end
        end
    end

    % Ensure non-negative hazard
    fieldHazard = max(fieldHazard, 0);

    % --- Confidence intervals on CDF ---
    % For Monte Carlo: CIs are valid because the estimate is a sample mean
    % with inherent sampling variability.  Use normal approximation:
    %   F_hat ± z * (std / sqrt(N))
    % For Integration (quadrature): deterministic — no sampling noise, so
    % no statistical basis for CIs.  Return empty.
    fieldCdfCi = [];
    if strcmpi(method, 'montecarlo')
        % Monte Carlo sampling variability produces valid CIs.
        % Approximate SE from binomial-like variance: F*(1-F)/N_eff
        % N_eff reflects the number of MC stress samples used by the core.
        N_eff = 10000;  % default MC sample count
        if isfield(optsStruct, 'n_samples')
            N_eff = optsStruct.n_samples;
        end
        z = norminv((1 + confidenceLevel) / 2);
        se = sqrt(fieldCdf .* (1 - fieldCdf) / N_eff);
        ciLower = max(fieldCdf - z * se, 0);
        ciUpper = min(fieldCdf + z * se, 1);
        fieldCdfCi = [ciLower, ciUpper];
    end

    % --- Assemble result ---
    result.field_cdf                  = fieldCdf;
    result.field_reliability          = fieldReliability;
    result.field_hazard_rate          = fieldHazard;
    result.field_cdf_ci              = fieldCdfCi;
    result.time_points               = timePoints;
    result.field_stress_distribution = stressDist;
    result.baseline_shape            = baselineShape;
    result.baseline_scale            = baselineScale;
    result.acceleration_model        = accelModel;
    result.activation_energy         = activationEnergy;
    result.use_temperature           = useTemperature;
    result.method                    = method;
    result.confidence_level          = confidenceLevel;
    result.computation_time          = toc(tStart);

    % Also include core aliases for backward compatibility
    result.failureProbability  = fieldCdf(end);
    result.reliability         = fieldReliability(end);
    result.ppm                 = fieldCdf(end) * 1e6;
    result.failure_probability = fieldCdf(end);
    result.missionTime         = timePoints(end);
    result.mission_time        = timePoints(end);
    result.stressDistribution  = stressDist;
    result.stress_distribution = stressDist;
    result.stressContributions = [];
    result.stress_contributions = [];
    result.effectiveAF         = NaN;
    result.effective_af        = NaN;
end

function nvPairs = convertOptions(opts)
    map = { ...
        'mission_time',       'MissionTime'; ...
        'distribution',       'Distribution'; ...
        'shape',              'Shape'; ...
        'use_condition_ref',  'UseConditionRef'; ...
        'num_points',         'NumPoints' ...
    };

    nvPairs = {};
    for k = 1:size(map, 1)
        if isfield(opts, map{k, 1})
            nvPairs{end+1} = map{k, 2}; %#ok<AGROW>
            nvPairs{end+1} = opts.(map{k, 1}); %#ok<AGROW>
        end
    end
end
