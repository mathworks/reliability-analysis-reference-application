# ReliabilityMAT - MATLAB Reliability Analysis Toolkit

A production-ready MATLAB R2025b reliability engineering toolkit for senior engineers in automotive, aerospace, electronics, and semiconductor industries.

## Overview

ReliabilityMAT provides four integrated modules covering the complete reliability analysis workflow:

1. **Reliability Statistics** (`+reliability/+stats/`) — Sample size, confidence intervals, Fisher's exact test
2. **Life Distribution Fitting** (`+reliability/+lifedist/`) — Weibull, Lognormal, Exponential with censored data
3. **Acceleration Modeling** (`+reliability/+acceleration/`) — Arrhenius, Black's equation, Coffin-Manson
4. **Field Risk Assessment** (`+reliability/+fieldrisk/`) — Monte Carlo simulation, sensitivity analysis

## Requirements

- MATLAB R2020b or later (R2025b recommended)
- Statistics and Machine Learning Toolbox

## Installation

1. Clone or download this repository
2. Add the repository root to your MATLAB path:
   ```matlab
   addpath('/path/to/Reliability-MATLAB');
   ```

## Quick Start

### Sample Size Determination
```matlab
% Zero-failure demonstration: R=0.99 at 90% confidence
result = reliability.stats.sampleSize(0.99, 0.90);
fprintf('Required sample size: %d\n', result.n);  % 230
```

### Weibull Fitting with Censored Data
```matlab
rng(1); times = wblrnd(1000, 2, 100, 1);
censored = times > 800; times = min(times, 800);
fit = reliability.lifedist.fitWeibull(times, censored);
fprintf('β = %.2f, η = %.0f\n', fit.shape, fit.scale);
```

### Arrhenius Acceleration Modeling
```matlab
af = reliability.acceleration.accelerationFactor('arrhenius', 55, 125, 'Ea', 0.7);
fprintf('Acceleration Factor: %.1f×\n', af.AF);
```

### Field Risk Assessment
```matlab
stressDist = struct('type', 'discrete', 'values', [25 55 85], ...
    'probabilities', [0.5 0.3 0.2]);
risk = reliability.fieldrisk.fieldFailureProbability(altResult, stressDist, ...
    'MissionTime', 50000, 'Shape', 2);
fprintf('PPM: %.0f\n', risk.ppm);
```

## Repository Structure

```
Reliability-MATLAB/
├── +reliability/              # Business logic packages
│   ├── +stats/                # Module 1: Statistics tools
│   │   ├── sampleSize.m
│   │   ├── zeroFailureTest.m
│   │   ├── confidenceInterval.m
│   │   ├── fisherExactTest.m
│   │   └── binomialReliability.m
│   ├── +lifedist/             # Module 2: Life distribution fitting
│   │   ├── fitWeibull.m
│   │   ├── fitLognormal.m
│   │   ├── fitExponential.m
│   │   ├── kaplanMeier.m
│   │   ├── goodnessOfFit.m
│   │   ├── compareDistributions.m
│   │   └── probabilityPlot.m
│   ├── +acceleration/         # Module 3: Acceleration models
│   │   ├── arrhenius.m
│   │   ├── blackEquation.m
│   │   ├── coffinManson.m
│   │   ├── accelerationFactor.m
│   │   ├── commonShapeTest.m
│   │   └── multiTempRegression.m
│   ├── +fieldrisk/            # Module 4: Field risk assessment
│   │   ├── fieldFailureProbability.m
│   │   ├── monteCarloSimulation.m
│   │   ├── sensitivityAnalysis.m
│   │   ├── useConditionProjection.m
│   │   └── singleStressIntegration.m
│   ├── +io/                   # Data import/export
│   │   ├── importData.m
│   │   ├── exportData.m
│   │   └── createTemplate.m
│   └── +utils/                # Core utilities
│       └── ReliabilityData.m
├── app/                       # UI layer (App Designer - built manually)
│   └── README.md
├── tests/
│   ├── unit_tests/            # 80+ unit tests
│   ├── validation/            # Parameter recovery tests
│   └── data/                  # Test data files
├── demos/
│   ├── aerospace_defense/     # Avionics & gyroscope workflows
│   └── automotive/            # EV battery & inverter workflows
├── docs/
├── README.md
└── CLAUDE.md
```

## Module Reference

### Module 1: Reliability Statistics (`+reliability/+stats/`)

| Function | Description |
|---|---|
| `sampleSize(R, C)` | Compute sample size for zero-failure reliability demonstration |
| `zeroFailureTest(n, R)` | Evaluate demonstrated reliability from zero-failure test |
| `confidenceInterval(data, C)` | Confidence intervals for reliability parameters |
| `fisherExactTest(table)` | Fisher's exact test for 2×2 contingency tables |
| `binomialReliability(n, f, C)` | Binomial reliability estimation with confidence bounds |

### Module 2: Life Distribution Fitting (`+reliability/+lifedist/`)

| Function | Description |
|---|---|
| `fitWeibull(times, censored)` | MLE fitting of Weibull distribution with censored data |
| `fitLognormal(times, censored)` | MLE fitting of Lognormal distribution with censored data |
| `fitExponential(times, censored)` | MLE fitting of Exponential distribution with censored data |
| `kaplanMeier(times, censored)` | Kaplan-Meier nonparametric survival estimation |
| `goodnessOfFit(times, censored, dist)` | Anderson-Darling and KS goodness-of-fit tests |
| `compareDistributions(times, censored)` | Compare multiple distribution fits using AIC/BIC |
| `probabilityPlot(times, censored, dist)` | Probability plot with fitted line and confidence bands |

### Module 3: Acceleration Modeling (`+reliability/+acceleration/`)

| Function | Description |
|---|---|
| `arrhenius(temps, times)` | Arrhenius model parameter estimation |
| `blackEquation(J, times)` | Black's equation for electromigration |
| `coffinManson(dT, times)` | Coffin-Manson thermal cycling model |
| `accelerationFactor(model, use, test)` | Compute acceleration factor between use and test conditions |
| `commonShapeTest(datasets)` | Likelihood ratio test for common Weibull shape across stresses |
| `multiTempRegression(temps, datasets)` | Multi-temperature Weibull regression |

### Module 4: Field Risk Assessment (`+reliability/+fieldrisk/`)

| Function | Description |
|---|---|
| `fieldFailureProbability(model, stressDist)` | Estimate field failure probability and PPM |
| `monteCarloSimulation(model, stressDist, N)` | Monte Carlo simulation of field failures |
| `sensitivityAnalysis(model, params)` | Tornado chart sensitivity analysis of parameters |
| `useConditionProjection(model, profile)` | Project reliability under field use conditions |
| `singleStressIntegration(model, stressDist)` | Numerical integration over single stress distribution |

## Demo Workflows

### Aerospace & Defense
- **Avionics Power Supply ALT** — 60 units, 3 temperatures, full Arrhenius-Weibull workflow
- **Gyroscope Bearing Survival** — 200+ observations, KM estimation, distribution comparison
- **Harsh Environment Field Risk** — Bimodal temperature profile, Monte Carlo simulation

### Automotive
- **EV Battery Warranty** — 60 vehicles, 70% censored, warranty exposure prediction
- **EV Inverter ALT** — 90 units IGBT wire bond fatigue, Arrhenius acceleration
- **EV Field Risk** — Bimodal duty cycle, city vs highway risk comparison

## Running Tests

```matlab
% Run all tests
results = runtests('tests', 'IncludeSubfolders', true);

% Run specific test suite
results = runtests('tests/unit_tests/test_weibull_fit.m');

% Run validation tests only
results = runtests('tests/validation');
```

## Architecture

All computation lives in `+reliability/` packages. The design supports three access modes:
1. **App Designer UI** — Callbacks extract data → call business logic → update UI
2. **Script/Command Line** — Direct function calls from MATLAB scripts
3. **Programmatic/Agentic** — Functions callable from AI agents or automated pipelines

## Roadmap

Additional acceleration models (Eyring, Power Law, Coffin-Manson)

Additional life distributions (Normal, Gamma)

## License

Copyright MathWorks (c) 2026. All rights reserved.
