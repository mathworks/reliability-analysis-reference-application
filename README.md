# Reliability Analysis Reference Application

A MATLAB&reg; reference application for reliability engineering workflows — life distribution fitting, accelerated life testing (ALT), field risk assessment, and reliability statistics.

Built for reliability engineers in automotive, aerospace, electronics, and semiconductor industries who need to go beyond point-and-click tools and integrate reliability analysis into scriptable, repeatable workflows.

![MATLAB](https://img.shields.io/badge/MATLAB-R2020b%2B-blue)

## Setup

1. Clone this repository
2. Open MATLAB&reg; and navigate to the repository root
3. Add the root folder to your MATLAB&reg; path:
   ```matlab
   addpath('/path/to/Reliability-MATLAB');
   ```
4. Run the main app:
   ```matlab
   ReliabilityMAT
   ```

### MathWorks Products (https://www.mathworks.com)

Requires MATLAB&reg; release R2020b or newer (R2025b recommended)
- [Statistics and Machine Learning Toolbox&trade;](https://www.mathworks.com/products/statistics.html)

## Getting Started

Launch the app from the MATLAB&reg; command window:

```matlab
ReliabilityMAT
```

The main launcher provides access to four modules:

1. **Reliability Statistics** — Sample size determination, zero-failure testing, confidence intervals
2. **Life Distribution Fitting** — Fit Weibull, Lognormal, or Exponential distributions to time-to-failure data with censoring support
3. **Acceleration Modeling** — Import ALT data, fit an Arrhenius model, calculate acceleration factors, and project reliability at use conditions
4. **Field Risk Assessment** — Estimate field failure probability and PPM using Monte Carlo simulation

Each module accepts CSV or Excel data files. Two sample datasets are included in the `data/` folder to get started.

## Repository Structure

```
Reliability-MATLAB/
├── +reliability/              % Business logic packages
│   ├── +stats/                % Sample size, confidence intervals, Fisher's exact test
│   ├── +lifedist/             % Weibull, Lognormal, Exponential with censored data
│   ├── +acceleration/         % Arrhenius acceleration modeling
│   ├── +fieldrisk/            % Monte Carlo simulation, sensitivity analysis
│   ├── +io/                   % Data import/export
│   └── +utils/                % Core utilities
├── app/                       % App Designer interactive UIs
│   ├── ReliabilityMAT.mlapp   % Main launcher
│   ├── Life_Distribution_Fitting.mlapp
│   ├── Acceleration_Modeling.mlapp
│   ├── Field_risk_assess.mlapp
│   └── Statistics.mlapp
├── data/                      % Sample datasets
│   ├── ev_battery_Life_distribution.csv
│   └── ev_inverter_ALT.csv
└── README.md
```

## Module Reference

### Reliability Statistics (`+reliability/+stats/`)

| Function | Description |
|---|---|
| `sampleSize(R, C)` | Sample size for zero-failure reliability demonstration |
| `zeroFailureTest(n, R)` | Demonstrated reliability from zero-failure test |
| `confidenceInterval(data, C)` | Confidence intervals for reliability parameters |
| `fisherExactTest(table)` | Fisher's exact test for 2x2 contingency tables |
| `binomialReliability(n, f, C)` | Binomial reliability estimation with confidence bounds |

### Life Distribution Fitting (`+reliability/+lifedist/`)

| Function | Description |
|---|---|
| `fitWeibull(times, censored)` | MLE fitting of Weibull distribution with censored data |
| `fitLognormal(times, censored)` | MLE fitting of Lognormal distribution with censored data |
| `fitExponential(times, censored)` | MLE fitting of Exponential distribution with censored data |
| `kaplanMeier(times, censored)` | Kaplan-Meier nonparametric survival estimation |
| `goodnessOfFit(times, censored, dist)` | Anderson-Darling and KS goodness-of-fit tests |
| `compareDistributions(times, censored)` | Compare multiple distribution fits using AIC/BIC |
| `probabilityPlot(times, censored, dist)` | Probability plot with fitted line and confidence bands |

### Acceleration Modeling (`+reliability/+acceleration/`)

| Function | Description |
|---|---|
| `arrhenius(temps, times)` | Arrhenius model parameter estimation |
| `accelerationFactor(model, use, test)` | Acceleration factor between use and test conditions |
| `commonShapeTest(datasets)` | Likelihood ratio test for common Weibull shape across stresses |
| `multiTempRegression(temps, datasets)` | Multi-temperature Weibull regression |

### Field Risk Assessment (`+reliability/+fieldrisk/`)

| Function | Description |
|---|---|
| `fieldFailureProbability(model, stressDist)` | Field failure probability and PPM estimate |
| `monteCarloSimulation(model, stressDist, N)` | Monte Carlo simulation of field failures |
| `sensitivityAnalysis(model, params)` | Tornado chart sensitivity analysis |
| `useConditionProjection(model, profile)` | Reliability projection under field use conditions |
| `singleStressIntegration(model, stressDist)` | Numerical integration over single stress distribution |

## License

The license is available in the License.txt file in this repository.

Copyright 2025 The MathWorks, Inc.
