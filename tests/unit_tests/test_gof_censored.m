classdef test_gof_censored < matlab.unittest.TestCase
% test_gof_censored Tests for goodnessOfFit with censored data.
% Verifies the Kaplan-Meier-based K-S test (via ecdf) gives valid results
% when data contains right-censored observations.

    methods (Test)

        function testCensoredWeibullKSPass(testCase)
            % Weibull data with 50% censoring — K-S should not reject
            rng(200);
            beta = 2; eta = 1000; n = 100;
            trueTimes = wblrnd(eta, beta, n, 1);
            censorTime = median(trueTimes);
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            fitResult = reliability.lifedist.fitWeibull(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Weibull', fitResult);

            testCase.verifyGreaterThan(gof.ksPValue, 0.05);
            testCase.verifyLessThan(gof.kolmogorovSmirnov, 0.2);
        end

        function testCensoredLognormalKSPass(testCase)
            % Lognormal data with heavy censoring — K-S should not reject
            rng(201);
            n = 100;
            trueTimes = lognrnd(7, 1, n, 1);
            censorTime = quantile(trueTimes, 0.30);  % ~70% censored
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            fitResult = reliability.lifedist.fitLognormal(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Lognormal', fitResult);

            testCase.verifyGreaterThan(gof.ksPValue, 0.05);
        end

        function testCensoredExponentialKSPass(testCase)
            % Exponential data with censoring — K-S should not reject
            rng(202);
            n = 100;
            trueTimes = exprnd(500, n, 1);
            censorTime = 400;
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            fitResult = reliability.lifedist.fitExponential(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Exponential', fitResult);

            testCase.verifyGreaterThan(gof.ksPValue, 0.05);
        end

        function testCensoredKSBetterThanUncensoredOnly(testCase)
            % With correct model and heavy censoring, KM-based K-S should
            % give a small statistic (good fit), unlike the old
            % failures-only approach which was biased
            rng(203);
            n = 200;
            trueTimes = lognrnd(7, 1, n, 1);
            censorTime = quantile(trueTimes, 0.25);  % ~75% censored
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            fitResult = reliability.lifedist.fitLognormal(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Lognormal', fitResult);

            % K-S statistic should be small for a well-fitting model
            testCase.verifyLessThan(gof.kolmogorovSmirnov, 0.15);
        end

        function testCompleteDataUsesBuiltinTests(testCase)
            % With no censoring, GOF should still work (uses adtest/kstest)
            rng(204);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);

            fitResult = reliability.lifedist.fitWeibull(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Weibull', fitResult);

            testCase.verifyTrue(isfinite(gof.andersonDarling));
            testCase.verifyTrue(isfinite(gof.kolmogorovSmirnov));
            testCase.verifyGreaterThanOrEqual(gof.adPValue, 0);
            testCase.verifyLessThanOrEqual(gof.adPValue, 1);
            testCase.verifyGreaterThanOrEqual(gof.ksPValue, 0);
            testCase.verifyLessThanOrEqual(gof.ksPValue, 1);
        end

        function testCensoredADStatIsFinite(testCase)
            % A-D on failures-only should still produce a finite statistic
            rng(205);
            n = 100;
            trueTimes = wblrnd(1000, 2, n, 1);
            censorTime = 800;
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            fitResult = reliability.lifedist.fitWeibull(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Weibull', fitResult);

            testCase.verifyTrue(isfinite(gof.andersonDarling));
            testCase.verifyGreaterThan(gof.andersonDarling, 0);
        end

        function testOutputFieldsComplete(testCase)
            rng(206);
            times = wblrnd(1000, 2, 60, 1);
            censored = [false(40,1); true(20,1)];
            fitResult = reliability.lifedist.fitWeibull(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Weibull', fitResult);

            testCase.verifyTrue(isfield(gof, 'andersonDarling'));
            testCase.verifyTrue(isfield(gof, 'adPValue'));
            testCase.verifyTrue(isfield(gof, 'kolmogorovSmirnov'));
            testCase.verifyTrue(isfield(gof, 'ksPValue'));
            testCase.verifyTrue(isfield(gof, 'AIC'));
            testCase.verifyTrue(isfield(gof, 'BIC'));
            testCase.verifyTrue(isfield(gof, 'logLikelihood'));
            testCase.verifyTrue(isfield(gof, 'distribution'));
        end
    end
end
