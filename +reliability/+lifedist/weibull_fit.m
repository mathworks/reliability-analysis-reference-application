function result = weibull_fit(time, censor, varargin)
%WEIBULL_FIT Compatibility shim: forwards to fitWeibull.
%   result = weibull_fit(time, censor)
%   result = weibull_fit(time, censor, 'Confidence', 0.95)
%
%   Accepts old-style positional (time, censor) arguments,
%   calls reliability.lifedist.fitWeibull, and adds snake_case
%   field aliases to the result struct.

    result = reliability.lifedist.fitWeibull(time, double(censor), varargin{:});

    % Add snake_case aliases for backward compatibility
    result.log_likelihood = result.logLikelihood;
    result.shape_ci       = result.shapeBounds;
    result.scale_ci       = result.scaleBounds;
    result.aic            = result.AIC;
    result.bic            = result.BIC;
    result.n_total        = result.nTotal;
    result.n_failed       = result.nFailed;
    result.n_censored     = result.nCensored;

    % Approximate standard errors from confidence bounds
    z = norminv((1 + result.confidence) / 2);
    result.shape_se = (result.shapeBounds(2) - result.shapeBounds(1)) / (2 * z);
    result.scale_se = (result.scaleBounds(2) - result.scaleBounds(1)) / (2 * z);

    % Goodness-of-fit tests
    gof = reliability.lifedist.goodnessOfFit(time, double(censor), 'Weibull', result);
    result.ad_statistic = gof.andersonDarling;
    result.ad_pvalue    = gof.adPValue;
    result.ks_statistic = gof.kolmogorovSmirnov;
    result.ks_pvalue    = gof.ksPValue;
end
