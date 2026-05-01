classdef test_zero_failure_test < matlab.unittest.TestCase
    methods (Test)
        %% Known values from published tables
        function testR90C90(testCase)
            result = reliability.stats.zeroFailureTest(0.90, 0.90);
            testCase.verifyEqual(result.n, 22);
        end

        function testR99C90(testCase)
            result = reliability.stats.zeroFailureTest(0.99, 0.90);
            testCase.verifyEqual(result.n, 230);
        end

        function testR99C95(testCase)
            result = reliability.stats.zeroFailureTest(0.99, 0.95);
            testCase.verifyEqual(result.n, 299);
        end

        function testR999C90(testCase)
            result = reliability.stats.zeroFailureTest(0.999, 0.90);
            testCase.verifyEqual(result.n, 2302);
        end

        %% Higher reliability requires more samples
        function testHigherReliabilityMoreSamples(testCase)
            r90 = reliability.stats.zeroFailureTest(0.90, 0.90);
            r99 = reliability.stats.zeroFailureTest(0.99, 0.90);

            testCase.verifyGreaterThan(r99.n, r90.n);
        end

        %% Higher confidence requires more samples
        function testHigherConfidenceMoreSamples(testCase)
            c90 = reliability.stats.zeroFailureTest(0.99, 0.90);
            c95 = reliability.stats.zeroFailureTest(0.99, 0.95);

            testCase.verifyGreaterThan(c95.n, c90.n);
        end

        %% Acceleration benefit is consistent with nBaseline / n
        function testAccelerationBenefitConsistency(testCase)
            baseline = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 1000, 'TestDuration', 1000, 'Shape', 2);
            extended = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 1000, 'TestDuration', 1500, 'Shape', 2);

            expectedBenefit = baseline.n / extended.n;
            testCase.verifyEqual(extended.accelerationBenefit, expectedBenefit, 'RelTol', 0.01);
        end

        %% No acceleration when test = design life
        function testNoAccelerationWhenEqual(testCase)
            result = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 1000, 'TestDuration', 1000);

            testCase.verifyEqual(result.accelerationBenefit, 1.0);
        end

        %% Shape parameter affects sample size
        function testShapeAffectsSampleSize(testCase)
            shape1 = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 1000, 'TestDuration', 1500, 'Shape', 1);
            shape3 = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 1000, 'TestDuration', 1500, 'Shape', 3);

            testCase.verifyTrue(shape1.n ~= shape3.n);
        end

        %% Total test time = n * testDuration
        function testTotalTestTime(testCase)
            result = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 1000, 'TestDuration', 1500);

            testCase.verifyEqual(result.totalTestTime, result.n * 1500);
        end

        %% Output fields complete
        function testOutputFields(testCase)
            result = reliability.stats.zeroFailureTest(0.95, 0.90);

            testCase.verifyTrue(isfield(result, 'n'));
            testCase.verifyTrue(isfield(result, 'testDuration'));
            testCase.verifyTrue(isfield(result, 'totalTestTime'));
            testCase.verifyTrue(isfield(result, 'reliability'));
            testCase.verifyTrue(isfield(result, 'confidence'));
            testCase.verifyTrue(isfield(result, 'designLife'));
            testCase.verifyTrue(isfield(result, 'shape'));
            testCase.verifyTrue(isfield(result, 'units'));
            testCase.verifyTrue(isfield(result, 'accelerationBenefit'));
        end

        %% Default testDuration equals designLife
        function testDefaultTestDuration(testCase)
            result = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'DesignLife', 500);

            testCase.verifyEqual(result.testDuration, 500);
        end

        %% Units preserved
        function testUnitsPreserved(testCase)
            result = reliability.stats.zeroFailureTest(0.99, 0.90, ...
                'Units', 'cycles');

            testCase.verifyEqual(result.units, 'cycles');
        end
    end
end
