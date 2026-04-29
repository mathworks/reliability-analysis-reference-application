function result = coffinManson(data, varargin)
% coffinManson Fit Coffin-Manson model for thermal cycling fatigue
%
%   result = coffinManson(data)
%   result = coffinManson(deltaT, cycles)
%   result = coffinManson(__, 'Confidence', 0.95)
%
% Coffin-Manson model: N_f = C * (deltaT)^(-m)
%
% Linearized form:
%   ln(N_f) = ln(C) - m * ln(deltaT)
%
% Inputs:
%   data   - struct with fields:
%              .deltaT - Vector of temperature ranges (°C)
%              .cycles - Vector of cycles to failure
%            OR first positional arg = deltaT vector (then cycles as 2nd arg)
%   cycles - Vector of cycles to failure (when deltaT given as 1st arg)
%
% Name-Value Parameters:
%   Confidence - Confidence level (default: 0.90)
%
% Output:
%   result - struct with fields:
%     .exponent    - m (fatigue exponent, typically 2-3 for solder)
%     .coefficient - C (material constant)
%     .mBounds     - [lower, upper] confidence bounds on exponent
%     .rSquared    - R² of the fit
%     .residuals   - Residuals
%     .model       - Function handle: N_f = f(deltaT)
%     .confidence  - Confidence level used
%
% Example:
%   dT = [20; 40; 60; 80; 100];
%   Nf = [50000; 12000; 4000; 1800; 900];
%   result = reliability.acceleration.coffinManson(dT, Nf);
%
% See also: reliability.acceleration.accelerationFactor,
%           reliability.acceleration.arrhenius

    % --- Parse inputs ---
    [deltaT, cycles, nvArgs] = parseInputs(data, varargin{:});

    ip = inputParser;
    addParameter(ip, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(ip, nvArgs{:});

    confidence = ip.Results.Confidence;

    % --- Linearized regression ---
    n = numel(deltaT);
    Y = log(cycles);
    X = [ones(n, 1), log(deltaT)];

    alpha = 1 - confidence;
    [b, bint, r] = regress(Y, X, alpha);

    C = exp(b(1));
    m = -b(2);

    mLower = -bint(2, 2); % sign flip reverses bounds
    mUpper = -bint(2, 1);

    % R-squared
    SS_res = sum(r.^2);
    SS_tot = sum((Y - mean(Y)).^2);
    rSquared = 1 - SS_res / SS_tot;

    % --- Model function handle ---
    modelFcn = @(dT) C .* dT.^(-m);

    % --- Assemble result ---
    result.exponent    = m;
    result.coefficient = C;
    result.mBounds     = [mLower, mUpper];
    result.rSquared    = rSquared;
    result.residuals   = r;
    result.model       = modelFcn;
    result.confidence  = confidence;
end

%--------------------------------------------------------------------------
function [deltaT, cycles, nvArgs] = parseInputs(data, varargin)
% parseInputs Accept struct or (deltaT, cycles) pair

    if isstruct(data)
        deltaT = data.deltaT(:);
        cycles = data.cycles(:);
        nvArgs = varargin;
    elseif isnumeric(data)
        if isempty(varargin)
            error('reliability:acceleration:coffinManson:MissingCycles', ...
                'When passing numeric deltaT, cycles vector is required.');
        end
        deltaT = data(:);
        cycles = varargin{1}(:);
        nvArgs = varargin(2:end);
    else
        error('reliability:acceleration:coffinManson:InvalidInput', ...
            'First argument must be a struct or numeric vector.');
    end

    if numel(deltaT) ~= numel(cycles)
        error('reliability:acceleration:coffinManson:LengthMismatch', ...
            'deltaT (%d) and cycles (%d) must have the same length.', ...
            numel(deltaT), numel(cycles));
    end
end
