classdef test_weibull_fit < matlab.unittest.TestCase
    methods (Test)
        function testBasicFit(testCase)
            rng(42);
            % Generate Weibull data with known parameters
            beta = 2.0; eta = 1000;
            n = 100;
            times = wblrnd(eta, beta, n, 1);
            censored = false(n, 1);

            result = reliability.lifedist.fitWeibull(times, censored);
            testCase.verifyEqual(result.distribution, 'Weibull');
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.15);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.15);
        end
        function testWithCensoring(testCase)
            rng(43);
            beta = 1.5; eta = 500;
            n = 200;
            trueTimes = wblrnd(eta, beta, n, 1);
            censorTime = 400;
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            result = reliability.lifedist.fitWeibull(times, censored);
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.20);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.20);
        end
        function testAICBIC(testCase)
            rng(44);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);
            result = reliability.lifedist.fitWeibull(times, censored);
            testCase.verifyTrue(isfinite(result.AIC));
            testCase.verifyTrue(isfinite(result.BIC));
            testCase.verifyTrue(result.AIC < result.BIC);
        end
        function testReliabilityDataInput(testCase)
            rng(45);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);
            data = reliability.utils.ReliabilityData(times, censored, 'Label', 'Test');
            result = reliability.lifedist.fitWeibull(data);
            testCase.verifyTrue(result.shape > 0);
            testCase.verifyTrue(result.scale > 0);
        end
        function testConfidenceBounds(testCase)
            rng(46);
            times = wblrnd(1000, 2, 100, 1);
            censored = false(100, 1);
            result = reliability.lifedist.fitWeibull(times, censored, 'Confidence', 0.90);
            testCase.verifyLessThan(result.shapeBounds(1), result.shape);
            testCase.verifyGreaterThan(result.shapeBounds(2), result.shape);
            testCase.verifyLessThan(result.scaleBounds(1), result.scale);
            testCase.verifyGreaterThan(result.scaleBounds(2), result.scale);
        end
    end
end
