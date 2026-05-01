classdef test_field_risk_shim_fields < matlab.unittest.TestCase
% test_field_risk_shim_fields Tests that field_failure_probability shim
% produces all fields the compiled Field Risk Assessment app expects.

    methods (Test)

        % =================================================================
        % Core time-series fields
        % =================================================================

        function testTimeSeriesFieldsExist(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = linspace(0, 50000, 20)';
            opts = struct('method', 'integration', 'alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);

            testCase.verifyTrue(isfield(r, 'field_cdf'));
            testCase.verifyTrue(isfield(r, 'field_reliability'));
            testCase.verifyTrue(isfield(r, 'field_hazard_rate'));
            testCase.verifyTrue(isfield(r, 'field_cdf_ci'));
            testCase.verifyTrue(isfield(r, 'time_points'));
        end

        function testMetadataFieldsExist(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = linspace(0, 50000, 10)';
            opts = struct('method', 'integration', 'alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);

            testCase.verifyTrue(isfield(r, 'field_stress_distribution'));
            testCase.verifyTrue(isfield(r, 'baseline_shape'));
            testCase.verifyTrue(isfield(r, 'baseline_scale'));
            testCase.verifyTrue(isfield(r, 'acceleration_model'));
            testCase.verifyTrue(isfield(r, 'activation_energy'));
            testCase.verifyTrue(isfield(r, 'use_temperature'));
            testCase.verifyTrue(isfield(r, 'method'));
            testCase.verifyTrue(isfield(r, 'confidence_level'));
            testCase.verifyTrue(isfield(r, 'computation_time'));
        end

        function testTimeSeriesArrayLengths(testCase)
            [alt, sd] = buildMockInputs();
            nPts = 25;
            timePoints = linspace(0, 50000, nPts)';
            opts = struct('alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);

            testCase.verifyEqual(numel(r.field_cdf), nPts);
            testCase.verifyEqual(numel(r.field_reliability), nPts);
            testCase.verifyEqual(numel(r.field_hazard_rate), nPts);
            testCase.verifyEqual(numel(r.time_points), nPts);
        end

        % =================================================================
        % CDF / Reliability properties
        % =================================================================

        function testCDFMonotonicallyIncreasing(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = linspace(0, 50000, 30)';
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints);
            testCase.verifyTrue(all(diff(r.field_cdf) >= -1e-12));
        end

        function testReliabilityEqualsOneMinusCDF(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = linspace(0, 50000, 20)';
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints);
            testCase.verifyEqual(r.field_reliability, 1 - r.field_cdf, 'AbsTol', 1e-12);
        end

        function testCDFBoundsZeroToOne(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = linspace(0, 50000, 20)';
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints);
            testCase.verifyTrue(all(r.field_cdf >= 0));
            testCase.verifyTrue(all(r.field_cdf <= 1));
        end

        function testHazardRateNonNegative(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = linspace(0, 50000, 20)';
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints);
            testCase.verifyTrue(all(r.field_hazard_rate >= 0));
        end

        % =================================================================
        % CI behavior: Integration vs Monte Carlo
        % =================================================================

        function testIntegrationNoCIs(testCase)
            % Integration is deterministic — no sampling noise, no CIs
            [alt, sd] = buildMockInputs();
            timePoints = [1000; 5000; 10000];
            opts = struct('method', 'integration', 'alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);
            testCase.verifyTrue(isempty(r.field_cdf_ci));
        end

        function testMonteCarloHasCIs(testCase)
            % Monte Carlo has sampling variability — CIs are valid
            [alt, sd] = buildMockInputs();
            timePoints = [1000; 5000; 10000];
            opts = struct('method', 'montecarlo', 'alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);
            testCase.verifyFalse(isempty(r.field_cdf_ci));
            testCase.verifyEqual(size(r.field_cdf_ci), [3, 2]);
        end

        function testMonteCarloCIBracketsCDF(testCase)
            % MC CI lower <= CDF <= CI upper
            [alt, sd] = buildMockInputs();
            timePoints = [5000; 20000; 50000];
            opts = struct('method', 'montecarlo', 'alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);
            testCase.verifyTrue(all(r.field_cdf_ci(:,1) <= r.field_cdf + 1e-12));
            testCase.verifyTrue(all(r.field_cdf_ci(:,2) >= r.field_cdf - 1e-12));
        end

        function testMonteCarloCIBoundsValid(testCase)
            % CIs should be in [0, 1]
            [alt, sd] = buildMockInputs();
            timePoints = [5000; 20000; 50000];
            opts = struct('method', 'montecarlo', 'alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);
            testCase.verifyTrue(all(r.field_cdf_ci(:) >= 0));
            testCase.verifyTrue(all(r.field_cdf_ci(:) <= 1));
        end

        % =================================================================
        % App-style params (no .model field)
        % =================================================================

        function testAppStyleParamsNoModel(testCase)
            % Field Risk app builds alt_results without .model
            alt = struct('use_shape', 2.5, 'use_scale', 250000, ...
                'activation_energy', 0.5, 'use_temperature', 358);
            sd = struct('type', 'normal', 'mean', 358, 'std', 10);
            timePoints = [8760; 43800; 87600];
            opts = struct('method', 'integration', 'alpha', 0.1);

            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);

            testCase.verifyTrue(isfield(r, 'field_cdf'));
            testCase.verifyEqual(numel(r.field_cdf), 3);
            testCase.verifyTrue(all(r.field_cdf >= 0));
            testCase.verifyTrue(all(r.field_cdf <= 1));
        end

        function testAppStyleParamsShapeUsed(testCase)
            % Verify use_shape is forwarded (not defaulting to 1)
            alt = struct('use_shape', 2.5, 'use_scale', 250000, ...
                'activation_energy', 0.5, 'use_temperature', 358);
            sd = struct('type', 'normal', 'mean', 358, 'std', 10);
            opts = struct('method', 'integration', 'alpha', 0.1);

            r = reliability.fieldrisk.field_failure_probability(alt, sd, [43800], opts);

            testCase.verifyEqual(r.baseline_shape, 2.5);
        end

        function testAppStyleParamsModelConstructed(testCase)
            % Verify the shim creates .model — AF should be reasonable
            alt = struct('use_shape', 2.5, 'use_scale', 250000, ...
                'activation_energy', 0.5, 'use_temperature', 358);
            sd = struct('type', 'normal', 'mean', 358, 'std', 10);
            opts = struct('method', 'integration', 'alpha', 0.1);

            r = reliability.fieldrisk.field_failure_probability(alt, sd, [43800], opts);

            % CDF should be small but positive (device works for 5 years)
            testCase.verifyGreaterThan(r.field_cdf, 0);
            testCase.verifyLessThan(r.field_cdf, 1);
        end

        % =================================================================
        % Other
        % =================================================================

        function testConfidenceLevel(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = [1000; 5000; 10000];
            opts = struct('alpha', 0.1);
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints, opts);
            testCase.verifyEqual(r.confidence_level, 0.90, 'AbsTol', 1e-12);
        end

        function testComputationTimePositive(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = [1000; 5000];
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints);
            testCase.verifyGreaterThan(r.computation_time, 0);
        end

        function testStressDistributionPreserved(testCase)
            [alt, sd] = buildMockInputs();
            timePoints = [1000; 5000];
            r = reliability.fieldrisk.field_failure_probability(alt, sd, timePoints);
            testCase.verifyEqual(r.field_stress_distribution.type, sd.type);
        end
    end
end

function [alt, sd] = buildMockInputs()
    % Provide ALL fields so both local shim and MATLAB Drive versions work.
    kB = 8.617e-5; Ea = 0.7; A = 1e-8;
    alt = struct();
    % Fields for local shim (core fieldFailureProbability)
    alt.activationEnergy = Ea;
    alt.activation_energy = Ea;
    alt.eaBounds = [0.6, 0.8];
    alt.preExponential = A;
    alt.model = @(T) A * exp(Ea / (kB * (T + 273.15)));
    alt.fitsAtEachTemp = {struct('shape', 2.0, 'shapeBounds', [1.5, 2.5])};
    % Fields for MATLAB Drive version (expects app-style params)
    alt.use_shape = 2.0;
    alt.shape = 2.0;
    alt.use_scale = A * exp(Ea / (kB * (25 + 273.15)));
    alt.scale = alt.use_scale;
    alt.use_temperature = 25 + 273.15;

    sd = struct('type', 'normal', 'mean', 34, 'std', 10);
end
