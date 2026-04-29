function result = exponential_fit(time, censor, varargin)
%EXPONENTIAL_FIT Compatibility shim: forwards to fitExponential.
%   result = exponential_fit(time, censor)
%   result = exponential_fit(time, censor, 'Confidence', 0.95)
%
%   Accepts old-style positional (time, censor) arguments,
%   calls reliability.lifedist.fitExponential, and adds snake_case
%   field aliases to the result struct.

    result = reliability.lifedist.fitExponential(time, double(censor), varargin{:});

    % Add snake_case aliases for backward compatibility
    result.log_likelihood  = result.logLikelihood;
    result.mean_life       = result.meanLife;
    result.rate_ci         = result.rateBounds;
    result.mean_life_ci    = result.meanLifeBounds;
    result.aic             = result.AIC;
    result.bic             = result.BIC;
    result.n_total         = result.nTotal;
    result.n_failed        = result.nFailed;
    result.n_censored      = result.nCensored;

    % App-expected aliases (no underscore)
    result.lambda      = result.rate;
    result.lambda_ci   = result.rateBounds;
    result.meanlife    = result.meanLife;
    result.meanlife_ci = result.meanLifeBounds;

    % Approximate standard errors from confidence bounds
    z = norminv((1 + result.confidence) / 2);
    result.lambda_se   = (result.rateBounds(2) - result.rateBounds(1)) / (2 * z);
    result.meanlife_se = (result.meanLifeBounds(2) - result.meanLifeBounds(1)) / (2 * z);

    % Goodness-of-fit tests
    gof = reliability.lifedist.goodnessOfFit(time, double(censor), 'Exponential', result);
    result.ad_statistic = gof.andersonDarling;
    result.ad_pvalue    = gof.adPValue;
    result.ks_statistic = gof.kolmogorovSmirnov;
    result.ks_pvalue    = gof.ksPValue;
end
