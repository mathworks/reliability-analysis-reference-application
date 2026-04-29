function result = arrhenius(data, varargin)
% arrhenius Fit Arrhenius acceleration model to multi-temperature life data
%
%   result = arrhenius(data)
%   result = arrhenius(data, 'LifeMetric', 'scale')
%   result = arrhenius(__, 'Distribution', 'Lognormal')
%   result = arrhenius(__, 'Temperatures', T, 'LifeValues', L)
%
% Inputs:
%   data - reliability.utils.ReliabilityData with StressLevel = temperature in °C
%          OR struct array with fields: temperature, times, censored
%          OR [] when using 'Temperatures'/'LifeValues' name-value pairs
%
% Name-Value Parameters:
%   LifeMetric    - 'scale' (Weibull eta) or 'median' or 'mean' (default: 'scale')
%   Distribution  - 'Weibull' or 'Lognormal' (default: 'Weibull')
%   Confidence    - Confidence level (default: 0.90)
%   Temperatures  - Vector of temperatures in °C (if not using ReliabilityData)
%   LifeValues    - Vector of characteristic life at each temperature
%
% Output:
%   result - struct with fields:
%     .activationEnergy  - Ea in eV
%     .preExponential    - A (pre-exponential constant, ln scale intercept)
%     .eaBounds          - [lower, upper] confidence bounds on Ea
%     .temperatures      - Temperatures used (°C)
%     .tempKelvin        - Temperatures in Kelvin
%     .lifeValues        - Life at each temperature
%     .rSquared          - R² of the linearized fit
%     .residuals         - Residuals
%     .fitsAtEachTemp    - Individual distribution fits per temperature
%     .model             - Function handle: life = f(T_celsius)
%
% The Arrhenius model relates life to temperature:
%   life(T) = A * exp(Ea / (k * T))
% where k = 8.617e-5 eV/K (Boltzmann constant), T in Kelvin.
%
% Example:
%   rd = reliability.utils.ReliabilityData([500;600;400;300;200;150], ...
%       [false;false;false;false;false;false], ...
%       'StressLevel', [85;85;105;105;125;125], 'StressType', 'Temperature_C');
%   result = reliability.acceleration.arrhenius(rd);
%
% See also: reliability.acceleration.accelerationFactor,
%           reliability.acceleration.multiTempRegression

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'data');
    addParameter(p, 'LifeMetric', 'scale', ...
        @(x) ismember(lower(x), {'scale', 'median', 'mean'}));
    addParameter(p, 'Distribution', 'Weibull', ...
        @(x) ismember(x, {'Weibull', 'Lognormal'}));
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    addParameter(p, 'Temperatures', [], ...
        @(x) isnumeric(x) && isvector(x));
    addParameter(p, 'LifeValues', [], ...
        @(x) isnumeric(x) && isvector(x));
    parse(p, data, varargin{:});

    lifeMetric   = lower(p.Results.LifeMetric);
    distribution = p.Results.Distribution;
    confidence   = p.Results.Confidence;

    % --- Extract temperatures and life values ---
    fitsAtEachTemp = {};

    if ~isempty(p.Results.Temperatures) && ~isempty(p.Results.LifeValues)
        % Direct specification
        temperatures = p.Results.Temperatures(:);
        lifeValues   = p.Results.LifeValues(:);
        if numel(temperatures) ~= numel(lifeValues)
            error('reliability:acceleration:arrhenius:LengthMismatch', ...
                'Temperatures (%d) and LifeValues (%d) must have the same length.', ...
                numel(temperatures), numel(lifeValues));
        end

    elseif isa(data, 'reliability.utils.ReliabilityData')
        % ReliabilityData with stress levels = temperature
        levels = data.uniqueStressLevels();
        if isempty(levels) || numel(levels) < 2
            error('reliability:acceleration:arrhenius:InsufficientLevels', ...
                'At least 2 stress levels (temperatures) are required.');
        end
        temperatures = levels(:);
        lifeValues   = zeros(size(temperatures));
        fitsAtEachTemp = cell(numel(temperatures), 1);

        for k = 1:numel(temperatures)
            subdata = data.filterByStress(temperatures(k));
            fitResult = fitDistAtTemp(subdata, distribution, confidence);
            fitsAtEachTemp{k} = fitResult;
            lifeValues(k) = extractLifeMetric(fitResult, lifeMetric, distribution);
        end

    elseif isstruct(data)
        % Struct array with fields: temperature, times, censored
        temperatures = zeros(numel(data), 1);
        lifeValues   = zeros(numel(data), 1);
        fitsAtEachTemp = cell(numel(data), 1);

        for k = 1:numel(data)
            temperatures(k) = data(k).temperature;
            rd = reliability.utils.ReliabilityData( ...
                data(k).times(:), logical(data(k).censored(:)));
            fitResult = fitDistAtTemp(rd, distribution, confidence);
            fitsAtEachTemp{k} = fitResult;
            lifeValues(k) = extractLifeMetric(fitResult, lifeMetric, distribution);
        end
    else
        error('reliability:acceleration:arrhenius:InvalidInput', ...
            'Input must be ReliabilityData, struct array, or use Temperatures/LifeValues pairs.');
    end

    % --- Arrhenius linearized regression ---
    T_K = temperatures + 273.15;
    X = 1 ./ T_K;       % reciprocal absolute temperature
    Y = log(lifeValues); % ln(life)

    n = numel(X);
    Xmat = [ones(n, 1), X];

    % Regression with confidence bounds
    alpha = 1 - confidence;
    [b, bint, r] = regress(Y, Xmat, alpha);

    intercept = b(1);
    slope     = b(2);

    Ea = slope * k_B;
    A  = exp(intercept);

    eaLower = bint(2, 1) * k_B;
    eaUpper = bint(2, 2) * k_B;

    % R-squared
    SS_res = sum(r.^2);
    SS_tot = sum((Y - mean(Y)).^2);
    rSquared = 1 - SS_res / SS_tot;

    % --- Model function handle ---
    modelFcn = @(T_celsius) A .* exp(Ea ./ (k_B .* (T_celsius + 273.15)));

    % --- Observation / failure counts ---
    nObservations = 0;
    nFailures     = 0;
    if isa(data, 'reliability.utils.ReliabilityData')
        nObservations = numel(data.Time);
        nFailures     = sum(~data.Censored);
    elseif isstruct(data) && isfield(data, 'times')
        for k = 1:numel(data)
            nObservations = nObservations + numel(data(k).times);
            nFailures     = nFailures + sum(~logical(data(k).censored));
        end
    end

    % --- Assemble result ---
    result.activationEnergy = Ea;
    result.preExponential   = A;
    result.eaBounds         = [eaLower, eaUpper];
    result.intercept        = intercept;           % ln(A) regression intercept
    result.interceptBounds  = [bint(1,1), bint(1,2)];
    result.slopeBounds      = [bint(2,1), bint(2,2)];
    result.temperatures     = temperatures;
    result.tempKelvin       = T_K;
    result.lifeValues       = lifeValues;
    result.rSquared         = rSquared;
    result.residuals        = r;
    result.fitsAtEachTemp   = fitsAtEachTemp;
    result.model            = modelFcn;
    result.confidence       = confidence;
    result.nObservations    = nObservations;
    result.nFailures        = nFailures;
end

%--------------------------------------------------------------------------
function fitResult = fitDistAtTemp(subdata, distribution, confidence)
% fitDistAtTemp Fit distribution at a single temperature level

    switch distribution
        case 'Weibull'
            fitResult = reliability.lifedist.fitWeibull(subdata, ...
                'Confidence', confidence);
        case 'Lognormal'
            fitResult = reliability.lifedist.fitLognormal(subdata, ...
                'Confidence', confidence);
        otherwise
            error('reliability:acceleration:arrhenius:BadDistribution', ...
                'Distribution must be ''Weibull'' or ''Lognormal''.');
    end
end

%--------------------------------------------------------------------------
function life = extractLifeMetric(fitResult, metric, distribution)
% extractLifeMetric Extract the requested life metric from a fit result

    switch distribution
        case 'Weibull'
            switch metric
                case 'scale'
                    life = fitResult.scale;
                case 'median'
                    life = fitResult.scale * log(2)^(1/fitResult.shape);
                case 'mean'
                    life = fitResult.scale * gamma(1 + 1/fitResult.shape);
            end
        case 'Lognormal'
            switch metric
                case 'scale'
                    % Use median life as the characteristic life for lognormal
                    life = exp(fitResult.mu);
                case 'median'
                    life = exp(fitResult.mu);
                case 'mean'
                    life = exp(fitResult.mu + fitResult.sigma^2 / 2);
            end
    end
end
