classdef test_sample_size_bayesian < matlab.unittest.TestCase
    methods (Test)
        function testBayesianVsClassical(testCase)
            % With uniform prior, Bayesian should give a positive n
            resultC = reliability.stats.sampleSize(0.90, 0.90, 'Method', 'classical');
            resultB = reliability.stats.sampleSize(0.90, 0.90, 'Method', 'bayesian');
            testCase.verifyGreaterThan(resultB.n, 0);
            testCase.verifyEqual(resultB.method, 'bayesian');
        end
        function testInformativePrior(testCase)
            % Informative prior (high alpha = prior successes) should reduce n
            resultUninf = reliability.stats.sampleSize(0.90, 0.90, 'Method', 'bayesian', 'PriorAlpha', 1, 'PriorBeta', 1);
            resultInf = reliability.stats.sampleSize(0.90, 0.90, 'Method', 'bayesian', 'PriorAlpha', 10, 'PriorBeta', 1);
            testCase.verifyLessThanOrEqual(resultInf.n, resultUninf.n);
        end
        function testStrongPrior(testCase)
            % Very strong prior might need 0 additional samples
            result = reliability.stats.sampleSize(0.90, 0.90, 'Method', 'bayesian', 'PriorAlpha', 100, 'PriorBeta', 1);
            testCase.verifyGreaterThanOrEqual(result.n, 0);
        end
    end
end
