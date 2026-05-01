classdef test_import_export < matlab.unittest.TestCase
    properties
        tempDir
    end

    methods (TestMethodSetup)
        function createTempDir(testCase)
            testCase.tempDir = tempname;
            mkdir(testCase.tempDir);
            testCase.addTeardown(@() rmdir(testCase.tempDir, 's'));
        end
    end

    methods (Test)
        %% importData — CSV
        function testImportCSV(testCase)
            fp = fullfile(testCase.tempDir, 'test.csv');
            tbl = table([100;200;300], [0;1;0], ...
                'VariableNames', {'Time','Censored'});
            writetable(tbl, fp);

            data = reliability.io.importData(fp);
            testCase.verifyEqual(numel(data.Time), 3);
            testCase.verifyEqual(data.Time, [100;200;300]);
            testCase.verifyEqual(data.Censored, logical([0;1;0]));
        end

        function testImportCSVCustomColumns(testCase)
            fp = fullfile(testCase.tempDir, 'custom.csv');
            tbl = table([50;60;70], [1;0;1], [85;85;105], ...
                'VariableNames', {'Hours','Status','Temp'});
            writetable(tbl, fp);

            data = reliability.io.importData(fp, ...
                'TimeColumn', 'Hours', ...
                'CensorColumn', 'Status', ...
                'StressColumn', 'Temp');
            testCase.verifyEqual(data.Time, [50;60;70]);
            testCase.verifyEqual(data.Censored, logical([1;0;1]));
            testCase.verifyEqual(data.StressLevel, [85;85;105]);
        end

        function testImportCSVCensorValueZero(testCase)
            fp = fullfile(testCase.tempDir, 'censor0.csv');
            tbl = table([100;200], [0;1], ...
                'VariableNames', {'Time','Censored'});
            writetable(tbl, fp);

            data = reliability.io.importData(fp, 'CensorValue', 0);
            testCase.verifyEqual(data.Censored, logical([1;0]));
        end

        %% importData — Excel
        function testImportExcel(testCase)
            fp = fullfile(testCase.tempDir, 'test.xlsx');
            tbl = table([100;200;300;400], [0;0;1;0], ...
                'VariableNames', {'Time','Censored'});
            writetable(tbl, fp);

            data = reliability.io.importData(fp);
            testCase.verifyEqual(numel(data.Time), 4);
            testCase.verifyEqual(sum(data.Censored), 1);
        end

        function testImportExcelWithSheet(testCase)
            fp = fullfile(testCase.tempDir, 'sheets.xlsx');
            tbl = table([10;20], [0;1], ...
                'VariableNames', {'Time','Censored'});
            writetable(tbl, fp, 'Sheet', 'MyData');

            data = reliability.io.importData(fp, 'Sheet', 'MyData');
            testCase.verifyEqual(numel(data.Time), 2);
        end

        %% importData — column by index
        function testImportByColumnIndex(testCase)
            fp = fullfile(testCase.tempDir, 'indexed.csv');
            tbl = table([100;200], [0;1], [85;105], ...
                'VariableNames', {'Col1','Col2','Col3'});
            writetable(tbl, fp);

            data = reliability.io.importData(fp, ...
                'TimeColumn', 1, 'CensorColumn', 2, 'StressColumn', 3);
            testCase.verifyEqual(data.Time, [100;200]);
        end

        %% importData — label defaults to filename
        function testImportLabelDefaultsToFilename(testCase)
            fp = fullfile(testCase.tempDir, 'bearing_data.csv');
            tbl = table([100], [0], 'VariableNames', {'Time','Censored'});
            writetable(tbl, fp);

            data = reliability.io.importData(fp);
            testCase.verifyEqual(data.Label, "bearing_data");
        end

        %% importData — error: file not found
        function testImportFileNotFound(testCase)
            testCase.verifyError( ...
                @() reliability.io.importData('nonexistent.csv'), ...
                'reliability:io:importData:FileNotFound');
        end

        %% importData — error: missing column
        function testImportMissingColumn(testCase)
            fp = fullfile(testCase.tempDir, 'missing.csv');
            tbl = table([100], [0], 'VariableNames', {'Hours','Status'});
            writetable(tbl, fp);

            testCase.verifyError( ...
                @() reliability.io.importData(fp), ...
                'reliability:io:importData:ColumnNotFound');
        end

        %% importData — error: unsupported format
        function testImportUnsupportedFormat(testCase)
            fp = fullfile(testCase.tempDir, 'test.txt');
            fid = fopen(fp, 'w'); fprintf(fid, 'data'); fclose(fid);

            testCase.verifyError( ...
                @() reliability.io.importData(fp), ...
                'reliability:io:importData:UnsupportedFormat');
        end

        %% exportData — CSV round-trip
        function testExportCSVRoundTrip(testCase)
            original = reliability.utils.ReliabilityData( ...
                [100;200;300], [false;true;false], 'Label', 'RoundTrip');

            fp = fullfile(testCase.tempDir, 'export.csv');
            reliability.io.exportData(original, fp);

            reimported = reliability.io.importData(fp, 'CensorValue', 1);
            testCase.verifyEqual(reimported.Time, original.Time, 'AbsTol', 1e-6);
            testCase.verifyEqual(reimported.Censored, original.Censored);
        end

        %% exportData — Excel round-trip
        function testExportExcelRoundTrip(testCase)
            original = reliability.utils.ReliabilityData( ...
                [500;1000;1500], [false;false;true], ...
                'StressLevel', [85;85;105]);

            fp = fullfile(testCase.tempDir, 'export.xlsx');
            reliability.io.exportData(original, fp);

            reimported = reliability.io.importData(fp, ...
                'StressColumn', 'StressLevel', 'CensorValue', 1);
            testCase.verifyEqual(reimported.Time, original.Time, 'AbsTol', 1e-6);
            testCase.verifyEqual(reimported.StressLevel, original.StressLevel);
        end

        %% createTemplate — basic
        function testCreateTemplateBasic(testCase)
            fp = fullfile(testCase.tempDir, 'template.xlsx');
            reliability.io.createTemplate(fp);

            tbl = readtable(fp, 'Sheet', 'Data');
            testCase.verifyTrue(ismember('Time', tbl.Properties.VariableNames));
            testCase.verifyTrue(ismember('Censored', tbl.Properties.VariableNames));
            testCase.verifyFalse(ismember('StressLevel', tbl.Properties.VariableNames));
        end

        %% createTemplate — with stress
        function testCreateTemplateWithStress(testCase)
            fp = fullfile(testCase.tempDir, 'template_stress.xlsx');
            reliability.io.createTemplate(fp, 'IncludeStress', true);

            tbl = readtable(fp, 'Sheet', 'Data');
            testCase.verifyTrue(ismember('StressLevel', tbl.Properties.VariableNames));
        end

        %% createTemplate — instructions sheet
        function testCreateTemplateInstructions(testCase)
            fp = fullfile(testCase.tempDir, 'template_instr.xlsx');
            reliability.io.createTemplate(fp);

            tbl = readtable(fp, 'Sheet', 'Instructions');
            testCase.verifyGreaterThan(height(tbl), 0);
        end

        %% createTemplate — rejects non-xlsx
        function testCreateTemplateRejectsNonXlsx(testCase)
            fp = fullfile(testCase.tempDir, 'bad.csv');
            testCase.verifyError( ...
                @() reliability.io.createTemplate(fp), ...
                'reliability:io:createTemplate:UnsupportedFormat');
        end

        %% Full workflow: template → fill → import → export → reimport
        function testFullRoundTrip(testCase)
            templatePath = fullfile(testCase.tempDir, 'workflow.xlsx');
            reliability.io.createTemplate(templatePath, 'IncludeStress', true);

            filledPath = fullfile(testCase.tempDir, 'filled.xlsx');
            tbl = table([100;200;300;400;500], [0;0;1;0;1], [85;85;85;105;105], ...
                'VariableNames', {'Time','Censored','StressLevel'});
            writetable(tbl, filledPath, 'Sheet', 'Data');

            data = reliability.io.importData(filledPath, ...
                'StressColumn', 'StressLevel');
            testCase.verifyEqual(numel(data.Time), 5);

            exportPath = fullfile(testCase.tempDir, 'reexport.csv');
            reliability.io.exportData(data, exportPath);

            data2 = reliability.io.importData(exportPath, ...
                'StressColumn', 'StressLevel', 'CensorValue', 1);
            testCase.verifyEqual(data2.Time, data.Time, 'AbsTol', 1e-6);
            testCase.verifyEqual(data2.Censored, data.Censored);
        end
    end
end
