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

    % --- Extract cell counts ---
    a = table2x2(1,1);
    b = table2x2(1,2);
    c = table2x2(2,1);
    d = table2x2(2,2);

    % --- Marginals ---
    r1 = a + b;    % Row 1 total
    r2 = c + d;    % Row 2 total
    c1 = a + c;    % Column 1 total
    c2 = b + d;    % Column 2 total
    N  = a + b + c + d;  % Grand total

    % --- Compute probability for each possible table ---
    % Under H0, a ~ Hypergeometric(N, r1, c1)
    % Valid range for a: max(0, c1-r2) to min(r1, c1)
    kMin = max(0, c1 - r2);
    kMax = min(r1, c1);
    kVals = kMin:kMax;

    % Use gammaln for numerical stability
    logProbs = computeLogProbs(kVals, r1, r2, c1, c2, N);
    probs = exp(logProbs);

    % --- Observed probability ---
    obsIdx = find(kVals == a);
    pObs = probs(obsIdx);

    % --- Two-sided p-value: sum of probabilities <= observed probability ---
    pValue = sum(probs(probs <= pObs + eps(pObs)));
    pValue = min(pValue, 1.0);

    % --- Left-tail p-value: P(a <= observed) ---
    pValueLeft = sum(probs(kVals <= a));
    pValueLeft = min(pValueLeft, 1.0);

    % --- Right-tail p-value: P(a >= observed) ---
    pValueRight = sum(probs(kVals >= a));
    pValueRight = min(pValueRight, 1.0);

    % --- Odds ratio ---
    if b == 0 || c == 0
        oddsRatio = Inf;
    else
        oddsRatio = (a * d) / (b * c);
    end

    % --- Build result struct ---
    result.pValue      = pValue;
    result.pValueLeft  = pValueLeft;
    result.pValueRight = pValueRight;
    result.oddsRatio   = oddsRatio;
    result.table       = table2x2;
end

function logProbs = computeLogProbs(kVals, r1, r2, c1, c2, N)
% Compute log-probabilities of the hypergeometric distribution using gammaln
%   log P(k) = gammaln(r1+1) - gammaln(k+1) - gammaln(r1-k+1)
%            + gammaln(r2+1) - gammaln(c1-k+1) - gammaln(r2-c1+k+1)
%            - gammaln(N+1) + gammaln(c1+1) + gammaln(c2+1)
    logProbs = zeros(size(kVals));
    for i = 1:numel(kVals)
        k = kVals(i);
        logProbs(i) = gammaln(r1+1) - gammaln(k+1) - gammaln(r1-k+1) ...
                    + gammaln(r2+1) - gammaln(c1-k+1) - gammaln(r2-c1+k+1) ...
                    - gammaln(N+1) + gammaln(c1+1) + gammaln(c2+1);
    end
end
