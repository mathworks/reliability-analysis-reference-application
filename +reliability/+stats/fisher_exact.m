function result = fisher_exact(table_data, varargin)
%FISHER_EXACT Compatibility shim: forwards to fisherExactTest.
%   result = fisher_exact(table_data)
%   result = fisher_exact(table_data, 'tail', 'right', 'alpha', 0.01)
%
%   Adds all fields the Statistics app expects:
%     p_value, significant, tail, alpha, odds_ratio,
%     ci_lower, ci_upper, row1_proportion, row2_proportion, effect_size

    % Parse optional parameters (not passed to core)
    alpha = 0.05;
    tail  = 'both';
    for k = 1:2:numel(varargin)-1
        switch lower(varargin{k})
            case 'alpha', alpha = varargin{k+1};
            case 'tail',  tail  = lower(varargin{k+1});
        end
    end

    result = reliability.stats.fisherExactTest(table_data);

    % Snake_case aliases from core
    result.p_value_both  = result.pValue;
    result.p_value_left  = result.pValueLeft;
    result.p_value_right = result.pValueRight;
    result.odds_ratio    = result.oddsRatio;

    % Select p-value based on tail
    switch tail
        case 'both',  result.p_value = result.pValue;
        case 'right', result.p_value = result.pValueRight;
        case 'left',  result.p_value = result.pValueLeft;
        otherwise,    result.p_value = result.pValue;
    end

    % Significance flag
    result.significant = result.p_value < alpha;
    result.tail        = tail;
    result.alpha       = alpha;

    % --- Compute fields the app expects but core doesn't provide ---
    a = table_data(1,1); b = table_data(1,2);
    c = table_data(2,1); d = table_data(2,2);

    % Odds ratio 95% CI (Woolf logit method)
    OR = result.oddsRatio;
    if a > 0 && b > 0 && c > 0 && d > 0
        se_logOR = sqrt(1/a + 1/b + 1/c + 1/d);
        z95 = 1.96;
        result.ci_lower = exp(log(OR) - z95 * se_logOR);
        result.ci_upper = exp(log(OR) + z95 * se_logOR);
    else
        result.ci_lower = 0;
        result.ci_upper = Inf;
    end

    % Group proportions
    result.row1_proportion = a / (a + b);
    result.row2_proportion = c / (c + d);

    % Effect size (risk difference)
    result.effect_size = result.row1_proportion - result.row2_proportion;
end
