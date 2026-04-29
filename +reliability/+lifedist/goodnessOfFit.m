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
%   function. The A-D test uses only uncensored observations and is known
%   to be biased with censored data — rely on the K-S test instead.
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
        % Censored data: A-D on failures only (biased — not valid for
        % censored data; rely on K-S test instead)
        F = cdf(pd, tFail);
        F = max(F, 1e-15);
        F = min(F, 1 - 1e-15);
        iVec = (1:nFail)';
        AD = -nFail - (1/nFail) * sum((2*iVec - 1) .* ...
            (log(F) + log(1 - F(nFail + 1 - iVec))));
        adPValue = computeADpValue(AD, nFail);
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
        S_fitted = 1 - cdf(pd, t_km);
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
function pval = computeADpValue(AD, n)
% computeADpValue Approximate p-value for Anderson-Darling statistic
%   Used only for censored-data fallback (failures-only AD).
%   Uses the modified AD statistic and D'Agostino & Stephens (1986).

    ADstar = AD * (1 + 0.75/n + 2.25/n^2);

    if ADstar >= 0.6
        pval = exp(1.2937 - 5.709*ADstar + 0.0186*ADstar^2);
    elseif ADstar > 0.34
        pval = exp(0.9177 - 4.279*ADstar - 0.1518*ADstar^2);
    elseif ADstar > 0.2
        pval = 1 - exp(-8.318 + 42.796*ADstar - 59.938*ADstar^2);
    else
        pval = 1 - exp(-13.436 + 101.14*ADstar - 223.73*ADstar^2);
    end

    pval = max(0, min(1, pval));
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
