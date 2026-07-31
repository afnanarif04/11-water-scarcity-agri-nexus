# 01_packages_data.R
# Loads required packages, reads the processed panel data, and builds the
# standardized model objects used by every downstream script.
#
# Run this script first (or via 00_run_all.R). All later scripts assume
# `panel_full`, `model_std`, and `scale_params` exist in the workspace.

required_pkgs <- c("readr", "dplyr", "PAGFL")
for (p in required_pkgs) {
  if (!requireNamespace(p, quietly = TRUE)) {
    if (p == "PAGFL") {
      if (!requireNamespace("devtools", quietly = TRUE)) install.packages("devtools")
      devtools::install_github("Paul-Haimerl/PAGFL")
    } else {
      install.packages(p)
    }
  }
}
library(readr)
library(dplyr)
library(PAGFL)

set.seed(20260718)

# ---- 1. Load the full processed panel -------------------------------------
# The processed panel (data/estimation_panel_1992_2021.csv) is the balanced
# 127-country, 1992-2021 estimation sample described in the paper's Data
# section (Section 3.1). It is already cleaned: the irrigated-share composite
# has been constructed, stale water-stress flags have been added, and the
# precipitation variable used only for aridity-tercile profiling.
panel_full <- read_csv("data/estimation_panel_1992_2021.csv", show_col_types = FALSE)

cat("Panel loaded:", nrow(panel_full), "rows,",
    length(unique(panel_full$country_iso3)), "countries,",
    min(panel_full$year), "-", max(panel_full$year), "\n")

# ---- 2. Select model variables and drop incomplete cases -------------------
# Precipitation is EXCLUDED from the regression (it is a fixed climatological
# normal per country with zero within-country variance, which breaks the
# demeaned Cholesky decomposition inside PAGFL's ADMM step). It is retained
# in the raw panel only for the aridity-tercile profiling used in Table 6.
model_vars <- c("country_iso3", "year", "log_TFP_Index", "log_water_stress_lag1",
                 "irrigated_share_composite", "fertilizer_kg_ha_arable",
                 "log_gdp_pc", "rural_pop_pct")
model_data <- panel_full[, model_vars]
model_data <- model_data[complete.cases(model_data), ]

cat("Complete-case model data:", nrow(model_data), "rows,",
    length(unique(model_data$country_iso3)), "countries\n")

# ---- 3. Standardize regressors (z-score) -----------------------------------
# The pooled demeaned regressor matrix has condition number ~271,000 due to
# scale differences across variables (e.g. fertilizer use ranges 0-2,335
# kg/ha while log GDP per capita has within-country variance of ~0.001-0.5).
# PAGFL's ADMM step operates on group-specific subsamples, where this
# ill-conditioning can produce a locally singular matrix even when the pooled
# matrix is fine. Standardizing each regressor reduces the condition number to
# a numerically stable range (~17). This is a numerical-conditioning step, not
# a change to the model: coefficients are rescaled back to original units
# using the saved scale_params before reporting.
scale_params <- data.frame(
  variable = c("log_water_stress_lag1", "irrigated_share_composite",
               "fertilizer_kg_ha_arable", "log_gdp_pc", "rural_pop_pct"),
  mean = c(mean(model_data$log_water_stress_lag1), mean(model_data$irrigated_share_composite),
           mean(model_data$fertilizer_kg_ha_arable), mean(model_data$log_gdp_pc),
           mean(model_data$rural_pop_pct)),
  sd = c(sd(model_data$log_water_stress_lag1), sd(model_data$irrigated_share_composite),
         sd(model_data$fertilizer_kg_ha_arable), sd(model_data$log_gdp_pc),
         sd(model_data$rural_pop_pct))
)

model_data <- model_data %>%
  mutate(
    log_stress_lag1_z = as.numeric(scale(log_water_stress_lag1)),
    irrig_share_z = as.numeric(scale(irrigated_share_composite)),
    fert_z = as.numeric(scale(fertilizer_kg_ha_arable)),
    log_gdppc_z = as.numeric(scale(log_gdp_pc)),
    rural_pct_z = as.numeric(scale(rural_pop_pct))
  )

model_std <- data.frame(
  y = model_data$log_TFP_Index,
  log_stress_lag1_z = model_data$log_stress_lag1_z,
  irrig_share_z = model_data$irrig_share_z,
  fert_z = model_data$fert_z,
  log_gdppc_z = model_data$log_gdppc_z,
  rural_pct_z = model_data$rural_pct_z,
  i_index = model_data$country_iso3,
  t_index = model_data$year
)

cat("Standardized model data ready:", nrow(model_std), "rows,",
    length(unique(model_std$i_index)), "countries\n")
cat("01_packages_data.R complete\n\n")
