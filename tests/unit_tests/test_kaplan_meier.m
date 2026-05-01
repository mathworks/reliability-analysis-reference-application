classdef test_kaplan_meier < matlab.unittest.TestCase
    methods (Test)
        %% Textbook example — known survival probabilities
        function testTextbookExample(testCase)
            % Classic KM example: 7 subjects, 2 censored
            % Times: 1, 2, 3+, 4, 5+, 6, 7
            % Events at: 1, 2, 4, 6, 7
            % Censored at: 3, 5
            times    = [1; 2; 3; 4; 5; 6; 7];
            censored = [false; false; true; false; true; false; false];

            km = reliability.lifedist.kaplanMeier(times, censored);

            % At t=1: S = (7-1)/7 = 6/7
            testCase.verifyEqual(km.survival(1), 6/7, 'AbsTol', 1e-10);
            % At t=2: S = 6/7 * (6-1)/6 = 6/7 * 5/6 = 5/7
            testCase.verifyEqual(km.survival(2), 5/7, 'AbsTol', 1e-10);
            % At t=4: n_at_risk=4 (7-1(t=1)-1(t=2)-1(t=3+)), S = 5/7 * 3/4
            testCase.verifyEqual(km.survival(3), 5/7 * 3/4, 'AbsTol', 1e-10);
        end

        %% Survival starts at 1 and is monotonically decreasing
        function testSurvivalMonotone(testCase)
            rng(100);
            times = wblrnd(1000, 2, 50, 1);
            censored = rand(50,1) > 0.7;

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyLessThanOrEqual(km.survival(1), 1.0);
            testCase.verifyTrue(all(diff(km.survival) <= 0));
        end

        %% Bounds bracket survival
        function testBoundsBracketSurvival(testCase)
            rng(101);
            times = wblrnd(500, 1.5, 100, 1);
            censored = false(100, 1);

            km = reliability.lifedist.kaplanMeier(times, censored, 'Confidence', 0.95);

            testCase.verifyTrue(all(km.lower <= km.survival + 1e-10));
            testCase.verifyTrue(all(km.upper >= km.survival - 1e-10));
        end

        %% Bounds within [0, 1]
        function testBoundsInUnitInterval(testCase)
            rng(102);
            times = exprnd(500, 30, 1);
            censored = false(30, 1);

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyGreaterThanOrEqual(km.lower, 0);
            testCase.verifyLessThanOrEqual(km.upper, 1);
        end

        %% No failures — survival stays at 1
        function testNoFailures(testCase)
            times = [100; 200; 300; 400];
            censored = true(4, 1);

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyEqual(km.survival, 1);
            testCase.verifyEqual(km.events, 0);
        end

        %% All failures — survival reaches 0
        function testAllFailures(testCase)
            times = [1; 2; 3; 4; 5];
            censored = false(5, 1);

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyEqual(km.survival(end), 0);
        end

        %% Median survival
        function testMedianSurvival(testCase)
            rng(103);
            eta = 1000;
            times = wblrnd(eta, 2, 200, 1);
            censored = false(200, 1);

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyTrue(~isnan(km.medianSurvival));
            testCase.verifyGreaterThan(km.medianSurvival, 0);
        end

        %% Median NaN when survival never crosses 0.5
        function testMedianNaNHighCensoring(testCase)
            times = [100; 200; 300; 400; 500];
            censored = [false; true; true; true; true];

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyTrue(isnan(km.medianSurvival));
        end

        %% Output fields complete
        function testOutputFields(testCase)
            times = [100; 200; 300];
            censored = [false; false; false];

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyTrue(isfield(km, 'time'));
            testCase.verifyTrue(isfield(km, 'survival'));
            testCase.verifyTrue(isfield(km, 'lower'));
            testCase.verifyTrue(isfield(km, 'upper'));
            testCase.verifyTrue(isfield(km, 'atRisk'));
            testCase.verifyTrue(isfield(km, 'events'));
            testCase.verifyTrue(isfield(km, 'censored'));
            testCase.verifyTrue(isfield(km, 'medianSurvival'));
            testCase.verifyTrue(isfield(km, 'confidence'));
        end

        %% At-risk count decreases
        function testAtRiskDecreasing(testCase)
            times = [10; 20; 30; 40; 50];
            censored = false(5, 1);

            km = reliability.lifedist.kaplanMeier(times, censored);

            testCase.verifyTrue(all(diff(km.atRisk) <= 0));
        end

        %% ReliabilityData input
        function testReliabilityDataInput(testCase)
            data = reliability.utils.ReliabilityData( ...
                [100;200;300], [false;true;false]);

            km = reliability.lifedist.kaplanMeier(data);

            testCase.verifyEqual(numel(km.time), 2);
        end

        %% Wider confidence produces wider bounds
        function testWiderConfidenceWiderBounds(testCase)
            rng(104);
            times = wblrnd(500, 2, 50, 1);
            censored = false(50, 1);

            km90 = reliability.lifedist.kaplanMeier(times, censored, 'Confidence', 0.90);
            km99 = reliability.lifedist.kaplanMeier(times, censored, 'Confidence', 0.99);

            width90 = mean(km90.upper - km90.lower);
            width99 = mean(km99.upper - km99.lower);
            testCase.verifyGreaterThan(width99, width90);
        end
    end
end
