function result = lognormal_fit(time, censor, varargin)
%LOGNORMAL_FIT Compatibility shim: forwards to fitLognormal.
%   result = lognormal_fit(time, censor)
%   result = lognormal_fit(time, censor, 'Confidence', 0.95)
%
%   Accepts old-style positional (time, censor) arguments,
%   calls reliability.lifedist.fitLognormal, and adds snake_case
%   field aliases to the result struct.

    result = reliability.lifedist.fitLognormal(time, double(censor), varargin{:});

    % Add snake_case aliases for backward compatibility
    result.log_likelihood = result.logLikelihood;
    result.mu_ci          = result.muBounds;
    result.sigma_ci       = result.sigmaBounds;
    result.median_life    = result.medianLife;
    result.aic            = result.AIC;
    result.bic            = result.BIC;
    result.n_total        = result.nTotal;
    result.n_failed       = result.nFailed;
    result.n_censored     = result.nCensored;

    % Approximate standard errors from confidence bounds
    z = norminv((1 + result.confidence) / 2);
    result.mu_se    = (result.muBounds(2) - result.muBounds(1)) / (2 * z);
    result.sigma_se = (result.sigmaBounds(2) - result.sigmaBounds(1)) / (2 * z);

    % Goodness-of-fit tests
    gof = reliability.lifedist.goodnessOfFit(time, double(censor), 'Lognormal', result);
    result.ad_statistic = gof.andersonDarling;
    result.ad_pvalue    = gof.adPValue;
    result.ks_statistic = gof.kolmogorovSmirnov;
    result.ks_pvalue    = gof.ksPValue;
end
