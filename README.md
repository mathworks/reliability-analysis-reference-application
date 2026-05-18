# Reliability Analysis Reference Application

A MATLAB&reg; reference application for reliability engineering workflows — life distribution fitting, accelerated life testing (ALT), field risk assessment, and reliability statistics.

![MATLAB](https://img.shields.io/badge/MATLAB-R2020b%2B-blue)

![Main Launcher](Scr-main.png)

![Field Risk Assessment](Scr_Field_Risk_Assessment.png)

## Setup

1. Clone this repository
2. Open MATLAB&reg; and navigate to the repository root
3. Add the repository folders to your MATLAB&reg; path:
   ```matlab
   addpath('/path/to/Reliability-MATLAB');
   addpath('/path/to/Reliability-MATLAB/app');
   ```
   Or add all subfolders at once:
   ```matlab
   addpath(genpath('/path/to/Reliability-MATLAB'));
   ```
4. Run the main app:
   ```matlab
   ReliabilityMAT
   ```

### MathWorks Products (https://www.mathworks.com)

Requires MATLAB&reg; release R2020b or newer (R2025b recommended)
- [Statistics and Machine Learning Toolbox&trade;](https://www.mathworks.com/products/statistics.html)

### 3rd Party Products

None.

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

Each module accepts CSV or Excel data files. Sample datasets are included in the `data/` folder to get started.

## Sample Data

Two simulated datasets are included in `data/` that serve as example inputs for the Life Distribution Fitting and Acceleration Modeling modules:

- `ev_battery_Life_distribution.csv` — EV battery time-to-failure data
- `ev_inverter_ALT.csv` — EV inverter accelerated life test data at multiple temperatures

## Repository Structure

```
Reliability-MATLAB/
+-- +reliability/              % Function packages (all business logic)
|   +-- +stats/                % Sample size, confidence intervals, Fisher's exact test
|   +-- +lifedist/             % Weibull, Lognormal, Exponential fitting; Kaplan-Meier; GOF
|   +-- +acceleration/         % Arrhenius acceleration modeling
|   +-- +fieldrisk/            % Monte Carlo simulation, sensitivity analysis
|   +-- +io/                   % Data import/export (CSV, Excel)
|   +-- +utils/                % ReliabilityData class, distribution helpers
+-- app/                       % App Designer interactive UIs
|   +-- ReliabilityMAT.mlapp   % Main launcher
|   +-- Life_Distribution_Fitting.mlapp
|   +-- Acceleration_Modeling.mlapp
|   +-- Field_risk_assess.mlapp
|   +-- Statistics.mlapp
+-- tests/                     % Test suite (264 tests)
|   +-- unit_tests/            % Functional correctness and app compatibility
|   +-- validation/            % Parameter recovery against known values
|   +-- tests.md               % Test documentation
+-- data/                      % Sample datasets
+-- README.md
```

## Testing

Run the full test suite (264 tests):

```matlab
results = runtests('tests', 'IncludeSubfolders', true);
```

See [`tests/tests.md`](tests/tests.md) for test categories, coverage details, and the complete test file index.

## License

The license is available in the [LICENSE.md](LICENSE.md) file in this repository.

## Community Support

[MATLAB Central](https://www.mathworks.com/matlabcentral)

Copyright 2026 The MathWorks, Inc.
