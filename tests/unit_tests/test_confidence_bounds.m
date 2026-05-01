classdef test_confidence_bounds < matlab.unittest.TestCase
    methods (Test)
        function testZeroFailures(testCase)
            result = reliability.stats.binomialReliability(0, 100, 'Confidence', 0.90);
            testCase.verifyEqual(result.reliability, 1.0);
            testCase.verifyGreaterThan(result.lowerReliability, 0.95);
        end
        function testSomeFailures(testCase)
            result = reliability.stats.binomialReliability(5, 100, 'Confidence', 0.95);
            testCase.verifyEqual(result.reliability, 0.95, 'AbsTol', 1e-10);
            testCase.verifyLessThan(result.lowerReliability, 0.95);
            testCase.verifyGreaterThan(result.upperReliability, 0.95);
        end
        function testPPM(testCase)
            result = reliability.stats.binomialReliability(10, 1000);
            testCase.verifyEqual(result.ppm, 10000, 'AbsTol', 1e-10);
        end
        function testAllFailed(testCase)
            result = reliability.stats.binomialReliability(50, 50);
            testCase.verifyEqual(result.reliability, 0);
        end
    end
end
