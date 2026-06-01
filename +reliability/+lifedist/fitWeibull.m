function result = fitWeibull(data, varargin)
% fitWeibull Fit Weibull distribution using Maximum Likelihood Estimation
%
%   result = fitWeibull(data)
%   result = fitWeibull(times, censored)
%   result = fitWeibull(data, 'Confidence', 0.90)
%   result = fitWeibull(times, censored, 'Confidence', 0.90)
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
%     .distribution  - 'Weibull'
%     .shape         - Shape parameter (beta)
%     .scale         - Scale parameter (eta)
%     .logLikelihood - Log-likelihood at MLE
%     .AIC           - Akaike Information Criterion
%     .BIC           - Bayesian Information Criterion
%     .shapeBounds   - [lower, upper] confidence bounds on shape
%     .scaleBounds   - [lower, upper] confidence bounds on scale
%     .confidence    - Confidence level used
%     .nTotal        - Total observations
%     .nFailed       - Number of failures
%     .nCensored     - Number of censored
%
% Example:
%   t = [100; 200; 150; 300; 250];
%   c = [false; false; true; false; false];
%   result = reliability.lifedist.fitWeibull(t, c);
%
% See also: reliability.lifedist.fitLognormal, reliability.lifedist.fitExponential

    [times, censored, nvArgs] = parseInputs(data, varargin{:});

    p = inputParser;
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, nvArgs{:});
    confidence = p.Results.Confidence;

    alpha = 1 - confidence;

    % --- Fit using MATLAB's wblfit (returns [scale, shape]) ---
    pd = fitdist(times, 'Weibull', Censoring=censored);
    eta   = pd.A; % scale
    beta  = pd.B; % shape
    pci = paramci(pd, Alpha=alpha);
    etaCI = pci(:,1)'; % [lower; upper] for scale
    betaCI = pci(:,2)'; % [lower; upper] for shape

    % --- Information criteria ---
    k = 2; % number of parameters
    n = numel(times);
    nll = negloglik(pd);
    AIC = 2*nll + 2*k;
    BIC = 2*nll + k*log(n);

    % --- Assemble result ---
    result.distribution  = 'Weibull';
    result.shape         = beta;
    result.scale         = eta;
    result.logLikelihood = -nll;
    result.AIC           = AIC;
    result.BIC           = BIC;
    result.shapeBounds   = betaCI;
    result.scaleBounds   = etaCI;
    result.confidence    = confidence;
    result.nTotal        = n;
    result.nFailed       = sum(~censored);
    result.nCensored     = n - result.nFailed;
    z                    = norminv((1 + confidence) / 2);
    result.shape_se      = (betaCI(2) - betaCI(1)) / (2 * z);
    result.scale_se      = (etaCI(2)  - etaCI(1))  / (2 * z);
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
            error('reliability:lifedist:fitWeibull:MissingCensored', ...
                'When passing numeric times, censored indicator is required.');
        end
        times    = data(:);
        censored = logical(varargin{1}(:));
        nvArgs   = varargin(2:end);
    else
        error('reliability:lifedist:fitWeibull:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:fitWeibull:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end
end
