classdef test_common_shape_test < matlab.unittest.TestCase
    methods (Test)
        function testCommonShapeSameDistribution(testCase)
            % Generate data with same shape at different stress levels
            rng(200);
            beta = 2.0;
            allTimes = []; allCensored = []; allStress = [];
            etas = [1000, 500, 250];
            temps = [85, 105, 125];
            for i = 1:3
                t = wblrnd(etas(i), beta, 30, 1);
                allTimes = [allTimes; t]; allCensored = [allCensored; false(30,1)];
                allStress = [allStress; repmat(temps(i),30,1)];
            end
            data = reliability.utils.ReliabilityData(allTimes, allCensored, 'StressLevel', allStress);
            result = reliability.acceleration.commonShapeTest(data);
            
            % Should NOT reject (common shape is true)
            testCase.verifyFalse(result.reject);
            testCase.verifyGreaterThan(result.pValue, 0.05);
        end
        function testDifferentShapes(testCase)
            % Generate data with different shapes
            rng(201);
            allTimes = []; allCensored = []; allStress = [];
            betas = [1.0, 3.0, 5.0]; % Very different shapes
            temps = [85, 105, 125];
            for i = 1:3
                t = wblrnd(500, betas(i), 50, 1);
                allTimes = [allTimes; t]; allCensored = [allCensored; false(50,1)];
                allStress = [allStress; repmat(temps(i),50,1)];
            end
            data = reliability.utils.ReliabilityData(allTimes, allCensored, 'StressLevel', allStress);
            result = reliability.acceleration.commonShapeTest(data);
            
            % Should reject (shapes are different)
            testCase.verifyTrue(result.reject);
            testCase.verifyLessThan(result.pValue, 0.05);
        end
        function testOutputFields(testCase)
            rng(202);
            allTimes = []; allCensored = []; allStress = [];
            for i = 1:2
                t = wblrnd(500, 2, 20, 1);
                allTimes = [allTimes; t]; allCensored = [allCensored; false(20,1)];
                allStress = [allStress; repmat(i*50,20,1)];
            end
            data = reliability.utils.ReliabilityData(allTimes, allCensored, 'StressLevel', allStress);
            result = reliability.acceleration.commonShapeTest(data);
            
            testCase.verifyTrue(isfield(result, 'testStatistic'));
            testCase.verifyTrue(isfield(result, 'pValue'));
            testCase.verifyTrue(isfield(result, 'commonShape'));
            testCase.verifyTrue(isfield(result, 'individualShapes'));
        end
    end
end
