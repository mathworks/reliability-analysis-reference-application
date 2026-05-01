classdef test_ReliabilityData < matlab.unittest.TestCase
    methods (Test)
        function testConstruction(testCase)
            times = [100; 200; 300; 400; 500];
            cens = [false; false; true; false; true];
            data = reliability.utils.ReliabilityData(times, cens);
            testCase.verifyEqual(data.sampleSize(), 5);
            testCase.verifyEqual(data.numFailures(), 3);
            testCase.verifyEqual(data.numCensored(), 2);
        end
        function testFailureTimes(testCase)
            times = [100; 200; 300; 400; 500];
            cens = [false; false; true; false; true];
            data = reliability.utils.ReliabilityData(times, cens);
            ft = data.failureTimes();
            testCase.verifyEqual(numel(ft), 3);
            testCase.verifyEqual(ft, [100; 200; 400]);
        end
        function testCensorTimes(testCase)
            times = [100; 200; 300; 400; 500];
            cens = [false; false; true; false; true];
            data = reliability.utils.ReliabilityData(times, cens);
            ct = data.censorTimes();
            testCase.verifyEqual(numel(ct), 2);
            testCase.verifyEqual(ct, [300; 500]);
        end
        function testFilterByStress(testCase)
            times = [100; 200; 300; 400];
            cens = [false; false; true; false];
            stress = [85; 85; 125; 125];
            data = reliability.utils.ReliabilityData(times, cens, 'StressLevel', stress);
            sub = data.filterByStress(85);
            testCase.verifyEqual(sub.sampleSize(), 2);
            testCase.verifyEqual(sub.Time, [100; 200]);
        end
        function testUniqueStressLevels(testCase)
            times = [100; 200; 300; 400; 500; 600];
            cens = false(6,1);
            stress = [85; 85; 105; 105; 125; 125];
            data = reliability.utils.ReliabilityData(times, cens, 'StressLevel', stress);
            levels = data.uniqueStressLevels();
            testCase.verifyEqual(levels, [85; 105; 125]);
        end
        function testToTable(testCase)
            times = [100; 200; 300];
            cens = [false; true; false];
            data = reliability.utils.ReliabilityData(times, cens, 'Label', 'Test');
            tbl = data.toTable();
            testCase.verifyTrue(istable(tbl));
            testCase.verifyEqual(height(tbl), 3);
            testCase.verifyTrue(ismember('Time', tbl.Properties.VariableNames));
        end
        function testFromTable(testCase)
            tbl = table([100;200;300], [false;true;false], 'VariableNames', {'Time','Censored'});
            data = reliability.utils.ReliabilityData.fromTable(tbl);
            testCase.verifyEqual(data.sampleSize(), 3);
            testCase.verifyEqual(data.numFailures(), 2);
        end
        function testNameValuePairs(testCase)
            times = [100; 200];
            cens = [false; false];
            data = reliability.utils.ReliabilityData(times, cens, ...
                'Label', 'Engine', 'Units', 'cycles', 'StressType', 'Temperature_C');
            testCase.verifyEqual(data.Label, "Engine");
            testCase.verifyEqual(data.Units, "cycles");
            testCase.verifyEqual(data.StressType, "Temperature_C");
        end
        function testValidation(testCase)
            % Negative times should error
            testCase.verifyError(@() reliability.utils.ReliabilityData([-1;2], [false;false]), ...
                'reliability:utils:ReliabilityData:NonPositiveTime');
        end
    end
end
