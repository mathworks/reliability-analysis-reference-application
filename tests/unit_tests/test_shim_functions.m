classdef test_shim_functions < matlab.unittest.TestCase
% test_shim_functions Tests for app-facing shim functions (weibull_fit,
% lognormal_fit, exponential_fit) that wrap the core fit* functions and add
% snake_case aliases, standard errors, and GOF fields.

    properties (TestParameter)
        Confidence = {0.90, 0.95};
    end

    methods (Test)

        % --- weibull_fit ---

        function testWeibullShimFieldsExist(testCase)
            rng(100);
            t = wblrnd(1000, 2, [80, 1]);
            c = [zeros(60,1); ones(20,1)];
            r = reliability.lifedist.weibull_fit(t, c);

            % Core fields
            testCase.verifyTrue(isfield(r, 'distribution'));
            testCase.verifyTrue(isfield(r, 'shape'));
            testCase.verifyTrue(isfield(r, 'scale'));

            % Snake_case aliases
            testCase.verifyTrue(isfield(r, 'log_likelihood'));
            testCase.verifyTrue(isfield(r, 'shape_ci'));
            testCase.verifyTrue(isfield(r, 'scale_ci'));
            testCase.verifyTrue(isfield(r, 'aic'));
            testCase.verifyTrue(isfield(r, 'bic'));

            % Standard errors (app-required)
            testCase.verifyTrue(isfield(r, 'shape_se'));
            testCase.verifyTrue(isfield(r, 'scale_se'));

            % GOF fields (app-required)
            testCase.verifyTrue(isfield(r, 'ad_statistic'));
            testCase.verifyTrue(isfield(r, 'ad_pvalue'));
            testCase.verifyTrue(isfield(r, 'ks_statistic'));
            testCase.verifyTrue(isfield(r, 'ks_pvalue'));
        end

        function testWeibullShimSEPositive(testCase)
            rng(101);
            t = wblrnd(1000, 2, [80, 1]);
            c = [zeros(60,1); ones(20,1)];
            r = reliability.lifedist.weibull_fit(t, c);

            testCase.verifyGreaterThan(r.shape_se, 0);
            testCase.verifyGreaterThan(r.scale_se, 0);
        end

        function testWeibullShimAliasConsistency(testCase)
            rng(102);
            t = wblrnd(1000, 2, [50, 1]);
            c = zeros(50, 1);
            r = reliability.lifedist.weibull_fit(t, c);

            testCase.verifyEqual(r.aic, r.AIC);
            testCase.verifyEqual(r.bic, r.BIC);
            testCase.verifyEqual(r.log_likelihood, r.logLikelihood);
            testCase.verifyEqual(r.shape_ci, r.shapeBounds);
            testCase.verifyEqual(r.scale_ci, r.scaleBounds);
        end

        % --- lognormal_fit ---

        function testLognormalShimFieldsExist(testCase)
            rng(110);
            t = lognrnd(7, 1, [80, 1]);
            c = [zeros(60,1); ones(20,1)];
            r = reliability.lifedist.lognormal_fit(t, c);

            testCase.verifyTrue(isfield(r, 'mu'));
            testCase.verifyTrue(isfield(r, 'sigma'));
            testCase.verifyTrue(isfield(r, 'mu_se'));
            testCase.verifyTrue(isfield(r, 'sigma_se'));
            testCase.verifyTrue(isfield(r, 'mu_ci'));
            testCase.verifyTrue(isfield(r, 'sigma_ci'));
            testCase.verifyTrue(isfield(r, 'median_life'));
            testCase.verifyTrue(isfield(r, 'ad_statistic'));
            testCase.verifyTrue(isfield(r, 'ks_statistic'));
        end

        function testLognormalShimSEPositive(testCase)
            rng(111);
            t = lognrnd(7, 1, [80, 1]);
            c = [zeros(60,1); ones(20,1)];
            r = reliability.lifedist.lognormal_fit(t, c);

            testCase.verifyGreaterThan(r.mu_se, 0);
            testCase.verifyGreaterThan(r.sigma_se, 0);
        end

        function testLognormalShimSEReasonable(testCase, Confidence)
            % SE derived from CI should be roughly CI_width / (2*z)
            rng(112);
            t = lognrnd(7, 0.5, [100, 1]);
            c = zeros(100, 1);
            r = reliability.lifedist.lognormal_fit(t, c, 'Confidence', Confidence);

            z = norminv((1 + Confidence) / 2);
            expected_mu_se = (r.mu_ci(2) - r.mu_ci(1)) / (2 * z);
            testCase.verifyEqual(r.mu_se, expected_mu_se, 'RelTol', 1e-10);
        end

        % --- exponential_fit ---

        function testExponentialShimFieldsExist(testCase)
            rng(120);
            t = exprnd(500, [80, 1]);
            c = [zeros(60,1); ones(20,1)];
            r = reliability.lifedist.exponential_fit(t, c);

            % App-expected fields (no underscore)
            testCase.verifyTrue(isfield(r, 'lambda'));
            testCase.verifyTrue(isfield(r, 'lambda_se'));
            testCase.verifyTrue(isfield(r, 'lambda_ci'));
            testCase.verifyTrue(isfield(r, 'meanlife'));
            testCase.verifyTrue(isfield(r, 'meanlife_se'));
            testCase.verifyTrue(isfield(r, 'meanlife_ci'));

            % GOF
            testCase.verifyTrue(isfield(r, 'ad_statistic'));
            testCase.verifyTrue(isfield(r, 'ks_statistic'));
        end

        function testExponentialShimLambdaConsistency(testCase)
            rng(121);
            t = exprnd(500, [50, 1]);
            c = zeros(50, 1);
            r = reliability.lifedist.exponential_fit(t, c);

            testCase.verifyEqual(r.lambda, r.rate);
            testCase.verifyEqual(r.lambda_ci, r.rateBounds);
            testCase.verifyEqual(r.meanlife, r.meanLife);
            testCase.verifyEqual(r.meanlife_ci, r.meanLifeBounds);
        end

        function testExponentialShimSEPositive(testCase)
            rng(122);
            t = exprnd(500, [80, 1]);
            c = [zeros(60,1); ones(20,1)];
            r = reliability.lifedist.exponential_fit(t, c);

            testCase.verifyGreaterThan(r.lambda_se, 0);
            testCase.verifyGreaterThan(r.meanlife_se, 0);
        end

        % --- GOF fields from shims ---

        function testShimGOFPValuesInRange(testCase)
            rng(130);
            t = wblrnd(1000, 2, [80, 1]);
            c = [zeros(60,1); ones(20,1)];

            w = reliability.lifedist.weibull_fit(t, c);
            testCase.verifyGreaterThanOrEqual(w.ad_pvalue, 0);
            testCase.verifyLessThanOrEqual(w.ad_pvalue, 1);
            testCase.verifyGreaterThanOrEqual(w.ks_pvalue, 0);
            testCase.verifyLessThanOrEqual(w.ks_pvalue, 1);
        end

        function testShimGOFStatisticsPositive(testCase)
            rng(131);
            t = lognrnd(7, 1, [80, 1]);
            c = [zeros(60,1); ones(20,1)];

            ln = reliability.lifedist.lognormal_fit(t, c);
            testCase.verifyGreaterThan(ln.ad_statistic, 0);
            testCase.verifyGreaterThan(ln.ks_statistic, 0);
        end
    end
end
