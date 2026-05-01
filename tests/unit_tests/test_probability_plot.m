classdef test_probability_plot < matlab.unittest.TestCase
    methods (Test)
        %% Weibull plot — output fields
        function testWeibullPlotFields(testCase)
            rng(300);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull');
            close(hFig);

            testCase.verifyTrue(isfield(pd, 'time'));
            testCase.verifyTrue(isfield(pd, 'plotX'));
            testCase.verifyTrue(isfield(pd, 'plotY'));
            testCase.verifyTrue(isfield(pd, 'failureIdx'));
            testCase.verifyTrue(isfield(pd, 'censoredIdx'));
            testCase.verifyTrue(isfield(pd, 'plottingF'));
            testCase.verifyTrue(isfield(pd, 'fitX'));
            testCase.verifyTrue(isfield(pd, 'fitY'));
        end

        %% Plotting positions in (0, 1)
        function testPlottingPositionsValid(testCase)
            rng(301);
            times = wblrnd(500, 2, 30, 1);
            censored = false(30, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull');
            close(hFig);

            failF = pd.plottingF(pd.failureIdx);
            testCase.verifyGreaterThan(failF, 0);
            testCase.verifyLessThan(failF, 1);
        end

        %% Plotting positions monotonically increasing for failures
        function testPlottingPositionsMonotone(testCase)
            rng(302);
            times = wblrnd(500, 2, 40, 1);
            censored = false(40, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull');
            close(hFig);

            failF = pd.plottingF(pd.failureIdx);
            testCase.verifyTrue(all(diff(failF) > 0));
        end

        %% Lognormal plot runs
        function testLognormalPlot(testCase)
            rng(303);
            times = lognrnd(7, 0.5, 50, 1);
            censored = false(50, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Lognormal');
            close(hFig);

            testCase.verifyTrue(~isempty(pd.fitX));
        end

        %% Exponential plot runs
        function testExponentialPlot(testCase)
            rng(304);
            times = exprnd(500, 50, 1);
            censored = false(50, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Exponential');
            close(hFig);

            testCase.verifyTrue(~isempty(pd.fitX));
        end

        %% Censored data — censored indices populated
        function testCensoredDataHandled(testCase)
            rng(305);
            trueTimes = wblrnd(500, 2, 50, 1);
            censorTime = 400;
            censored = trueTimes > censorTime;
            times = min(trueTimes, censorTime);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull');
            close(hFig);

            testCase.verifyTrue(~isempty(pd.censoredIdx));
            testCase.verifyTrue(~isempty(pd.failureIdx));
        end

        %% Confidence bounds present
        function testConfidenceBoundsPresent(testCase)
            rng(306);
            times = wblrnd(1000, 2, 50, 1);
            censored = false(50, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull', ...
                'ShowBounds', true);
            close(hFig);

            testCase.verifyTrue(isfield(pd, 'lowerY'));
            testCase.verifyTrue(isfield(pd, 'upperY'));
            testCase.verifyTrue(~isempty(pd.lowerY));
        end

        %% ShowFit=false — no fit data
        function testNoFitLine(testCase)
            rng(307);
            times = wblrnd(1000, 2, 30, 1);
            censored = false(30, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull', ...
                'ShowFit', false, 'ShowBounds', false);
            close(hFig);

            testCase.verifyTrue(~isfield(pd, 'fitX') || isempty(pd.fitX));
        end

        %% Weibull transform: X = ln(t)
        function testWeibullTransform(testCase)
            times = [100; 200; 300; 400; 500];
            censored = false(5, 1);

            [hFig, pd] = reliability.lifedist.probabilityPlot(times, censored, 'Weibull', ...
                'ShowFit', false, 'ShowBounds', false);
            close(hFig);

            expectedX = log(pd.time);
            testCase.verifyEqual(pd.plotX, expectedX, 'AbsTol', 1e-10);
        end

        %% ReliabilityData input
        function testReliabilityDataInput(testCase)
            rng(308);
            data = reliability.utils.ReliabilityData( ...
                wblrnd(1000, 2, 30, 1), false(30, 1));

            [hFig, pd] = reliability.lifedist.probabilityPlot(data, 'Weibull');
            close(hFig);

            testCase.verifyTrue(~isempty(pd.plotX));
        end
    end
end
