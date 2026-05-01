classdef test_goodness_of_fit < matlab.unittest.TestCase
    methods (Test)
        function testWeibullDataPassesWeibullTest(testCase)
            rng(50);
            times = wblrnd(1000, 2, 100, 1);
            censored = false(100, 1);
            fitResult = reliability.lifedist.fitWeibull(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Weibull', fitResult);
            % Should not reject - p-value should be reasonably large
            testCase.verifyGreaterThan(gof.ksPValue, 0.01);
        end
        function testMismatchedDistribution(testCase)
            rng(51);
            % Generate exponential data, fit Weibull (should still fit ok since exp is Weibull with beta=1)
            times = exprnd(500, 100, 1);
            censored = false(100, 1);
            fitResult = reliability.lifedist.fitWeibull(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Weibull', fitResult);
            testCase.verifyTrue(isfinite(gof.andersonDarling));
            testCase.verifyTrue(isfinite(gof.kolmogorovSmirnov));
        end
        function testStatisticsArePositive(testCase)
            rng(52);
            times = lognrnd(6, 0.5, 80, 1);
            censored = false(80, 1);
            fitResult = reliability.lifedist.fitLognormal(times, censored);
            gof = reliability.lifedist.goodnessOfFit(times, censored, 'Lognormal', fitResult);
            testCase.verifyGreaterThan(gof.andersonDarling, 0);
            testCase.verifyGreaterThan(gof.kolmogorovSmirnov, 0);
        end
    end
end
