# 07_dynamic_cce_check.R
# Robustness check on the defactoring step: augments the contemporaneous CCE
# defactoring with lagged cross-sectional means of the regressors, following
# the dynamic CCE (DCCE) extension of Chudik and Pesaran (2015). Tests
# whether a richer factor structure changes the CD-test result relative to
# the simpler contemporaneous-only defactoring used in 04_defactored_estimation.R
# (Section 5.8 of the paper).
#
# IMPLEMENTATION NOTE: an earlier version of this script incorrectly
# subtracted both the contemporaneous AND the lagged cross-sectional mean
# from the outcome at unit weight, which double-counted the common level and
# shifted the defactored outcome away from zero. The correct dynamic CCE
# augmentation, used below, defactors the outcome and regressors
# contemporaneously as in the main specification, and adds the LAGGED
# cross-sectional means of the regressors as ADDITIONAL covariates with
# their own estimated coefficients, rather than subtracting them directly.
#
# Requires: 01_packages_data.R and 02_prelim_tests.R have been run.

source("code/01_packages_data.R")
source("code/02_prelim_tests.R")
dir.create("output", showWarnings = FALSE)

vars_to_defactor <- c("log_TFP_Index", "log_water_stress_lag1", "irrigated_share_composite",
                       "fertilizer_kg_ha_arable", "log_gdp_pc", "rural_pop_pct")

model_data <- panel_full[, c("country_iso3", "year", vars_to_defactor)]
model_data <- model_data[complete.cases(model_data), ]

defac <- model_data %>%
  arrange(country_iso3, year) %>%
  group_by(year) %>%
  mutate(across(all_of(vars_to_defactor), ~ mean(., na.rm = TRUE), .names = "{.col}_csmean")) %>%
  ungroup() %>%
  arrange(country_iso3, year) %>%
  group_by(country_iso3) %>%
  mutate(across(ends_with("_csmean"), ~ dplyr::lag(., 1), .names = "{.col}_lag1")) %>%
  ungroup()

# Contemporaneous defactoring (outcome and regressors), as in the main
# specification.
for (v in vars_to_defactor) {
  csmean_col <- paste0(v, "_csmean")
  defac[[paste0(v, "_df")]] <- defac[[v]] - defac[[csmean_col]]
}

# Lagged cross-sectional means of the regressors enter as additional
# covariates (dynamic augmentation), not as further subtractions.
model_dcce <- data.frame(
  y = defac$log_TFP_Index_df,
  log_stress_lag1_z = as.numeric(scale(defac$log_water_stress_lag1_df)),
  irrig_share_z = as.numeric(scale(defac$irrigated_share_composite_df)),
  fert_z = as.numeric(scale(defac$fertilizer_kg_ha_arable_df)),
  log_gdppc_z = as.numeric(scale(defac$log_gdp_pc_df)),
  rural_pct_z = as.numeric(scale(defac$rural_pop_pct_df)),
  csmean_stress_lag1_z = as.numeric(scale(defac$log_water_stress_lag1_csmean_lag1)),
  csmean_irrig_lag1_z = as.numeric(scale(defac$irrigated_share_composite_csmean_lag1)),
  i_index = defac$country_iso3,
  t_index = defac$year
)
model_dcce <- model_dcce[complete.cases(model_dcce), ]
cat("Dynamic CCE data:", nrow(model_dcce), "rows,",
    length(unique(model_dcce$i_index)), "countries\n")
cat("Mean of defactored outcome (should be near zero):", round(mean(model_dcce$y), 6), "\n\n")

# ---- Estimate PAGFL with the dynamic augmentation --------------------------
lambda_grid <- exp(log(10) * seq(log10(0.05), log10(10), length.out = 8))
results <- vector("list", length(lambda_grid))

cat("=== Dynamic CCE-augmented PAGFL estimation ===\n")
for (i in seq_along(lambda_grid)) {
  lam <- lambda_grid[i]
  fit <- pagfl(y ~ log_stress_lag1_z + irrig_share_z + fert_z + log_gdppc_z + rural_pct_z +
                 csmean_stress_lag1_z + csmean_irrig_lag1_z,
               data = model_dcce, index = c("i_index", "t_index"), lambda = lam, method = "PLS",
               min_group_frac = 0.05, max_iter = 100000, tol_convergence = 1e-8,
               parallel = FALSE, verbose = FALSE)
  results[[i]] <- list(lambda = lam, K = fit$groups$n_groups, IC = fit$IC$IC,
                        converged = fit$convergence$convergence, iter = fit$convergence$iter,
                        residuals = as.numeric(fit$residuals))
  cat(sprintf("[%2d/%d] lambda=%.4f: conv=%s(%d) K=%d IC=%.4f\n",
              i, length(lambda_grid), lam, fit$convergence$convergence,
              fit$convergence$iter, fit$groups$n_groups, fit$IC$IC))
}

best_fit <- results[[which.min(sapply(results, function(r) r$IC))]]
cat(sprintf("\nSelected: lambda=%.4f, K=%d, IC=%.4f\n",
            best_fit$lambda, best_fit$K, best_fit$IC))

# CD test on the dynamically-augmented defactored residuals
M_dcce <- build_resid_matrix(model_dcce$i_index, model_dcce$t_index, best_fit$residuals)
cd_dcce <- compute_cd(M_dcce)
cat(sprintf("CD test (dynamic CCE augmentation): CD=%.2f, p=%.4g (%d pairs)\n",
            cd_dcce$CD, cd_dcce$pvalue, cd_dcce$n_pairs))

table_dcce <- data.frame(
  specification = "Dynamic CCE-augmented defactored estimator",
  countries = length(unique(model_dcce$i_index)),
  selected_lambda = round(best_fit$lambda, 4),
  groups_K = best_fit$K,
  information_criterion = round(best_fit$IC, 4),
  CD_statistic = round(cd_dcce$CD, 2),
  p_value = signif(cd_dcce$pvalue, 3)
)
write.csv(table_dcce, "output/table_dynamic_cce_check.csv", row.names = FALSE)

saveRDS(results, "output/pagfl_dynamic_cce_grid.rds")
cat("07_dynamic_cce_check.R complete\n\n")
