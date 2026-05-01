classdef test_sample_size_classical < matlab.unittest.TestCase
    methods (Test)
        function testBasicZeroFailure(testCase)
            % R=0.90, C=0.90, zero failures -> n=22
            result = reliability.stats.sampleSize(0.90, 0.90);
            testCase.verifyEqual(result.n, 22);
        end
        function testR99C90(testCase)
            % R=0.99, C=0.90 -> n=230
            result = reliability.stats.sampleSize(0.99, 0.90);
            testCase.verifyEqual(result.n, 230);
        end
        function testR99C95(testCase)
            % R=0.99, C=0.95 -> n=299
            result = reliability.stats.sampleSize(0.99, 0.95);
            testCase.verifyEqual(result.n, 299);
        end
        function testR999C90(testCase)
            result = reliability.stats.sampleSize(0.999, 0.90);
            testCase.verifyEqual(result.n, 2302);
        end
        function testWithAllowableFailures(testCase)
            % With 1 allowable failure, n should be larger
            result0 = reliability.stats.sampleSize(0.90, 0.90, 'NumFailures', 0);
            result1 = reliability.stats.sampleSize(0.90, 0.90, 'NumFailures', 1);
            testCase.verifyGreaterThan(result1.n, result0.n);
        end
        function testTestDurationAdjustment(testCase)
            % With TestDuration > 1, effective reliability increases (closer
            % to 1), which requires a larger sample size to demonstrate
            resultBase = reliability.stats.sampleSize(0.90, 0.90);
            resultLong = reliability.stats.sampleSize(0.90, 0.90, 'TestDuration', 2.0, 'Shape', 2);
            testCase.verifyGreaterThan(resultLong.n, resultBase.n);
        end
        function testMethodFieldCorrect(testCase)
            result = reliability.stats.sampleSize(0.95, 0.90);
            testCase.verifyEqual(result.method, 'classical');
        end
    end
end
