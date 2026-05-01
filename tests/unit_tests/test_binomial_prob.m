classdef test_binomial_prob < matlab.unittest.TestCase
    methods (Test)
        function testPerfectReliability(testCase)
            result = reliability.stats.binomialReliability(0, 1000);
            testCase.verifyEqual(result.reliability, 1.0);
            testCase.verifyEqual(result.unreliability, 0);
        end
        function testHalfReliability(testCase)
            result = reliability.stats.binomialReliability(50, 100);
            testCase.verifyEqual(result.reliability, 0.5, 'AbsTol', 1e-10);
        end
        function testDPMO(testCase)
            result = reliability.stats.binomialReliability(1, 1000000);
            testCase.verifyEqual(result.ppm, 1, 'AbsTol', 1e-6);
        end
        function testBoundsMonotonicity(testCase)
            result = reliability.stats.binomialReliability(5, 100, 'Confidence', 0.95);
            testCase.verifyLessThanOrEqual(result.lowerReliability, result.reliability);
            testCase.verifyGreaterThanOrEqual(result.upperReliability, result.reliability);
        end
    end
end
