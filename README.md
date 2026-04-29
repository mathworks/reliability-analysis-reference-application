# Reliability Analysis Reference Application

A MATLAB&reg; reference application for reliability engineering workflows — life distribution fitting, accelerated life testing (ALT), field risk assessment, and reliability statistics.

Built for reliability engineers in automotive, aerospace, electronics, and semiconductor industries who need to go beyond point-and-click tools and integrate reliability analysis into scriptable, repeatable workflows.

![MATLAB](https://img.shields.io/badge/MATLAB-R2020b%2B-blue)

![Main Launcher](Scr-main.png)

![Field Risk Assessment](Scr_Field_Risk_Assessment.png)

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

## License

The license is available in the [LICENSE.md](LICENSE.md) file in this repository.

Copyright 2025 The MathWorks, Inc.
