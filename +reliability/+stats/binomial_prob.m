function result = binomial_prob(k, n, p, varargin)
%BINOMIAL_PROB Compute binomial distribution statistics.
%   result = binomial_prob(k, n, p)
%
%   The app expects PMF, CDF, mean, variance, std for B(n, p) at k.
    pd = makedist('Binomial', 'N', n, 'p', p);
    result.pmf      = pdf(pd, k);             % P(X = k)
    result.cdf      = cdf(pd, k);             % P(X <= k)
    result.mean     = mean(pd);               % E[X]
    result.variance = var(pd);                % Var(X)
    result.std      = sqrt(result.variance);  % Std(X)

    % Also include reliability-style fields for backward compat
    result.reliability      = 1 - p;
    result.unreliability    = p;
    result.failures         = k;
    result.total            = n;
end
