classdef test_compare_distributions < matlab.unittest.TestCase
    methods (Test)
        %% Weibull data — best fit should be Weibull
        function testWeibullDataSelectsWeibull(testCase)
            rng(200);
            times = wblrnd(1000, 2.5, 200, 1);
            censored = false(200, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyEqual(comp.bestByAIC, 'Weibull');
        end

        %% Lognormal data — best fit should be Lognormal
        function testLognormalDataSelectsLognormal(testCase)
            rng(201);
            times = lognrnd(7, 0.5, 200, 1);
            censored = false(200, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyEqual(comp.bestByAIC, 'Lognormal');
        end

        %% Exponential data — best fit should be Exponential
        function testExponentialDataSelectsExponential(testCase)
            rng(202);
            times = exprnd(500, 200, 1);
            censored = false(200, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyEqual(comp.bestByAIC, 'Exponential');
        end

        %% Akaike weights sum to 1
        function testAkaikeWeightsSumToOne(testCase)
            rng(203);
            times = wblrnd(1000, 2, 100, 1);
            censored = false(100, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyEqual(sum(comp.akaikeWeights), 1.0, 'AbsTol', 1e-10);
        end

        %% Delta AIC — best model has delta = 0
        function testDeltaAICBestIsZero(testCase)
            rng(204);
            times = wblrnd(1000, 2, 100, 1);
            censored = false(100, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            [~, bestIdx] = min(comp.AIC);
            testCase.verifyEqual(comp.deltaAIC(bestIdx), 0, 'AbsTol', 1e-10);
        end

        %% All delta AIC values non-negative
        function testDeltaAICNonNegative(testCase)
            rng(205);
            times = exprnd(500, 50, 1);
            censored = false(50, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyGreaterThanOrEqual(comp.deltaAIC, 0);
        end

        %% Ranking table is sorted by AIC
        function testRankingTableSorted(testCase)
            rng(206);
            times = wblrnd(1000, 2, 100, 1);
            censored = false(100, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            aicInTable = comp.rankingTable.AIC;
            testCase.verifyTrue(issorted(aicInTable));
        end

        %% Output fields complete
        function testOutputFields(testCase)
            rng(207);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyTrue(isfield(comp, 'fits'));
            testCase.verifyTrue(isfield(comp, 'names'));
            testCase.verifyTrue(isfield(comp, 'AIC'));
            testCase.verifyTrue(isfield(comp, 'BIC'));
            testCase.verifyTrue(isfield(comp, 'deltaAIC'));
            testCase.verifyTrue(isfield(comp, 'akaikeWeights'));
            testCase.verifyTrue(isfield(comp, 'bestByAIC'));
            testCase.verifyTrue(isfield(comp, 'bestByBIC'));
            testCase.verifyTrue(isfield(comp, 'rankingTable'));
        end

        %% Three fits returned
        function testThreeFits(testCase)
            rng(208);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyEqual(numel(comp.fits), 3);
            testCase.verifyEqual(numel(comp.AIC), 3);
        end

        %% Works with censored data
        function testWithCensoring(testCase)
            rng(209);
            trueTimes = wblrnd(1000, 2, 100, 1);
            censorTime = 800;
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            comp = reliability.lifedist.compareDistributions(times, censored);

            testCase.verifyTrue(~isempty(comp.bestByAIC));
            testCase.verifyTrue(all(isfinite(comp.AIC)));
        end

        %% Subset of distributions
        function testSubsetDistributions(testCase)
            rng(210);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);

            comp = reliability.lifedist.compareDistributions(times, censored, ...
                'Distributions', {'Weibull', 'Lognormal'});

            testCase.verifyEqual(numel(comp.fits), 2);
            testCase.verifyTrue(ismember(comp.bestByAIC, {'Weibull', 'Lognormal'}));
        end

        %% ReliabilityData input
        function testReliabilityDataInput(testCase)
            rng(211);
            times = wblrnd(1000, 2, 50, 1);
            data = reliability.utils.ReliabilityData(times, false(50,1));

            comp = reliability.lifedist.compareDistributions(data);

            testCase.verifyTrue(~isempty(comp.bestByAIC));
        end
    end
end
