function result = multiTempRegression(temperatures, lifeValues, varargin)
% multiTempRegression Weighted regression for Arrhenius-type models
%
%   result = multiTempRegression(temperatures, lifeValues)
%   result = multiTempRegression(temperatures, lifeValues, 'Weights', w)
%   result = multiTempRegression(temperatures, lifeValues, 'SampleSizes', n)
%
% Performs weighted linear regression on the Arrhenius linearized form:
%   ln(life) = ln(A) + (Ea/k) * (1/T_K)
%
% Inputs:
%   temperatures - Vector of temperatures in °C
%   lifeValues   - Vector of characteristic life values
%
% Name-Value Parameters:
%   Weights     - Vector of regression weights (default: equal weights)
%   Confidence  - Confidence level (default: 0.90)
%   SampleSizes - Sample sizes at each temperature (for automatic weighting)
%
% Output:
%   result - struct with fields:
%     .activationEnergy - Ea in eV
%     .intercept        - ln(A)
%     .eaBounds         - [lower, upper] confidence bounds on Ea
%     .rSquared         - Weighted R²
%     .residuals        - Weighted residuals
%     .predictedLife    - Predicted life at each temperature
%     .model            - Function handle: life = f(T_celsius)
%     .confidence       - Confidence level used
%
% Example:
%   temps = [85, 105, 125];
%   life  = [5000, 2000, 800];
%   result = reliability.acceleration.multiTempRegression(temps, life, ...
%       'SampleSizes', [20, 20, 15]);
%
% See also: reliability.acceleration.arrhenius,
%           reliability.acceleration.accelerationFactor

    k_B = 8.617e-5; % Boltzmann constant in eV/K

    % --- Parse inputs ---
    ip = inputParser;
    addRequired(ip, 'temperatures', @(x) isnumeric(x) && isvector(x));
    addRequired(ip, 'lifeValues', @(x) isnumeric(x) && isvector(x));
    addParameter(ip, 'Weights', [], ...
        @(x) isnumeric(x) && isvector(x));
    addParameter(ip, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    addParameter(ip, 'SampleSizes', [], ...
        @(x) isnumeric(x) && isvector(x));
    parse(ip, temperatures, lifeValues, varargin{:});

    temperatures = ip.Results.temperatures(:);
    lifeValues   = ip.Results.lifeValues(:);
    confidence   = ip.Results.Confidence;
    weights      = ip.Results.Weights;
    sampleSizes  = ip.Results.SampleSizes;

    n = numel(temperatures);
    if numel(lifeValues) ~= n
        error('reliability:acceleration:multiTempRegression:LengthMismatch', ...
            'temperatures (%d) and lifeValues (%d) must have the same length.', ...
            n, numel(lifeValues));
    end

    % --- Determine weights ---
    if ~isempty(weights)
        w = weights(:);
    elseif ~isempty(sampleSizes)
        w = sampleSizes(:);
    else
        w = ones(n, 1);
    end

    if numel(w) ~= n
        error('reliability:acceleration:multiTempRegression:WeightLengthMismatch', ...
            'Weights/SampleSizes (%d) must match number of temperatures (%d).', ...
            numel(w), n);
    end

    % --- Weighted least squares ---
    T_K = temperatures + 273.15;
    X_var = 1 ./ T_K;
    Y = log(lifeValues);

    % WLS: minimize sum(w_i * (Y_i - b0 - b1*X_i)^2)
    W = diag(w);
    Xmat = [ones(n, 1), X_var];

    % Normal equations: (X'WX) b = X'WY
    XtW  = Xmat' * W;
    bhat = (XtW * Xmat) \ (XtW * Y);

    intercept = bhat(1);
    slope     = bhat(2);

    Ea = slope * k_B;
    A  = exp(intercept);

    % --- Residuals and R-squared ---
    Y_hat = Xmat * bhat;
    r     = Y - Y_hat;

    SS_res = sum(w .* r.^2);
    Y_wmean = sum(w .* Y) / sum(w);
    SS_tot  = sum(w .* (Y - Y_wmean).^2);
    rSquared = 1 - SS_res / SS_tot;

    % --- Confidence bounds on Ea ---
    alpha = 1 - confidence;
    sigma2 = SS_res / (n - 2); % residual variance
    covB   = sigma2 * inv(XtW * Xmat); %#ok<MINV>
    se_slope = sqrt(covB(2, 2));

    t_crit = tinv(1 - alpha/2, n - 2);
    slopeLower = slope - t_crit * se_slope;
    slopeUpper = slope + t_crit * se_slope;
    eaBounds = [slopeLower * k_B, slopeUpper * k_B];

    % --- Predicted life ---
    predictedLife = exp(Y_hat);

    % --- Model function handle ---
    modelFcn = @(T_celsius) A .* exp(Ea ./ (k_B .* (T_celsius + 273.15)));

    % --- Assemble result ---
    result.activationEnergy = Ea;
    result.intercept        = intercept;
    result.eaBounds         = eaBounds;
    result.rSquared         = rSquared;
    result.residuals        = r;
    result.predictedLife    = predictedLife;
    result.model            = modelFcn;
    result.confidence       = confidence;
end
