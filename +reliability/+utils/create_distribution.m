function pd = create_distribution(result)
%CREATE_DISTRIBUTION Build a probability distribution object from a fit result.
%   pd = create_distribution(result)
%
%   Takes a fit result struct (from weibull_fit, lognormal_fit, exponential_fit,
%   or their camelCase equivalents) and returns a makedist probability
%   distribution object.
%
%   Supported distributions:
%     'Weibull'      - uses result.shape (A = scale, B = shape)
%     'Lognormal'    - uses result.mu, result.sigma
%     'Exponential'  - uses result.rate (mu = 1/rate = meanLife)
%
%   Example:
%     res = reliability.lifedist.weibull_fit(time, censor);
%     pd  = reliability.utils.create_distribution(res);
%     R   = 1 - cdf(pd, 1000);  % reliability at t = 1000

    if ~isstruct(result) || ~isfield(result, 'distribution')
        error('reliability:utils:create_distribution:InvalidInput', ...
            'Input must be a fit result struct with a ''distribution'' field.');
    end

    dist = lower(result.distribution);
    switch dist
        case 'weibull'
            % MATLAB makedist Weibull: A = scale, B = shape
            pd = makedist('Weibull', 'A', result.scale, 'B', result.shape);

        case 'lognormal'
            pd = makedist('Lognormal', 'mu', result.mu, 'sigma', result.sigma);

        case 'exponential'
            % MATLAB makedist Exponential: mu = mean life = 1/rate
            if isfield(result, 'meanLife')
                mu = result.meanLife;
            elseif isfield(result, 'mean_life')
                mu = result.mean_life;
            else
                mu = 1 / result.rate;
            end
            pd = makedist('Exponential', 'mu', mu);

        otherwise
            error('reliability:utils:create_distribution:UnsupportedDist', ...
                'Unsupported distribution: ''%s''. Use Weibull, Lognormal, or Exponential.', ...
                result.distribution);
    end
end
