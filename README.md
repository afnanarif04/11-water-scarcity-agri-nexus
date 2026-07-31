# Replication Package

## Overview

This repository contains the data and code required to replicate the empirical results in a paper testing whether the relationship between water stress and agricultural productivity varies systematically across countries, and whether standard grouped-panel estimation is reliable once cross-sectional dependence is taken into account. The paper applies the pairwise adaptive group fused lasso (PAGFL) of Mehrabani (2023) to a panel of 127 countries observed from 1992 to 2021, together with a defactored variant that removes common cross-sectional components before estimation, and a battery of real-data robustness checks (no Monte Carlo simulation is used anywhere in the paper).

## Software Requirements

- R version 4.3.3 or later
- Required packages: `readr`, `dplyr`, `PAGFL`

Install with:

```r
install.packages(c("readr", "dplyr", "devtools"))
devtools::install_github("Paul-Haimerl/PAGFL")
```

The `PAGFL` package implements Mehrabani, A. (2023). Estimation and identification of latent group structures in panel data. *Journal of Econometrics*, 235(2), 1464-1482.

## Repository Structure

```
replication_pkg/
├── README.md
├── LICENSE
├── data/
│   ├── README_data.md
│   ├── estimation_panel_1992_2021.csv
│   └── estimation_panel_1992_2021.xlsx
├── code/
│   ├── 00_run_all.R                    <- master runner
│   ├── 01_packages_data.R              <- loads data, builds standardized model objects
│   ├── 02_prelim_tests.R               <- CD-test helpers, sample composition, data-quality flags
│   ├── 03_main_estimation.R            <- standard PAGFL, full sample (Table 3, Panel A)
│   ├── 04_defactored_estimation.R      <- DF-PAGFL, full sample (Table 3, Panel A)
│   ├── 05_subperiod_stability.R        <- 1992-2006 and 2007-2021 windows (Table 3)
│   ├── 06_cereal_yield_robustness.R    <- cereal yield outcome (Table 3)
│   ├── 07_dynamic_cce_check.R          <- dynamic CCE augmentation robustness check
│   ├── 08_country_diagnostic.R         <- country-level residual correlation (Table 4)
│   └── 09_levels_vs_logs.R             <- levels vs. logarithms specification check
├── figures/
│   ├── README.md                       <- figure-specific replication instructions
│   ├── fig1_fig2_tfp_waterstress_by_region.py
│   ├── fig4_conventional_splits_trajectories.py
│   ├── fig5_dualaxis_levels_by_region.py
│   └── fig6_dualaxis_dispersion_by_region.py
└── output/
    └── (created by the scripts)
```

Figures 3 and 7 (analytical flowchart and analytical framework diagram) are
conceptual illustrations generated with an AI image tool, not data-driven
figures; no replication code applies to them.

## Replication Instructions

**Option 1 — run everything:**

```r
setwd("replication_pkg")   # repository root
source("code/00_run_all.R")
```

**Option 2 — run scripts individually.** Each script after `01_packages_data.R` sources it internally, so any script can be run on its own from the repository root, e.g.:

```r
setwd("replication_pkg")
source("code/04_defactored_estimation.R")
```

**Note on runtime:** each full tuning-parameter grid (10-12 values of lambda) takes approximately 15-45 minutes depending on the specification and machine, since PAGFL's ADMM solver is run once per grid point. The full `00_run_all.R` pipeline can take several hours. For a quick correctness check without running the full grid, fit a single lambda value directly, e.g.:

```r
source("code/01_packages_data.R")
fit <- pagfl(y ~ log_stress_lag1_z + irrig_share_z + fert_z + log_gdppc_z + rural_pct_z,
             data = model_std, index = c("i_index", "t_index"), lambda = 2.0, method = "PLS")
```

## Output File Table

| Script | Output file | Paper table/section |
|---|---|---|
| 02_prelim_tests.R | table_region_composition.csv, table_income_composition.csv, table_stale_flag_summary.csv | Section 3.1 (Data) |
| 03_main_estimation.R | table3_standard_row.csv | Table 3, Panel A (row 1) |
| 04_defactored_estimation.R | table3_defactored_row.csv | Table 3, Panel A (row 2) |
| 05_subperiod_stability.R | table3_subperiod_rows.csv | Table 3, Panel A (rows 3-4) |
| 06_cereal_yield_robustness.R | table3_yield_row.csv | Table 3, Panel A (row 5) |
| 07_dynamic_cce_check.R | table_dynamic_cce_check.csv | Section 4.1 (robustness discussion) |
| 08_country_diagnostic.R | table4_country_residual_correlation.csv | Table 4, Panel B |
| 09_levels_vs_logs.R | table_levels_vs_logs.csv | Section 4.1 (robustness discussion) |

Table 1 (literature review summary), Table 2 (variable definitions and
descriptive statistics), Table 3 Panel B (data-quality robustness) and
Panel C (conventional country splits), and Table 4 Panel A (Pesaran CD
test) are constructed directly from the processed data file and published
results; their contents can be reproduced from
`data/estimation_panel_1992_2021.csv` using standard descriptive functions
together with the estimation scripts above.

Figures 1, 2, 4, 5, and 6 are produced by the Python scripts in
`figures/` (see `figures/README.md`). Figures 3 and 7 are AI-generated
conceptual diagrams with no associated code.

## Estimator Table

| Code label | Estimator | Citation |
|---|---|---|
| Standard PAGFL | Pairwise adaptive group fused lasso, penalized least squares | Mehrabani, A. (2023). *Journal of Econometrics*, 235(2), 1464-1482 |
| DF-PAGFL | PAGFL applied to CCE-defactored data | Mehrabani (2023); defactoring step from Pesaran, M. H. (2006). *Econometrica*, 74(4), 967-1012 |
| Dynamic CCE check | PAGFL with lagged cross-sectional mean augmentation | Chudik, A., & Pesaran, M. H. (2015). *Journal of Econometrics*, 188(2), 393-420 |
| CD test | Pesaran cross-sectional dependence test | Pesaran, M. H. (2021). *Empirical Economics*, 60(1), 13-50 (NOT the 2004 working-paper version) |

## Notes

- Tested with R 4.3.3 on Ubuntu 24.04.
- `set.seed(20260718)` is called at the start of `00_run_all.R` and in each individual script for reproducibility, though PAGFL's PLS estimation is deterministic given the data and tuning parameter (the seed affects only any stochastic preliminary steps, if present in the installed package version).
- All data are real; no Monte Carlo simulation is used anywhere in this paper.
