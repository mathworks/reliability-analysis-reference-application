function result = fitLognormal(data, varargin)
% fitLognormal Fit Lognormal distribution using Maximum Likelihood Estimation
%
%   result = fitLognormal(data)
%   result = fitLognormal(times, censored)
%   result = fitLognormal(data, 'Confidence', 0.90)
%   result = fitLognormal(times, censored, 'Confidence', 0.90)
%
% Inputs:
%   data     - reliability.utils.ReliabilityData object, OR
%   times    - (Nx1) time-to-event vector
%   censored - (Nx1) logical censoring indicator (true=censored)
%
% Name-Value Parameters:
%   Confidence - Confidence level for parameter bounds (default: 0.90)
%
% Output:
%   result - struct with fields:
%     .distribution  - 'Lognormal'
%     .mu            - Location parameter (mean of log-times)
%     .sigma         - Scale parameter (std of log-times)
%     .logLikelihood - Log-likelihood at MLE
%     .AIC           - Akaike Information Criterion
%     .BIC           - Bayesian Information Criterion
%     .muBounds      - [lower, upper] confidence bounds on mu
%     .sigmaBounds   - [lower, upper] confidence bounds on sigma
%     .medianLife    - Median life = exp(mu)
%     .confidence    - Confidence level used
%     .nTotal        - Total observations
%     .nFailed       - Number of failures
%     .nCensored     - Number of censored
%
% Example:
%   t = [100; 200; 150; 300; 250];
%   c = [false; false; true; false; false];
%   result = reliability.lifedist.fitLognormal(t, c);
%
% See also: reliability.lifedist.fitWeibull, reliability.lifedist.fitExponential

    [times, censored, nvArgs] = parseInputs(data, varargin{:});

    p = inputParser;
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, nvArgs{:});
    confidence = p.Results.Confidence;

    alpha = 1 - confidence;

    % --- Fit using MATLAB's lognfit (returns [mu, sigma]) ---
    [phat, pci] = lognfit(times, alpha, double(censored));
    mu    = phat(1);
    sigma = phat(2);
    muCI    = pci(:,1)'; % [lower; upper] for mu
    sigmaCI = pci(:,2)'; % [lower; upper] for sigma

    % --- Log-likelihood ---
    t = times(:);
    c = censored(:);
    logT = log(t);

    % Uncensored: log of lognormal PDF
    llUncensored = sum(-log(t(~c) .* sigma * sqrt(2*pi)) ...
                       - (logT(~c) - mu).^2 ./ (2*sigma^2));

    % Censored: log of survival function = log(1 - Phi(z)) = log(Phi(-z))
    zCens = (logT(c) - mu) ./ sigma;
    llCensored = sum(log(normcdf(-zCens)));

    LL = llUncensored + llCensored;

    % --- Information criteria ---
    k = 2; % number of parameters
    n = numel(t);
    AIC = -2*LL + 2*k;
    BIC = -2*LL + k*log(n);

    % --- Assemble result ---
    result.distribution  = 'Lognormal';
    result.mu            = mu;
    result.sigma         = sigma;
    result.logLikelihood = LL;
    result.AIC           = AIC;
    result.BIC           = BIC;
    result.muBounds      = muCI;
    result.sigmaBounds   = sigmaCI;
    result.medianLife    = exp(mu);
    result.confidence    = confidence;
    result.nTotal        = n;
    result.nFailed       = sum(~c);
    result.nCensored     = sum(c);
end

%--------------------------------------------------------------------------
function [times, censored, nvArgs] = parseInputs(data, varargin)
% parseInputs Accept ReliabilityData object or (times, censored) pair

    if isa(data, 'reliability.utils.ReliabilityData')
        times    = data.Time;
        censored = data.Censored;
        nvArgs   = varargin;
    elseif isnumeric(data)
        if isempty(varargin)
            error('reliability:lifedist:fitLognormal:MissingCensored', ...
                'When passing numeric times, censored indicator is required.');
        end
        times    = data(:);
        censored = logical(varargin{1}(:));
        nvArgs   = varargin(2:end);
    else
        error('reliability:lifedist:fitLognormal:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:fitLognormal:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end
end
