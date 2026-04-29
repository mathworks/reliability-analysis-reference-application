function result = binomial_prob(k, n, p, varargin)
%BINOMIAL_PROB Compute binomial distribution statistics.
%   result = binomial_prob(k, n, p)
%
%   The app expects PMF, CDF, mean, variance, std for B(n, p) at k.

    result.pmf      = binopdf(k, n, p);          % P(X = k)
    result.cdf      = binocdf(k, n, p);           % P(X <= k)
    result.mean     = n * p;                       % E[X]
    result.variance = n * p * (1 - p);             % Var(X)
    result.std      = sqrt(result.variance);       % Std(X)

    % Also include reliability-style fields for backward compat
    result.reliability      = 1 - p;
    result.unreliability    = p;
    result.failures         = k;
    result.total            = n;
end
