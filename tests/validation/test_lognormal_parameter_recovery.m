classdef test_lognormal_parameter_recovery < matlab.unittest.TestCase
    methods (Test)
        function testRecoveryMu6Sigma0p5(testCase)
            rng(2000);
            mu = 6.0; sigma = 0.5;
            times = lognrnd(mu, sigma, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitLognormal(times, cens);
            testCase.verifyEqual(result.mu, mu, 'RelTol', 0.10);
            testCase.verifyEqual(result.sigma, sigma, 'RelTol', 0.10);
        end
        function testRecoveryMu7Sigma1(testCase)
            rng(2001);
            mu = 7.0; sigma = 1.0;
            times = lognrnd(mu, sigma, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitLognormal(times, cens);
            testCase.verifyEqual(result.mu, mu, 'RelTol', 0.10);
            testCase.verifyEqual(result.sigma, sigma, 'RelTol', 0.10);
        end
        function testRecoveryWithCensoring(testCase)
            rng(2002);
            mu = 6.5; sigma = 0.8;
            trueTimes = lognrnd(mu, sigma, 300, 1);
            censorTime = quantile(trueTimes, 0.70);
            cens = trueTimes > censorTime;
            times = min(trueTimes, censorTime);
            result = reliability.lifedist.fitLognormal(times, cens);
            testCase.verifyEqual(result.mu, mu, 'RelTol', 0.10);
            testCase.verifyEqual(result.sigma, sigma, 'RelTol', 0.10);
        end
        function testMedianLifeRecovery(testCase)
            rng(2003);
            mu = 6.0; sigma = 0.5;
            times = lognrnd(mu, sigma, 200, 1);
            cens = false(200, 1);
            result = reliability.lifedist.fitLognormal(times, cens);
            expectedMedian = exp(mu);
            testCase.verifyEqual(result.medianLife, expectedMedian, 'RelTol', 0.10);
        end
    end
end
