classdef test_confidence_interval < matlab.unittest.TestCase
    methods (Test)
        function testClopperPearsonBasic(testCase)
            % 5 successes in 20 trials, 95% CI
            result = reliability.stats.confidenceInterval(5, 20, 0.95, 'Method', 'clopper-pearson');
            testCase.verifyEqual(result.estimate, 0.25, 'AbsTol', 1e-10);
            testCase.verifyLessThan(result.lower, 0.25);
            testCase.verifyGreaterThan(result.upper, 0.25);
            testCase.verifyGreaterThanOrEqual(result.lower, 0);
            testCase.verifyLessThanOrEqual(result.upper, 1);
        end
        function testCPZeroSuccesses(testCase)
            % x=0: lower should be 0
            result = reliability.stats.confidenceInterval(0, 20, 0.95, 'Method', 'clopper-pearson');
            testCase.verifyEqual(result.lower, 0);
            testCase.verifyGreaterThan(result.upper, 0);
        end
        function testCPAllSuccesses(testCase)
            % x=n: upper should be 1
            result = reliability.stats.confidenceInterval(20, 20, 0.95, 'Method', 'clopper-pearson');
            testCase.verifyEqual(result.upper, 1);
            testCase.verifyLessThan(result.lower, 1);
        end
        function testWilson(testCase)
            result = reliability.stats.confidenceInterval(10, 50, 0.95, 'Method', 'wilson');
            testCase.verifyEqual(result.estimate, 0.2, 'AbsTol', 1e-10);
            testCase.verifyLessThan(result.lower, 0.2);
            testCase.verifyGreaterThan(result.upper, 0.2);
        end
        function testAgrestiCoull(testCase)
            result = reliability.stats.confidenceInterval(10, 50, 0.95, 'Method', 'agresti-coull');
            testCase.verifyEqual(result.estimate, 0.2, 'AbsTol', 1e-10);
            testCase.verifyLessThan(result.lower, 0.2);
            testCase.verifyGreaterThan(result.upper, 0.2);
        end
        function testWiderCIWithHigherConfidence(testCase)
            result90 = reliability.stats.confidenceInterval(10, 50, 0.90);
            result99 = reliability.stats.confidenceInterval(10, 50, 0.99);
            width90 = result90.upper - result90.lower;
            width99 = result99.upper - result99.lower;
            testCase.verifyGreaterThan(width99, width90);
        end
        function testMethodsAgree(testCase)
            % All methods should give similar results for large n
            cp = reliability.stats.confidenceInterval(50, 500, 0.95, 'Method', 'clopper-pearson');
            wi = reliability.stats.confidenceInterval(50, 500, 0.95, 'Method', 'wilson');
            ac = reliability.stats.confidenceInterval(50, 500, 0.95, 'Method', 'agresti-coull');
            testCase.verifyEqual(cp.lower, wi.lower, 'AbsTol', 0.01);
            testCase.verifyEqual(cp.lower, ac.lower, 'AbsTol', 0.01);
        end
    end
end
