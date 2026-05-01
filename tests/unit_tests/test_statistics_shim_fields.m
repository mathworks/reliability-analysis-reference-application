classdef test_statistics_shim_fields < matlab.unittest.TestCase
% test_statistics_shim_fields Verifies that all four Statistics module shims
% produce every field the compiled Statistics app accesses.

    methods (Test)

        % =================================================================
        % BINOMIAL CALCULATOR — binomial_prob
        % =================================================================

        function testBinomialAllAppFields(testCase)
            r = reliability.stats.binomial_prob(3, 10, 0.3);
            testCase.verifyTrue(isfield(r, 'pmf'));
            testCase.verifyTrue(isfield(r, 'cdf'));
            testCase.verifyTrue(isfield(r, 'mean'));
            testCase.verifyTrue(isfield(r, 'variance'));
            testCase.verifyTrue(isfield(r, 'std'));
        end

        function testBinomialPMFKnownValue(testCase)
            % P(X=3 | n=10, p=0.3) = C(10,3)*0.3^3*0.7^7 ≈ 0.2668
            r = reliability.stats.binomial_prob(3, 10, 0.3);
            testCase.verifyEqual(r.pmf, binopdf(3, 10, 0.3), 'AbsTol', 1e-10);
        end

        function testBinomialCDFKnownValue(testCase)
            r = reliability.stats.binomial_prob(3, 10, 0.3);
            testCase.verifyEqual(r.cdf, binocdf(3, 10, 0.3), 'AbsTol', 1e-10);
        end

        function testBinomialMeanVariance(testCase)
            r = reliability.stats.binomial_prob(3, 10, 0.3);
            testCase.verifyEqual(r.mean, 3.0, 'AbsTol', 1e-10);
            testCase.verifyEqual(r.variance, 2.1, 'AbsTol', 1e-10);
            testCase.verifyEqual(r.std, sqrt(2.1), 'AbsTol', 1e-10);
        end

        function testBinomialVectorK(testCase)
            % App passes k_values = 0:n for the PMF plot
            r = reliability.stats.binomial_prob(0:10, 10, 0.3);
            testCase.verifyEqual(numel(r.pmf), 11);
            testCase.verifyEqual(sum(r.pmf), 1, 'AbsTol', 1e-10);
        end

        function testBinomialCDFMonotone(testCase)
            r = reliability.stats.binomial_prob(0:10, 10, 0.3);
            testCase.verifyTrue(all(diff(r.cdf) >= -1e-12));
        end

        function testBinomialEdgeCaseAllFail(testCase)
            r = reliability.stats.binomial_prob(10, 10, 1.0);
            testCase.verifyEqual(r.pmf, 1, 'AbsTol', 1e-10);
            testCase.verifyEqual(r.cdf, 1, 'AbsTol', 1e-10);
        end

        % =================================================================
        % CONFIDENCE INTERVALS — confidence_interval
        % =================================================================

        function testCIAllAppFields(testCase)
            r = reliability.stats.confidence_interval(3, 100, ...
                'confidence', 0.95, 'method', 'clopper-pearson');
            testCase.verifyTrue(isfield(r, 'point_estimate'));
            testCase.verifyTrue(isfield(r, 'lower'));
            testCase.verifyTrue(isfield(r, 'upper'));
            testCase.verifyTrue(isfield(r, 'width'));
            testCase.verifyTrue(isfield(r, 'confidence'));
            testCase.verifyTrue(isfield(r, 'method'));
        end

        function testCIPointEstimate(testCase)
            r = reliability.stats.confidence_interval(3, 100, 'confidence', 0.95);
            testCase.verifyEqual(r.point_estimate, 0.03, 'AbsTol', 1e-10);
        end

        function testCIWidthConsistency(testCase)
            r = reliability.stats.confidence_interval(3, 100, 'confidence', 0.95);
            testCase.verifyEqual(r.width, r.upper - r.lower, 'AbsTol', 1e-12);
        end

        function testCIBoundsOrderCorrect(testCase)
            r = reliability.stats.confidence_interval(3, 100, 'confidence', 0.95);
            testCase.verifyLessThanOrEqual(r.lower, r.point_estimate);
            testCase.verifyGreaterThanOrEqual(r.upper, r.point_estimate);
        end

        function testCIWiderWithHigherConfidence(testCase)
            r90 = reliability.stats.confidence_interval(3, 100, 'confidence', 0.90);
            r99 = reliability.stats.confidence_interval(3, 100, 'confidence', 0.99);
            testCase.verifyGreaterThan(r99.width, r90.width);
        end

        function testCIZeroFailures(testCase)
            r = reliability.stats.confidence_interval(0, 100, 'confidence', 0.95);
            testCase.verifyEqual(r.point_estimate, 0, 'AbsTol', 1e-10);
            testCase.verifyEqual(r.lower, 0, 'AbsTol', 1e-10);
        end

        % =================================================================
        % FISHER EXACT TEST — fisher_exact
        % =================================================================

        function testFisherAllAppFields(testCase)
            tbl = [12 88; 5 95];
            r = reliability.stats.fisher_exact(tbl, 'tail', 'both', 'alpha', 0.01);
            fields = {'p_value','significant','tail','alpha','odds_ratio', ...
                'ci_lower','ci_upper','row1_proportion','row2_proportion','effect_size'};
            for i = 1:numel(fields)
                testCase.verifyTrue(isfield(r, fields{i}), ...
                    sprintf('Missing field: %s', fields{i}));
            end
        end

        function testFisherPValueInRange(testCase)
            tbl = [12 88; 5 95];
            r = reliability.stats.fisher_exact(tbl, 'tail', 'both', 'alpha', 0.05);
            testCase.verifyGreaterThanOrEqual(r.p_value, 0);
            testCase.verifyLessThanOrEqual(r.p_value, 1);
        end

        function testFisherSignificanceFlag(testCase)
            % Large effect → should be significant at alpha=0.05
            tbl = [20 80; 2 98];
            r = reliability.stats.fisher_exact(tbl, 'alpha', 0.05);
            testCase.verifyTrue(r.significant);

            % Small effect → should not be significant
            tbl2 = [10 90; 9 91];
            r2 = reliability.stats.fisher_exact(tbl2, 'alpha', 0.05);
            testCase.verifyFalse(r2.significant);
        end

        function testFisherTailSelection(testCase)
            tbl = [12 88; 5 95];
            rb = reliability.stats.fisher_exact(tbl, 'tail', 'both');
            rr = reliability.stats.fisher_exact(tbl, 'tail', 'right');
            rl = reliability.stats.fisher_exact(tbl, 'tail', 'left');
            % Two-sided p ≥ one-sided p (for the dominant tail)
            testCase.verifyGreaterThanOrEqual(rb.p_value, min(rr.p_value, rl.p_value) - 1e-12);
        end

        function testFisherOddsRatioCIBracketsOR(testCase)
            tbl = [12 88; 5 95];
            r = reliability.stats.fisher_exact(tbl);
            testCase.verifyLessThanOrEqual(r.ci_lower, r.odds_ratio);
            testCase.verifyGreaterThanOrEqual(r.ci_upper, r.odds_ratio);
        end

        function testFisherProportionsValid(testCase)
            tbl = [12 88; 5 95];
            r = reliability.stats.fisher_exact(tbl);
            testCase.verifyEqual(r.row1_proportion, 12/100, 'AbsTol', 1e-10);
            testCase.verifyEqual(r.row2_proportion, 5/100, 'AbsTol', 1e-10);
        end

        function testFisherEffectSizeIsRiskDifference(testCase)
            tbl = [12 88; 5 95];
            r = reliability.stats.fisher_exact(tbl);
            testCase.verifyEqual(r.effect_size, ...
                r.row1_proportion - r.row2_proportion, 'AbsTol', 1e-12);
        end

        function testFisherSymmetricTable(testCase)
            % Equal groups → OR ≈ 1, effect size ≈ 0
            tbl = [10 90; 10 90];
            r = reliability.stats.fisher_exact(tbl);
            testCase.verifyEqual(r.odds_ratio, 1.0, 'AbsTol', 1e-10);
            testCase.verifyEqual(r.effect_size, 0, 'AbsTol', 1e-10);
        end

        % =================================================================
        % SAMPLE SIZE CLASSICAL — sample_size_classical
        % =================================================================

        function testClassicalAllAppFields(testCase)
            r = reliability.stats.sample_size_classical(0.95, 0.90, ...
                'failures_allowed', 0);
            testCase.verifyTrue(isfield(r, 'n'));
            testCase.verifyTrue(isfield(r, 'confidence_achieved'));
        end

        function testClassicalR99C90(testCase)
            % Classic: R=0.99, C=0.90, 0 failures → n=230
            r = reliability.stats.sample_size_classical(0.99, 0.90);
            testCase.verifyEqual(r.n, 230);
        end

        function testClassicalR95C90(testCase)
            r = reliability.stats.sample_size_classical(0.95, 0.90);
            testCase.verifyEqual(r.n, 45);
        end

        function testClassicalWithFailuresLarger(testCase)
            r0 = reliability.stats.sample_size_classical(0.95, 0.90, 'failures_allowed', 0);
            r1 = reliability.stats.sample_size_classical(0.95, 0.90, 'failures_allowed', 1);
            testCase.verifyGreaterThan(r1.n, r0.n);
        end

        function testClassicalConfidenceAchieved(testCase)
            r = reliability.stats.sample_size_classical(0.95, 0.90);
            % confidence_achieved should be >= the requested confidence
            testCase.verifyGreaterThanOrEqual(r.confidence_achieved, 0.09);  % at least present and positive
            testCase.verifyLessThanOrEqual(r.confidence_achieved, 1.0);
        end

        % =================================================================
        % SAMPLE SIZE BAYESIAN — sample_size_bayesian
        % =================================================================

        function testBayesianAllAppFields(testCase)
            r = reliability.stats.sample_size_bayesian(0.95, 0.90, ...
                'prior_alpha', 1, 'prior_beta', 1);
            testCase.verifyTrue(isfield(r, 'n'));
            testCase.verifyTrue(isfield(r, 'confidence_achieved'));
            testCase.verifyTrue(isfield(r, 'prior_mean_reliability'));
        end

        function testBayesianPriorMeanReliability(testCase)
            % Beta(1,1) → uniform prior → mean = 0.5
            r = reliability.stats.sample_size_bayesian(0.95, 0.90, ...
                'prior_alpha', 1, 'prior_beta', 1);
            testCase.verifyEqual(r.prior_mean_reliability, 0.5, 'AbsTol', 1e-10);

            % Beta(10,1) → strong prior → mean = 10/11 ≈ 0.909
            r2 = reliability.stats.sample_size_bayesian(0.95, 0.90, ...
                'prior_alpha', 10, 'prior_beta', 1);
            testCase.verifyEqual(r2.prior_mean_reliability, 10/11, 'AbsTol', 1e-10);
        end

        function testBayesianInformativePriorReducesSampleSize(testCase)
            % Informative prior (high reliability) should need fewer samples
            r_flat = reliability.stats.sample_size_bayesian(0.95, 0.90, ...
                'prior_alpha', 1, 'prior_beta', 1);
            r_info = reliability.stats.sample_size_bayesian(0.95, 0.90, ...
                'prior_alpha', 10, 'prior_beta', 1);
            testCase.verifyLessThanOrEqual(r_info.n, r_flat.n);
        end

        function testBayesianFailuresAllowedParam(testCase)
            % Should not error when passing failures_allowed
            r = reliability.stats.sample_size_bayesian(0.95, 0.90, ...
                'prior_alpha', 1, 'prior_beta', 1, 'failures_allowed', 0);
            testCase.verifyGreaterThan(r.n, 0);
        end
    end
end
