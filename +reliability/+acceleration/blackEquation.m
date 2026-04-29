function result = blackEquation(data, varargin)
% blackEquation Fit Black's equation for electromigration lifetime
%
%   result = blackEquation(data)
%   result = blackEquation(data, 'Confidence', 0.95)
%
% Black's equation: MTTF = A * j^(-n) * exp(Ea / (k*T))
%
% Linearized form:
%   ln(MTTF) = ln(A) - n*ln(j) + (Ea/k) * (1/T)
%
% Inputs:
%   data - struct with fields:
%            .temperature    - Vector of temperatures in °C
%            .currentDensity - Vector of current densities
%            .lifeValues     - Vector of observed life values (MTTF)
%          OR table with columns: Temperature, CurrentDensity, Life
%
% Name-Value Parameters:
%   Confidence - Confidence level (default: 0.90)
%
% Output:
%   result - struct with fields:
%     .activationEnergy  - Ea in eV
%     .currentExponent   - n (current density exponent)
%     .preExponential    - A
%     .eaBounds          - [lower, upper] confidence bounds on Ea
%     .nBounds           - [lower, upper] confidence bounds on n
%     .rSquared          - R² of the fit
%     .residuals         - Residuals
%     .model             - Function handle: life = f(T_celsius, j)
%     .confidence        - Confidence level used
%
% Example:
%   d.temperature    = [150; 150; 175; 175; 200; 200];
%   d.currentDensity = [1e6; 2e6; 1e6; 2e6; 1e6; 2e6];
%   d.lifeValues     = [5000; 1200; 2000; 500; 800; 200];
%   result = reliability.acceleration.blackEquation(d);
%
% See also: reliability.acceleration.arrhenius,
%           reliability.acceleration.accelerationFactor

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    p = inputParser;
    addRequired(p, 'data');
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, data, varargin{:});

    confidence = p.Results.Confidence;

    % --- Extract data vectors ---
    if istable(data)
        temperature    = data.Temperature;
        currentDensity = data.CurrentDensity;
        lifeValues     = data.Life;
    elseif isstruct(data)
        temperature    = data.temperature(:);
        currentDensity = data.currentDensity(:);
        lifeValues     = data.lifeValues(:);
    else
        error('reliability:acceleration:blackEquation:InvalidInput', ...
            'Input must be a struct or table.');
    end

    m = numel(temperature);
    if numel(currentDensity) ~= m || numel(lifeValues) ~= m
        error('reliability:acceleration:blackEquation:LengthMismatch', ...
            'temperature, currentDensity, and lifeValues must have the same length.');
    end

    % --- Multiple linear regression ---
    T_K = temperature + 273.15;
    Y = log(lifeValues);
    X = [ones(m, 1), 1./T_K, log(currentDensity)];

    alpha = 1 - confidence;
    [b, bint, r] = regress(Y, X, alpha);

    A_coeff  = exp(b(1));
    Ea       = b(2) * k_B;
    n        = -b(3);

    eaLower = bint(2, 1) * k_B;
    eaUpper = bint(2, 2) * k_B;
    nLower  = -bint(3, 2); % sign flip reverses bounds
    nUpper  = -bint(3, 1);

    % R-squared
    SS_res = sum(r.^2);
    SS_tot = sum((Y - mean(Y)).^2);
    rSquared = 1 - SS_res / SS_tot;

    % --- Model function handle ---
    modelFcn = @(T_celsius, j) A_coeff .* j.^(-n) .* ...
        exp(Ea ./ (k_B .* (T_celsius + 273.15)));

    % --- Assemble result ---
    result.activationEnergy = Ea;
    result.currentExponent  = n;
    result.preExponential   = A_coeff;
    result.eaBounds         = [eaLower, eaUpper];
    result.nBounds          = [nLower, nUpper];
    result.rSquared         = rSquared;
    result.residuals        = r;
    result.model            = modelFcn;
    result.confidence       = confidence;
end
