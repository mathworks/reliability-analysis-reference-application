function result = goodnessOfFit(data, varargin)
% goodnessOfFit Goodness-of-fit tests for fitted lifetime distributions
%
%   result = goodnessOfFit(data, 'Weibull', fitResult)
%   result = goodnessOfFit(times, censored, 'Lognormal', fitResult)
%
% Inputs:
%   data         - reliability.utils.ReliabilityData object, OR
%   times        - (Nx1) time-to-event vector (followed by censored)
%   distribution - 'Weibull', 'Lognormal', or 'Exponential'
%   params       - Fitted result struct from fitWeibull/fitLognormal/fitExponential
%
% Output:
%   result - struct with fields:
%     .andersonDarling   - Anderson-Darling statistic
%     .adPValue          - Approximate p-value for AD test
%     .kolmogorovSmirnov - Kolmogorov-Smirnov statistic
%     .ksPValue          - KS p-value
%     .AIC               - Akaike Information Criterion
%     .BIC               - Bayesian Information Criterion
%     .logLikelihood     - Log-likelihood
%     .distribution      - Distribution name
%
% Notes:
%   For censored data, the K-S test uses the Kaplan-Meier survival estimate
%   (via MATLAB's ecdf) compared against the fitted parametric survival
%   function. The A-D test is unsupported with censored data and the
%   function returns [] for both andersonDarling and adPValue in that case.
%
% Example:
%   t = [100; 200; 150; 300; 250; 180; 220; 280; 320; 160];
%   c = [false; false; true; false; false; true; false; false; false; false];
%   wFit = reliability.lifedist.fitWeibull(t, c);
%   gof  = reliability.lifedist.goodnessOfFit(t, c, 'Weibull', wFit);
%
% See also: reliability.lifedist.compareDistributions

    [times, censored, distribution, params] = parseInputs(data, varargin{:});

    tFail = sort(times(~censored));
    nFail = numel(tFail);

    if nFail < 2
        error('reliability:lifedist:goodnessOfFit:InsufficientData', ...
            'At least 2 uncensored observations are required for GOF tests.');
    end

    % Build probability distribution object using SMLT makedist
    pd = reliability.utils.create_distribution(params);

    hasCensoring = any(censored);

    % --- Anderson-Darling test ---
    if ~hasCensoring
        % Complete data: use MATLAB's adtest (Statistics Toolbox)
        [~, adPValue, AD] = adtest(tFail, 'Distribution', pd);
    else
        % Censored data: A-D not valid (rely on K-S via Kaplan-Meier)
        AD = [];
        adPValue = [];
    end

    % --- Kolmogorov-Smirnov test ---
    if ~hasCensoring
        % Complete data: use MATLAB's kstest (Statistics Toolbox)
        [~, ksPValue, KS] = kstest(tFail, 'CDF', pd);
    else
        % Censored data: Kaplan-Meier vs fitted survival
        % ecdf with 'Censoring' computes the KM estimator (Statistics Toolbox)
        [S_km, t_km] = ecdf(times, 'Censoring', censored, ...
                            'Function', 'survivor');
        S_fitted = cdf(pd, t_km, 'upper');
        KS = max(abs(S_km - S_fitted));
        ksPValue = computeKSpValue(KS, nFail);
    end

    % --- Assemble result ---
    result.andersonDarling   = AD;
    result.adPValue          = adPValue;
    result.kolmogorovSmirnov = KS;
    result.ksPValue          = ksPValue;
    result.AIC               = params.AIC;
    result.BIC               = params.BIC;
    result.logLikelihood     = params.logLikelihood;
    result.distribution      = distribution;
end

%--------------------------------------------------------------------------
function pval = computeKSpValue(D, n)
% computeKSpValue Approximate p-value for KM-based K-S statistic
%   Uses the asymptotic formula with n = number of failures.

    lambda = (sqrt(n) + 0.12 + 0.11/sqrt(n)) * D;

    pval = 0;
    for j = 1:100
        pval = pval + 2 * (-1)^(j-1) * exp(-2 * j^2 * lambda^2);
    end

    pval = max(0, min(1, pval));
end

%--------------------------------------------------------------------------
function [times, censored, distribution, params] = parseInputs(data, varargin)
% parseInputs Accept ReliabilityData or (times, censored) followed by distribution and params

    if isa(data, 'reliability.utils.ReliabilityData')
        times    = data.Time;
        censored = data.Censored;
        if numel(varargin) < 2
            error('reliability:lifedist:goodnessOfFit:MissingArgs', ...
                'distribution and params arguments are required.');
        end
        distribution = varargin{1};
        params       = varargin{2};
    elseif isnumeric(data)
        if numel(varargin) < 3
            error('reliability:lifedist:goodnessOfFit:MissingArgs', ...
                'censored, distribution, and params arguments are required.');
        end
        times        = data(:);
        censored     = logical(varargin{1}(:));
        distribution = varargin{2};
        params       = varargin{3};
    else
        error('reliability:lifedist:goodnessOfFit:InvalidInput', ...
            'First argument must be a ReliabilityData object or numeric vector.');
    end

    if numel(times) ~= numel(censored)
        error('reliability:lifedist:goodnessOfFit:LengthMismatch', ...
            'times (%d) and censored (%d) must have the same length.', ...
            numel(times), numel(censored));
    end

    if ~ischar(distribution) && ~isstring(distribution)
        error('reliability:lifedist:goodnessOfFit:InvalidDist', ...
            'distribution must be a character vector or string.');
    end
    distribution = char(distribution);
end

