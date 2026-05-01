classdef test_sensitivity_analysis < matlab.unittest.TestCase
% test_sensitivity_analysis Tests sensitivity_analysis shim with the
% 5-argument calling convention used by the Field Risk app.

    methods (Test)

        % =================================================================
        % Basic functionality
        % =================================================================

        function testBasicSensitivityRuns(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));

            testCase.verifyTrue(isfield(result, 'sensitivity_table'));
            testCase.verifyTrue(isfield(result, 'most_sensitive_parameter'));
            testCase.verifyTrue(isfield(result, 'ranking'));
            testCase.verifyTrue(isfield(result, 'baseline_cdf'));
            testCase.verifyTrue(isfield(result, 'eval_time'));
            testCase.verifyTrue(isfield(result, 'variation_pct'));
        end

        function testBaselineCDFPositive(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            testCase.verifyGreaterThan(result.baseline_cdf, 0);
            testCase.verifyLessThan(result.baseline_cdf, 1);
        end

        function testEvalTimePreserved(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 87600);
            testCase.verifyEqual(result.eval_time, 87600);
        end

        % =================================================================
        % Sensitivity table structure
        % =================================================================

        function testSensitivityTableIsTable(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            testCase.verifyClass(result.sensitivity_table, 'table');
        end

        function testSensitivityTableHasExpectedColumns(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            names = result.sensitivity_table.Properties.VariableNames;
            testCase.verifyTrue(ismember('Parameter', names));
            testCase.verifyTrue(ismember('Impact', names));
            testCase.verifyTrue(ismember('CDF_Low', names));
            testCase.verifyTrue(ismember('CDF_High', names));
        end

        function testAllFourParamsVaried(testCase)
            % With Normal stress dist and Ea > 0.01, all 4 params should be varied
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            testCase.verifyEqual(height(result.sensitivity_table), 4);
            testCase.verifyEqual(numel(result.ranking), 4);
        end

        % =================================================================
        % Ranking and ordering
        % =================================================================

        function testRankingIsCellArray(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            testCase.verifyTrue(iscell(result.ranking));
        end

        function testRankingSortedByDescendingImpact(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            impacts = result.sensitivity_table.Impact;
            testCase.verifyTrue(all(diff(impacts) <= 1e-12));  % descending
        end

        function testMostSensitiveIsFirst(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            testCase.verifyEqual(result.most_sensitive_parameter, result.ranking{1});
        end

        % =================================================================
        % Impact values make physical sense
        % =================================================================

        function testImpactsNonNegative(testCase)
            [bp, ap, sd] = buildParams();
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 20));
            testCase.verifyTrue(all(result.sensitivity_table.Impact >= 0));
        end

        function testLargerVariationLargerImpact(testCase)
            % ±50% variation should produce >= impact than ±10%
            [bp, ap, sd] = buildParams();
            r10 = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 10));
            r50 = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap, sd, 43800, struct('variation_pct', 50));
            testCase.verifyGreaterThanOrEqual(max(r50.sensitivity_table.Impact), ...
                max(r10.sensitivity_table.Impact) - 1e-12);
        end

        % =================================================================
        % Edge cases
        % =================================================================

        function testNoAccelModelSkipsEa(testCase)
            % When Ea < 0.01, Ea should not be varied
            [bp, ~, sd] = buildParams();
            ap_none = struct('Ea', 0.001, 'use_temperature', 298);
            result = reliability.fieldrisk.sensitivity_analysis(...
                bp, ap_none, sd, 43800, struct('variation_pct', 20));
            params = result.sensitivity_table.Parameter;
            testCase.verifyFalse(any(strcmp(params, 'Ea')));
        end
    end
end

function [bp, ap, sd] = buildParams()
    bp = struct('shape', 2.5, 'scale', 250000);
    ap = struct('Ea', 0.5, 'use_temperature', 358);
    sd = struct('type', 'normal', 'mean', 358, 'std', 10);
end
