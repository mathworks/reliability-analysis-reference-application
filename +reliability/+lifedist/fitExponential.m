function result = fitExponential(data, varargin)
% fitExponential Fit Exponential distribution using Maximum Likelihood Estimation
%
%   result = fitExponential(data)
%   result = fitExponential(times, censored)
%   result = fitExponential(data, 'Confidence', 0.90)
%   result = fitExponential(times, censored, 'Confidence', 0.90)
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
%     .distribution   - 'Exponential'
%     .rate           - Failure rate (lambda)
%     .meanLife       - Mean life (1/lambda = MTTF)
%     .logLikelihood  - Log-likelihood at MLE
%     .AIC            - Akaike Information Criterion
%     .BIC            - Bayesian Information Criterion
%     .rateBounds     - [lower, upper] confidence bounds on rate
%     .meanLifeBounds - [lower, upper] confidence bounds on mean life
%     .confidence     - Confidence level used
%     .nTotal         - Total observations
%     .nFailed        - Number of failures
%     .nCensored      - Number of censored
%
% Example:
%   t = [100; 200; 150; 300; 250];
%   c = [false; false; true; false; false];
%   result = reliability.lifedist.fitExponential(t, c);
%
% See also: reliability.lifedist.fitWeibull, reliability.lifedist.fitLognormal

    [times, censored, nvArgs] = parseInputs(data, varargin{:});

    p = inputParser;
    addParameter(p, 'Confidence', 0.90, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(p, nvArgs{:});
    confidence = p.Results.Confidence;

    % --- Fit distribution ---
    pd = fitdist(times, 'Exponential', "Censoring", censored);
    meanLife = pd.mu;
    lambda   = 1 / meanLife;

    % Confidence bounds on mean life and rate
    alpha = 1 - confidence;
    muci = paramci(pd, Alpha=alpha);
    meanLifeBounds = muci(:)';           % [lower, upper]
    rateBounds     = 1 ./ fliplr(meanLifeBounds); % invert & flip for rate

    % --- Information criteria ---
    k = 1; % number of parameters
    n = numel(times);
    nll = negloglik(pd);
    AIC = 2*nll + 2*k;
    BIC = 2*nll + k*log(n);

    % --- Assemble result ---
    result.distribution   = 'Exponential';
    result.rate           = lambda;
    result.meanLife       = meanLife;
    result.logLikelihood  = -nll;
    result.AIC            = AIC;
    result.BIC            = BIC;
    result.rateBounds     = rateBounds;
    result.meanLifeBounds = meanLifeBounds;
    result.confidence     = confidence;
    result.nTotal         = n;
    result.nFailed        = sum(~censored);
    result.nCensored      = n - result.nFailed;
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
            error('reliability:lifedist:fitExponential:MissingCensored', ...
                'When passing numeric times, censored indicator is required.');
        end
        times    = data(:);
        censored = logical(varargin{1}(:));
        nvArgs   = varargin(2:end);
    else
        error('reliability:lifedist:fitExponential:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:fitExponential:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end
end
