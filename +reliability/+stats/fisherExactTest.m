function result = fisherExactTest(table2x2)
% fisherExactTest Fisher's exact test for 2x2 contingency tables
%
%   result = fisherExactTest([a b; c d])
%
%   Performs Fisher's exact test on a 2x2 contingency table using the
%   hypergeometric distribution. Computes two-sided, left-tail, and
%   right-tail p-values along with the sample odds ratio.
%
% Input:
%   table2x2 - 2x2 matrix of non-negative integer counts
%
% Output:
%   result - struct with:
%     .pValue      - Two-sided p-value
%     .pValueLeft  - Left-tail p-value
%     .pValueRight - Right-tail p-value
%     .oddsRatio   - Sample odds ratio (a*d)/(b*c)
%     .table       - Input table
%
% Examples:
%   % Test whether treatment and outcome are independent
%   r = reliability.stats.fisherExactTest([3 1; 1 3])
%
%   % Larger table
%   r = reliability.stats.fisherExactTest([10 5; 2 8])
%
% See also reliability.stats.confidenceInterval

    % --- Input Validation ---
    validateattributes(table2x2, {'numeric'}, ...
        {'2d', 'nonnegative', 'integer', 'size', [2 2]}, ...
        'fisherExactTest', 'table2x2');

    % Get results
    [~, pValue, stats] = fishertest(table2x2);
    [~, pValueLeft] = fishertest(table2x2, 'Tail', 'left');
    [~, pValueRight] = fishertest(table2x2, 'Tail', 'Right');


    % --- Build result struct ---
    result.pValue      = pValue;
    result.pValueLeft  = pValueLeft;
    result.pValueRight = pValueRight;
    result.oddsRatio   = stats.OddsRatio;
    result.table       = table2x2;
end