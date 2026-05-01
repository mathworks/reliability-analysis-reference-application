classdef test_weibull_parameter_recovery < matlab.unittest.TestCase
    % Validate that Weibull fitting recovers known parameters within 10% error
    methods (Test)
        function testRecoveryBeta1Eta500(testCase)
            rng(1000);
            beta = 1.0; eta = 500;
            times = wblrnd(eta, beta, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitWeibull(times, cens);
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.10);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.10);
        end
        function testRecoveryBeta2Eta1000(testCase)
            rng(1001);
            beta = 2.0; eta = 1000;
            times = wblrnd(eta, beta, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitWeibull(times, cens);
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.10);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.10);
        end
        function testRecoveryBeta3p5Eta2000(testCase)
            rng(1002);
            beta = 3.5; eta = 2000;
            times = wblrnd(eta, beta, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitWeibull(times, cens);
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.10);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.10);
        end
        function testRecoveryWithCensoring30pct(testCase)
            rng(1003);
            beta = 2.0; eta = 1000;
            trueTimes = wblrnd(eta, beta, 300, 1);
            censorTime = quantile(trueTimes, 0.70);
            cens = trueTimes > censorTime;
            times = min(trueTimes, censorTime);
            result = reliability.lifedist.fitWeibull(times, cens);
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.10);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.10);
        end
        function testRecoveryWithCensoring50pct(testCase)
            rng(1004);
            beta = 1.5; eta = 750;
            trueTimes = wblrnd(eta, beta, 300, 1);
            censorTime = quantile(trueTimes, 0.50);
            cens = trueTimes > censorTime;
            times = min(trueTimes, censorTime);
            result = reliability.lifedist.fitWeibull(times, cens);
            % Wider tolerance for 50% censoring
            testCase.verifyEqual(result.shape, beta, 'RelTol', 0.15);
            testCase.verifyEqual(result.scale, eta, 'RelTol', 0.15);
        end
    end
end
