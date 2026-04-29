function result = commonShapeTest(data, varargin)
% commonShapeTest Test for common Weibull shape parameter across stress levels
%
%   result = commonShapeTest(data)
%   result = commonShapeTest(data, 'Alpha', 0.05)
%   result = commonShapeTest({rd1, rd2, rd3})
%
% Tests the null hypothesis that the Weibull shape parameter is the same
% across all stress levels, using a likelihood ratio test.
%
% Inputs:
%   data - reliability.utils.ReliabilityData with multiple stress levels
%          OR cell array of ReliabilityData objects (one per stress level)
%
% Name-Value Parameters:
%   Alpha - Significance level (default: 0.05)
%
% Output:
%   result - struct with fields:
%     .testStatistic    - Likelihood ratio test statistic
%     .pValue           - p-value (chi-squared distribution)
%     .degreesOfFreedom - df = numLevels - 1
%     .commonShape      - MLE of common shape parameter (if null holds)
%     .individualShapes - Shape parameter at each level
%     .reject           - true if reject null hypothesis (shapes differ)
%     .alpha            - Significance level used
%     .stressLevels     - Stress levels tested
%
% Example:
%   rd = reliability.utils.ReliabilityData( ...
%       [100;200;150;50;80;60], [0;0;0;0;0;0], ...
%       'StressLevel', [85;85;85;125;125;125]);
%   result = reliability.acceleration.commonShapeTest(rd);
%
% See also: reliability.lifedist.fitWeibull, reliability.acceleration.arrhenius

    % --- Parse inputs ---
    ip = inputParser;
    addRequired(ip, 'data');
    addParameter(ip, 'Alpha', 0.05, ...
        @(x) isscalar(x) && isnumeric(x) && x > 0 && x < 1);
    parse(ip, data, varargin{:});

    alphaLevel = ip.Results.Alpha;

    % --- Build cell array of data per stress level ---
    if isa(data, 'reliability.utils.ReliabilityData')
        levels = data.uniqueStressLevels();
        if isempty(levels) || numel(levels) < 2
            error('reliability:acceleration:commonShapeTest:InsufficientLevels', ...
                'At least 2 stress levels are required.');
        end
        groups = cell(numel(levels), 1);
        for k = 1:numel(levels)
            groups{k} = data.filterByStress(levels(k));
        end
        stressLevels = levels(:);
    elseif iscell(data)
        numGroups = numel(data);
        if numGroups < 2
            error('reliability:acceleration:commonShapeTest:InsufficientLevels', ...
                'At least 2 groups are required.');
        end
        groups = data(:);
        stressLevels = (1:numGroups)';
        for k = 1:numGroups
            sl = groups{k}.uniqueStressLevels();
            if ~isempty(sl)
                stressLevels(k) = sl(1);
            end
        end
    else
        error('reliability:acceleration:commonShapeTest:InvalidInput', ...
            'Input must be a ReliabilityData object or cell array of ReliabilityData.');
    end

    numLevels = numel(groups);

    % --- Fit Weibull individually at each level ---
    individualShapes = zeros(numLevels, 1);
    LL_individual    = zeros(numLevels, 1);

    timesCell    = cell(numLevels, 1);
    censoredCell = cell(numLevels, 1);

    for k = 1:numLevels
        fitK = reliability.lifedist.fitWeibull(groups{k});
        individualShapes(k) = fitK.shape;
        LL_individual(k)    = fitK.logLikelihood;
        timesCell{k}        = groups{k}.Time(:);
        censoredCell{k}     = groups{k}.Censored(:);
    end

    LL_ind_total = sum(LL_individual);

    % --- Fit with common shape across all levels ---
    % Profile log-likelihood: for a given common beta, the optimal scale
    % at each level k is eta_k = (sum(t_i^beta) / d_k)^(1/beta)
    % where d_k is the number of failures at level k.

    betaRange = [min(individualShapes) * 0.1, max(individualShapes) * 10];
    betaRange(1) = max(betaRange(1), 0.01);

    commonBeta = fminbnd(@(b) -profileLogLik(b, timesCell, censoredCell), ...
        betaRange(1), betaRange(2), optimset('TolX', 1e-8));

    LL_common = profileLogLik(commonBeta, timesCell, censoredCell);

    % --- Likelihood ratio test ---
    LR = 2 * (LL_ind_total - LL_common);
    LR = max(LR, 0); % guard against numerical noise
    df = numLevels - 1;
    pValue = 1 - chi2cdf(LR, df);

    % --- Assemble result ---
    result.testStatistic    = LR;
    result.pValue           = pValue;
    result.degreesOfFreedom = df;
    result.commonShape      = commonBeta;
    result.individualShapes = individualShapes;
    result.reject           = pValue < alphaLevel;
    result.alpha            = alphaLevel;
    result.stressLevels     = stressLevels;
end

%--------------------------------------------------------------------------
function LL = profileLogLik(beta, timesCell, censoredCell)
% profileLogLik Compute profile log-likelihood for common shape beta

    LL = 0;
    for k = 1:numel(timesCell)
        t = timesCell{k};
        c = censoredCell{k};
        d_k = sum(~c); % number of failures

        if d_k == 0
            % No failures: only censored contribution
            % Need to estimate eta differently; use all observations
            eta_k = (sum(t.^beta) / numel(t))^(1/beta);
        else
            eta_k = (sum(t.^beta) / d_k)^(1/beta);
        end

        tNorm = t ./ eta_k;

        % Uncensored contributions
        if d_k > 0
            LL = LL + sum(log(beta/eta_k) + (beta-1).*log(tNorm(~c)) - tNorm(~c).^beta);
        end
        % Censored contributions
        if any(c)
            LL = LL + sum(-tNorm(c).^beta);
        end
    end
end
