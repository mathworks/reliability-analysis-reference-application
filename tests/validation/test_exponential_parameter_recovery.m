classdef test_exponential_parameter_recovery < matlab.unittest.TestCase
    methods (Test)
        function testRecoveryRate0p001(testCase)
            rng(3000);
            lambda = 0.001;
            meanLife = 1/lambda;
            times = exprnd(meanLife, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitExponential(times, cens);
            testCase.verifyEqual(result.rate, lambda, 'RelTol', 0.10);
            testCase.verifyEqual(result.meanLife, meanLife, 'RelTol', 0.10);
        end
        function testRecoveryMTTF500(testCase)
            rng(3001);
            meanLife = 500;
            times = exprnd(meanLife, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitExponential(times, cens);
            % Exponential has high variance, allow 15% tolerance
            testCase.verifyEqual(result.meanLife, meanLife, 'RelTol', 0.15);
        end
        function testRecoveryWithCensoring(testCase)
            rng(3002);
            meanLife = 1000;
            trueTimes = exprnd(meanLife, 300, 1);
            censorTime = quantile(trueTimes, 0.70);
            cens = trueTimes > censorTime;
            times = min(trueTimes, censorTime);
            result = reliability.lifedist.fitExponential(times, cens);
            testCase.verifyEqual(result.meanLife, meanLife, 'RelTol', 0.10);
        end
        function testShapeEssentiallyOne(testCase)
            % Exponential is Weibull with shape=1
            rng(3003);
            meanLife = 500;
            times = exprnd(meanLife, 200, 1);
            cens = false(200, 1);
            wblResult = reliability.lifedist.fitWeibull(times, cens);
            testCase.verifyEqual(wblResult.shape, 1.0, 'AbsTol', 0.15);
        end
    end
end
