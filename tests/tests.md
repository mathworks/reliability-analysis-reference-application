# Test Suite Documentation

## Overview

264 test methods across 31 test files. All tests pass on MATLAB R2025b with Statistics and Machine Learning Toolbox.

Run the full suite:

```matlab
results = runtests('tests', 'IncludeSubfolders', true);
```

## Test Categories

### 1. Parameter Recovery (validation/)

These tests generate synthetic data from distributions with **known parameters**, fit the model, and verify that estimated parameters match the true values within specified tolerances. This is the primary correctness check for all fitting algorithms.

| File | Distribution | What It Validates |
|------|-------------|-------------------|
| `test_weibull_parameter_recovery.m` | Weibull | Recovery at (β=1, η=500), (β=2, η=1000), (β=3.5, η=2000); 30% and 50% censoring |
| `test_lognormal_parameter_recovery.m` | Lognormal | Recovery at (μ=6, σ=0.5), (μ=7, σ=1); censoring; median life = exp(μ) |
| `test_exponential_parameter_recovery.m` | Exponential | Recovery at λ=0.001; MTTF recovery; censoring; shape≈1 (Weibull equivalence) |

Tolerances: 10% for uncensored data, 15% for heavily censored (50%+). These tolerances account for sampling variability inherent in MLE with finite samples.

### 2. Known-Value Validation (unit_tests/)

These tests compare function outputs against **published reference values** that can be independently verified from textbooks, statistical tables, or analytical formulas.

| Function | Reference Values Checked |
|----------|-------------------------|
| Sample size (classical) | n=22 (R=0.90, C=0.90), n=230 (R=0.99, C=0.90), n=299 (R=0.99, C=0.95), n=2302 (R=0.999, C=0.90) — standard chi-square reliability demonstration table values |
| Zero-failure test | Same published table values; acceleration benefit = nBaseline/n |
| Kaplan-Meier | Textbook 7-subject example with known product-limit survival probabilities (S(t1)=6/7, S(t2)=5/7, etc.) |
| Confidence intervals | Clopper-Pearson, Wilson, and Agresti-Coull methods checked against analytical formulas; all three methods converge for large n |
| Fisher's exact test | Known significant/non-significant 2x2 tables; symmetric table gives OR=1; perfect association gives p<0.001 |
| Binomial calculator | PMF and CDF against built-in MATLAB binopdf/binocdf; mean=np, variance=np(1-p) |

### 3. Boundary and Constraint Validation (unit_tests/)

These tests verify that outputs satisfy physical and mathematical constraints that must hold regardless of input data.

**Constraints tested across the suite:**
- Reliability R(t) is in [0, 1] and monotonically decreasing
- CDF F(t) is in [0, 1] and monotonically increasing
- R(t) + F(t) = 1
- Hazard rate h(t) >= 0
- Confidence interval: lower <= point estimate <= upper
- Wider confidence level produces wider intervals
- Higher stress produces higher failure probability
- Acceleration factor = 1 when use and test stress are identical
- B-life ordering: B1 < B10 < median < characteristic life
- Akaike weights sum to 1
- Delta AIC >= 0 for all models, = 0 for best model
- Kaplan-Meier survival: starts <= 1, monotonically decreasing, reaches 0 when all fail
- Plotting positions in (0, 1) and monotonically increasing for uncensored failures
- Sample size increases with higher reliability or confidence targets

### 4. App Compatibility (unit_tests/)

These tests verify that function output structs contain all fields required by the App Designer GUI callbacks. If a field is missing or misnamed, the app crashes at runtime.

| File | What It Validates |
|------|-------------------|
| `test_shim_functions.m` | All output fields for weibull_fit, lognormal_fit, exponential_fit; SE > 0; snake_case aliases match camelCase originals |
| `test_acceleration_shim_fields.m` | All output fields for arrhenius_fit (20+ fields), use_condition_projection (10+ fields), acceleration_factor (AF bounds, reliability function handles) |
| `test_field_risk_shim_fields.m` | Time-series outputs (field_cdf, field_reliability, field_hazard_rate); Monte Carlo confidence intervals; app-style parameter forwarding |
| `test_statistics_shim_fields.m` | All output fields for binomial_prob, confidence_interval, fisher_exact, sample_size_classical, sample_size_bayesian |
| `test_compiled_compatibility.m` | Categorical/string type coercion for App Designer runtime; ReliabilityData accepts categorical inputs; exportData/createTemplate accept categorical filepaths |

### 5. Data Import/Export (unit_tests/)

Round-trip tests verifying that data survives import, export, and reimport without corruption.

| File | What It Validates |
|------|-------------------|
| `test_import_export.m` | CSV import with default and custom column names; Excel import with sheet selection; column-by-index resolution; censor value interpretation (0 vs 1); label defaults to filename; CSV and Excel export round-trips; createTemplate with/without stress column; full workflow (template -> fill -> import -> export -> reimport) |

Error handling: file not found, missing columns, unsupported file formats.

### 6. Model Comparison (unit_tests/)

| File | What It Validates |
|------|-------------------|
| `test_compare_distributions.m` | Correct best-model selection when data is clearly Weibull, Lognormal, or Exponential; Akaike weights sum to 1; ranking table sorted by AIC; works with censored data and distribution subsets |

### 7. Visualization (unit_tests/)

| File | What It Validates |
|------|-------------------|
| `test_probability_plot.m` | Probability plots for all 3 distributions; plotting positions valid and monotone; Weibull coordinate transform (X = ln(t)); censored data shown correctly; confidence bounds present; ShowFit=false produces no fit data |

## Test File Index

| File | Methods | Category |
|------|---------|----------|
| test_import_export.m | 17 | Import/Export |
| test_acceleration_shim_fields.m | 26 | App Compatibility |
| test_statistics_shim_fields.m | 31 | App Compatibility |
| test_field_risk_shim_fields.m | 17 | App Compatibility |
| test_zero_failure_test.m | 13 | Known-Value + Boundary |
| test_kaplan_meier.m | 12 | Known-Value + Boundary |
| test_compare_distributions.m | 12 | Model Comparison |
| test_compiled_compatibility.m | 12 | App Compatibility |
| test_sensitivity_analysis.m | 12 | Boundary |
| test_shim_functions.m | 11 | App Compatibility |
| test_probability_plot.m | 10 | Visualization |
| test_sample_size_classical.m | 7 | Known-Value |
| test_confidence_interval.m | 7 | Known-Value + Boundary |
| test_gof_censored.m | 7 | Boundary |
| test_fisher_exact.m | 6 | Known-Value |
| test_weibull_fit.m | 5 | Parameter Recovery + Boundary |
| test_acceleration_factor.m | 5 | Known-Value + Boundary |
| test_weibull_parameter_recovery.m | 5 | Parameter Recovery |
| test_binomial_prob.m | 4 | Known-Value |
| test_confidence_bounds.m | 4 | Boundary |
| test_lognormal_parameter_recovery.m | 4 | Parameter Recovery |
| test_exponential_parameter_recovery.m | 4 | Parameter Recovery |
| test_ReliabilityData.m | 9 | Data Structure |
| test_goodness_of_fit.m | 3 | Boundary |
| test_monte_carlo_simulation.m | 3 | Boundary |
| test_arrhenius_fit.m | 3 | Parameter Recovery |
| test_common_shape_test.m | 3 | Boundary |
| test_field_failure_probability.m | 3 | Boundary |
| test_single_stress_integration.m | 3 | Boundary |
| test_use_condition_projection.m | 3 | Boundary |
| test_sample_size_bayesian.m | 3 | Known-Value |

## Third-Party Dependencies

None. All tests use only MATLAB built-in functions and Statistics and Machine Learning Toolbox.

## Code Generation

Function files were generated using Claude Code (Anthropic enterprise license). The test suite validates correctness independently of how the code was produced.

## MATLAB and Toolbox Functions Used

All source code uses only documented MATLAB built-in functions and Statistics and Machine Learning Toolbox functions. No undocumented or internal functions are used. The 23 toolbox functions:

| Category | Functions |
|----------|-----------|
| Distribution fitting | `wblfit`, `lognfit`, `expfit` |
| CDF / PDF / inverse | `normcdf`, `normpdf`, `norminv`, `binopdf`, `binocdf`, `lognpdf`, `betainv`, `betacdf`, `chi2inv`, `chi2cdf`, `tinv` |
| Goodness-of-fit testing | `adtest`, `kstest`, `ecdf` |
| Distribution objects | `makedist`, `cdf` |
| Special math | `gamma`, `gammaln` |
| Regression / optimization | `regress`, `fminbnd` |
