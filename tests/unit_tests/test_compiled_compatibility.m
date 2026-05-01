classdef test_compiled_compatibility < matlab.unittest.TestCase
% test_compiled_compatibility Tests that functions accept non-standard types
% (categorical, numeric, cell) for string parameters, matching the behavior
% seen in MATLAB Runtime / compiled .exe where UI components may pass
% unexpected types.

    methods (Test)

        % --- ReliabilityData: Label, Units, StressType, Source ---

        function testReliabilityDataCategoricalLabel(testCase)
            t = [100; 200; 300];
            c = [false; false; true];
            label = categorical({'MyLabel'});
            data = reliability.utils.ReliabilityData(t, c, 'Label', label);
            testCase.verifyEqual(data.Label, string(label));
        end

        function testReliabilityDataCategoricalUnits(testCase)
            t = [100; 200; 300];
            c = [false; false; true];
            units = categorical({'cycles'});
            data = reliability.utils.ReliabilityData(t, c, 'Units', units);
            testCase.verifyEqual(data.Units, string(units));
        end

        function testReliabilityDataNumericLabel(testCase)
            % Numeric values should be coerced to string without error
            t = [100; 200; 300];
            c = [false; false; true];
            data = reliability.utils.ReliabilityData(t, c, 'Label', 42);
            testCase.verifyClass(data.Label, 'string');
        end

        function testReliabilityDataCellstrLabel(testCase)
            t = [100; 200; 300];
            c = [false; false; true];
            data = reliability.utils.ReliabilityData(t, c, 'Label', {'CellStr'});
            testCase.verifyClass(data.Label, 'string');
        end

        function testReliabilityDataAllStringParams(testCase)
            % All four string parameters accept categorical
            t = [100; 200; 300; 400];
            c = [false; false; true; true];
            data = reliability.utils.ReliabilityData(t, c, ...
                'Label', categorical({'Test'}), ...
                'Units', categorical({'hours'}), ...
                'StressType', categorical({'Temp'}), ...
                'Source', categorical({'Lab'}));
            testCase.verifyEqual(data.Label, "Test");
            testCase.verifyEqual(data.Units, "hours");
            testCase.verifyEqual(data.StressType, "Temp");
            testCase.verifyEqual(data.Source, "Lab");
        end

        % --- exportData: filepath, Sheet ---

        function testExportDataCategoricalFilepath(testCase)
            % Verify exportData does not throw on categorical filepath
            % (will fail on actual write, but should not fail on validation)
            rng(300);
            t = [100; 200; 300];
            c = [false; false; true];
            data = reliability.utils.ReliabilityData(t, c);

            tmpFile = string(tempname) + ".csv";
            catPath = categorical({char(tmpFile)});

            % Should not throw inputParser validation error
            reliability.io.exportData(data, catPath);

            % Clean up
            if isfile(tmpFile)
                delete(tmpFile);
            end
        end

        function testExportDataCategoricalSheet(testCase)
            rng(301);
            t = [100; 200; 300];
            c = [false; false; true];
            data = reliability.utils.ReliabilityData(t, c);

            tmpFile = string(tempname) + ".xlsx";
            catSheet = categorical({'MySheet'});

            reliability.io.exportData(data, tmpFile, 'Sheet', catSheet);

            if isfile(tmpFile)
                delete(tmpFile);
            end
        end

        % --- createTemplate: filepath ---

        function testCreateTemplateCategoricalFilepath(testCase)
            tmpFile = string(tempname) + ".xlsx";
            catPath = categorical({char(tmpFile)});

            reliability.io.createTemplate(catPath);

            testCase.verifyTrue(isfile(tmpFile));

            if isfile(tmpFile)
                delete(tmpFile);
            end
        end

        % --- probabilityPlot: Title ---

        function testProbabilityPlotCategoricalTitle(testCase)
            rng(302);
            t = wblrnd(1000, 2, [50, 1]);
            c = false(50, 1);
            fitResult = reliability.lifedist.fitWeibull(t, c);
            catTitle = categorical({'My Plot'});

            fig = figure('Visible', 'off');
            ax = axes(fig);
            try
                reliability.lifedist.probabilityPlot(fitResult, t, c, ...
                    'Title', catTitle, 'Axes', ax);
            catch ME
                % Should not throw validation error
                testCase.verifyFalse(contains(ME.message, 'ischar'), ...
                    'Should not fail on string type validation');
            end
            close(fig);
        end

        % --- create_distribution ---

        function testCreateDistributionWeibull(testCase)
            r.distribution = 'Weibull';
            r.shape = 2;
            r.scale = 1000;
            pd = reliability.utils.create_distribution(r);
            testCase.verifyClass(pd, 'prob.WeibullDistribution');
            testCase.verifyEqual(pd.A, 1000);  % scale
            testCase.verifyEqual(pd.B, 2);     % shape
        end

        function testCreateDistributionLognormal(testCase)
            r.distribution = 'Lognormal';
            r.mu = 7;
            r.sigma = 1;
            pd = reliability.utils.create_distribution(r);
            testCase.verifyClass(pd, 'prob.LognormalDistribution');
            testCase.verifyEqual(pd.mu, 7);
            testCase.verifyEqual(pd.sigma, 1);
        end

        function testCreateDistributionExponential(testCase)
            r.distribution = 'Exponential';
            r.rate = 0.001;
            r.meanLife = 1000;
            pd = reliability.utils.create_distribution(r);
            testCase.verifyClass(pd, 'prob.ExponentialDistribution');
            testCase.verifyEqual(pd.mu, 1000);
        end
    end
end
