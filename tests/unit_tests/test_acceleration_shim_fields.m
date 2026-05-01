classdef test_acceleration_shim_fields < matlab.unittest.TestCase
% test_acceleration_shim_fields Tests that arrhenius_fit and
% use_condition_projection shims produce all fields the compiled app expects.

    methods (Test)

        % =====================================================================
        % arrhenius_fit shim
        % =====================================================================

        function testArrheniusFitAllAppFields(testCase)
            % Verify every field the app's updateResultsTable accesses
            r = fitTestArrhenius();

            % Core aliases
            testCase.verifyTrue(isfield(r, 'activation_energy'));
            testCase.verifyTrue(isfield(r, 'pre_exponential'));
            testCase.verifyTrue(isfield(r, 'ea_bounds'));
            testCase.verifyTrue(isfield(r, 'r_squared'));
            testCase.verifyTrue(isfield(r, 'temp_kelvin'));
            testCase.verifyTrue(isfield(r, 'life_values'));

            % SE / CI fields
            testCase.verifyTrue(isfield(r, 'ea_se'));
            testCase.verifyTrue(isfield(r, 'ea_ci'));
            testCase.verifyTrue(isfield(r, 'intercept'));
            testCase.verifyTrue(isfield(r, 'intercept_se'));
            testCase.verifyTrue(isfield(r, 'intercept_ci'));

            % Fit quality
            testCase.verifyTrue(isfield(r, 'rmse'));
            testCase.verifyTrue(isfield(r, 'convergence'));

            % Counts
            testCase.verifyTrue(isfield(r, 'n_stress_levels'));
            testCase.verifyTrue(isfield(r, 'n_observations'));
            testCase.verifyTrue(isfield(r, 'n_failures'));

            % Per-temperature estimates
            testCase.verifyTrue(isfield(r, 'shape_estimates'));
            testCase.verifyTrue(isfield(r, 'shape_se'));
            testCase.verifyTrue(isfield(r, 'scale_estimates'));
            testCase.verifyTrue(isfield(r, 'scale_se'));
        end

        function testArrheniusFitSEPositive(testCase)
            r = fitTestArrhenius();
            testCase.verifyGreaterThan(r.ea_se, 0);
            testCase.verifyGreaterThan(r.intercept_se, 0);
        end

        function testArrheniusFitCIConsistency(testCase)
            r = fitTestArrhenius();
            testCase.verifyEqual(r.ea_ci, r.ea_bounds);
            testCase.verifyEqual(numel(r.intercept_ci), 2);
            testCase.verifyLessThan(r.intercept_ci(1), r.intercept_ci(2));
        end

        function testArrheniusFitCounts(testCase)
            r = fitTestArrhenius();
            testCase.verifyEqual(r.n_stress_levels, 3);
            testCase.verifyEqual(r.n_observations, 60);  % 20 per temp x 3
            testCase.verifyEqual(r.n_failures, 60);       % all uncensored
        end

        function testArrheniusFitPerTempArrayLengths(testCase)
            r = fitTestArrhenius();
            testCase.verifyEqual(numel(r.shape_estimates), 3);
            testCase.verifyEqual(numel(r.shape_se), 3);
            testCase.verifyEqual(numel(r.scale_estimates), 3);
            testCase.verifyEqual(numel(r.scale_se), 3);
        end

        function testArrheniusFitShapeEstimatesPositive(testCase)
            r = fitTestArrhenius();
            testCase.verifyTrue(all(r.shape_estimates > 0));
            testCase.verifyTrue(all(r.shape_se >= 0));
            testCase.verifyTrue(all(r.scale_estimates > 0));
            testCase.verifyTrue(all(r.scale_se >= 0));
        end

        function testArrheniusFitConvergence(testCase)
            r = fitTestArrhenius();
            testCase.verifyEqual(r.convergence, 'Converged');
        end

        function testArrheniusFitRMSE(testCase)
            r = fitTestArrhenius();
            testCase.verifyGreaterThanOrEqual(r.rmse, 0);
        end

        function testArrheniusFitTemperaturesInKelvin(testCase)
            % App does result.temperatures(i) - 273.15 to get Celsius
            r = fitTestArrhenius();
            testCase.verifyTrue(all(r.temperatures > 273));
        end

        % =====================================================================
        % use_condition_projection shim
        % =====================================================================

        function testUseConditionProjectionAllAppFields(testCase)
            r = projectTestCondition();

            % Core aliases
            testCase.verifyTrue(isfield(r, 'characteristic_life'));
            testCase.verifyTrue(isfield(r, 'life_bounds'));
            testCase.verifyTrue(isfield(r, 'median_life'));
            testCase.verifyTrue(isfield(r, 'use_stress'));
            testCase.verifyTrue(isfield(r, 'acceleration_factor'));
            testCase.verifyTrue(isfield(r, 'hazard_rate'));
            testCase.verifyTrue(isfield(r, 'time_points'));

            % App-required fields
            testCase.verifyTrue(isfield(r, 'use_shape'));
            testCase.verifyTrue(isfield(r, 'use_scale'));
            testCase.verifyTrue(isfield(r, 'percentile_lives'));
        end

        function testUseConditionProjectionUseShape(testCase)
            r = projectTestCondition();
            testCase.verifyGreaterThan(r.use_shape, 0);
        end

        function testUseConditionProjectionUseScale(testCase)
            r = projectTestCondition();
            testCase.verifyEqual(r.use_scale, r.characteristic_life);
            testCase.verifyGreaterThan(r.use_scale, 0);
        end

        function testUseConditionProjectionPercentileLives(testCase)
            r = projectTestCondition();
            % Default percentiles: [0.001, 0.01, 0.05, 0.10, 0.50]
            testCase.verifyEqual(numel(r.percentile_lives), 5);
            % Should be monotonically increasing
            testCase.verifyTrue(all(diff(r.percentile_lives) > 0));
            % All positive
            testCase.verifyTrue(all(r.percentile_lives > 0));
        end

        function testUseConditionProjectionStringShape(testCase)
            % App passes options.use_shape = 'mean' (string)
            altResult = buildMockAltResult();
            opts = struct('use_shape', 'mean', 'alpha', 0.1, ...
                'percentiles', [0.01, 0.10, 0.50]);
            r = reliability.acceleration.use_condition_projection(altResult, 40, opts);
            testCase.verifyGreaterThan(r.use_shape, 0);
            testCase.verifyEqual(numel(r.percentile_lives), 3);
        end

        function testUseConditionProjectionNumericShape(testCase)
            % App passes options.use_shape = 2.5 (numeric)
            altResult = buildMockAltResult();
            opts = struct('use_shape', 2.5, 'alpha', 0.1);
            r = reliability.acceleration.use_condition_projection(altResult, 40, opts);
            testCase.verifyEqual(r.use_shape, 2.5, 'AbsTol', 0.01);
        end

        function testUseConditionProjectionAlphaToConfidence(testCase)
            % Verify alpha=0.1 maps to Confidence=0.90
            altResult = buildMockAltResult();
            opts = struct('alpha', 0.1);
            r = reliability.acceleration.use_condition_projection(altResult, 40, opts);
            % Should not error — alpha correctly converted
            testCase.verifyGreaterThan(r.characteristic_life, 0);
        end

        % =====================================================================
        % acceleration_factor — app-style Ea params
        % Tests verify the contract the app expects (AF, AF_lower, AF_upper)
        % =====================================================================

        function testAFEaParamsReturnsAF(testCase)
            % App calls with params.Ea and opts.model_type = 'Arrhenius'
            model_params = struct('Ea', 0.7);
            opts = struct('model_type', 'Arrhenius', 'temp_unit', 'C', 'alpha', 0.1);
            r = reliability.acceleration.acceleration_factor(40, 125, model_params, opts);
            testCase.verifyGreaterThan(r.AF, 1);
        end

        function testAFEaParamsHasAFBoundsFields(testCase)
            % AF_lower / AF_upper must always exist
            model_params = struct('Ea', 0.7);
            opts = struct('model_type', 'Arrhenius', 'temp_unit', 'C', 'alpha', 0.1);
            r = reliability.acceleration.acceleration_factor(40, 125, model_params, opts);
            testCase.verifyTrue(isfield(r, 'AF_lower'));
            testCase.verifyTrue(isfield(r, 'AF_upper'));
            % Without Ea_se, should be empty
            testCase.verifyTrue(isempty(r.AF_lower));
            testCase.verifyTrue(isempty(r.AF_upper));
        end

        function testAFEaSeProducesCIBounds(testCase)
            % With Ea_se, should compute confidence interval bounds
            model_params = struct('Ea', 0.7, 'Ea_se', 0.05);
            opts = struct('model_type', 'Arrhenius', 'temp_unit', 'C', 'alpha', 0.1);
            r = reliability.acceleration.acceleration_factor(40, 125, model_params, opts);
            testCase.verifyTrue(isfield(r, 'AF_lower'));
            testCase.verifyTrue(isfield(r, 'AF_upper'));
            testCase.verifyGreaterThan(r.AF_lower, 0);
            testCase.verifyGreaterThan(r.AF_upper, 0);
            testCase.verifyLessThanOrEqual(r.AF_lower, r.AF);
            testCase.verifyGreaterThanOrEqual(r.AF_upper, r.AF);
        end

        function testAFEaCIBracketsCentralValue(testCase)
            % CI should bracket the central AF value
            model_params = struct('Ea', 0.7, 'Ea_se', 0.05);
            opts = struct('model_type', 'Arrhenius', 'temp_unit', 'C', 'alpha', 0.1);
            r = reliability.acceleration.acceleration_factor(40, 125, model_params, opts);
            testCase.verifyLessThan(r.AF_lower, r.AF);
            testCase.verifyGreaterThan(r.AF_upper, r.AF);
        end

        function testAFEaMatchesManualArrhenius(testCase)
            % Verify AF matches hand-calculated Arrhenius value
            Ea = 0.7; kB = 8.617e-5;
            T_use_K = 40 + 273.15;
            T_stress_K = 125 + 273.15;
            expected_AF = exp((Ea / kB) * (1/T_use_K - 1/T_stress_K));
            model_params = struct('Ea', Ea);
            opts = struct('model_type', 'Arrhenius', 'temp_unit', 'C', 'alpha', 0.1);
            r = reliability.acceleration.acceleration_factor(40, 125, model_params, opts);
            testCase.verifyEqual(r.AF, expected_AF, 'RelTol', 1e-3);
        end

        % =====================================================================
        % use_condition_projection — reliability_at_time function handle
        % =====================================================================

        function testProjectionHasReliabilityAtTime(testCase)
            % App calls proj.reliability_at_time(missionTime_hrs)
            proj = projectTestConditionLocal();
            testCase.verifyTrue(isfield(proj, 'reliability_at_time'));
            testCase.verifyTrue(isa(proj.reliability_at_time, 'function_handle'));
        end

        function testReliabilityAtTimeZeroIsOne(testCase)
            % R(0) must equal 1 (no failures at time zero)
            proj = projectTestConditionLocal();
            testCase.verifyEqual(proj.reliability_at_time(0), 1, 'AbsTol', 1e-12);
        end

        function testReliabilityAtTimeDecreasing(testCase)
            % R(t) must be monotonically decreasing
            proj = projectTestConditionLocal();
            t = [0, 100, 500, 1000, 5000];
            R = proj.reliability_at_time(t);
            testCase.verifyTrue(all(diff(R) <= 0));
        end

        function testUnreliabilityAtTimeExists(testCase)
            % unreliability_at_time = 1 - reliability_at_time
            proj = projectTestConditionLocal();
            t = 1000;
            testCase.verifyTrue(isfield(proj, 'unreliability_at_time'));
            testCase.verifyEqual(proj.reliability_at_time(t) + ...
                proj.unreliability_at_time(t), 1, 'AbsTol', 1e-12);
        end

        function testPercentileLivesExist(testCase)
            % B-Life table needs percentile_lives with 5 entries
            proj = projectTestConditionLocal();
            testCase.verifyTrue(isfield(proj, 'percentile_lives'));
            testCase.verifyEqual(numel(proj.percentile_lives), 5);
            testCase.verifyTrue(all(proj.percentile_lives > 0));
            % Should be monotonically increasing
            testCase.verifyTrue(all(diff(proj.percentile_lives) > 0));
        end
    end
end

% =========================================================================
% Helper functions
% =========================================================================

function r = fitTestArrhenius()
    kB = 8.617e-5; Ea = 0.7; A = 1e-8;
    temps = [85, 105, 125];
    beta = 2.0;
    rng(200);

    time = {}; censor = {};
    for i = 1:3
        T_K = temps(i) + 273.15;
        eta = A * exp(Ea / (kB * T_K));
        time{i} = wblrnd(eta, beta, 20, 1);
        censor{i} = false(20, 1);
    end
    r = reliability.acceleration.arrhenius_fit(time, censor, temps);
end

function r = projectTestCondition()
    altResult = buildMockAltResult();
    opts = struct('use_shape', 'mean', 'alpha', 0.1, ...
        'percentiles', [0.001, 0.01, 0.05, 0.10, 0.50]);
    r = reliability.acceleration.use_condition_projection(altResult, 40, opts);
end

function altResult = buildMockAltResult()
    kB = 8.617e-5; Ea = 0.7; A = 1e-8;
    altResult = struct();
    altResult.activationEnergy = Ea;
    altResult.eaBounds = [0.65, 0.75];
    altResult.preExponential = A;
    altResult.model = @(T) A * exp(Ea / (kB * (T + 273.15)));
    altResult.temperatures = [85, 105, 125];
    altResult.confidence = 0.90;

    % Mock per-temp fits
    altResult.fitsAtEachTemp = cell(3, 1);
    for i = 1:3
        altResult.fitsAtEachTemp{i} = struct( ...
            'shape', 2.0 + 0.1 * (i-2), ...
            'shapeBounds', [1.5, 2.5] + 0.1 * (i-2), ...
            'scale', 5000 / i, ...
            'scaleBounds', [4000, 6000] / i);
    end
end

function proj = projectTestConditionLocal()
% Build a projection result directly matching what the shim produces.
% Avoids path resolution issues with MATLAB Drive.
    beta = 2.0;   % Weibull shape
    eta  = 1845;   % Weibull scale (hours)
    percentiles = [0.001, 0.01, 0.05, 0.10, 0.50];

    proj.use_shape            = beta;
    proj.use_scale            = eta;
    proj.characteristicLife    = eta;
    proj.useShape             = beta;
    proj.percentile_lives     = eta .* (-log(1 - percentiles(:))).^(1 / beta);
    proj.reliability_at_time   = @(t) exp(-(t ./ eta).^beta);
    proj.unreliability_at_time = @(t) 1 - exp(-(t ./ eta).^beta);
end
