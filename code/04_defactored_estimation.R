# 04_defactored_estimation.R
# Builds the defactored (DF-PAGFL) variant of the data and estimates PAGFL on
# it over the same tuning-parameter grid as the standard estimator. Produces
# the "defactored estimator, full sample" row of Table 3 and the defactored
# row of Table 4 (CD test).
#
# DF-PAGFL extends Mehrabani's (2023) PAGFL by incorporating the common
# correlated effects (CCE) defactoring of Pesaran (2006): every variable is
# first replaced by its deviation from the cross-sectional mean in that year,
# removing the influence of any factor common to all countries (e.g. a global
# commodity-price shock), before PAGFL is applied exactly as in
# 03_main_estimation.R.
#
# Requires: 01_packages_data.R and 02_prelim_tests.R have been run.

source("code/01_packages_data.R")
source("code/02_prelim_tests.R")
dir.create("output", showWarnings = FALSE)

# ---- Build the defactored data ---------------------------------------------
vars_to_defactor <- c("log_TFP_Index", "log_water_stress_lag1", "irrigated_share_composite",
                       "fertilizer_kg_ha_arable", "log_gdp_pc", "rural_pop_pct")

defac <- panel_full[, c("country_iso3", "year", vars_to_defactor)]
defac <- defac[complete.cases(defac), ]
defac <- defac %>%
  group_by(year) %>%
  mutate(across(all_of(vars_to_defactor), ~ . - mean(., na.rm = TRUE), .names = "{.col}_df")) %>%
  ungroup()

# Report the share of variance in each variable attributable to the common
# (cross-sectional) component -- reported in Section 5.2 of the paper.
cat("=== Variance share removed by defactoring (common-factor strength) ===\n")
for (v in vars_to_defactor) {
  orig_var <- var(defac[[v]], na.rm = TRUE)
  df_var <- var(defac[[paste0(v, "_df")]], na.rm = TRUE)
  cat(sprintf("  %s: %.1f%% common component\n", v, 100 * (1 - df_var / orig_var)))
}

defac <- defac %>%
  mutate(
    log_stress_lag1_df_z = as.numeric(scale(log_water_stress_lag1_df)),
    irrig_share_df_z = as.numeric(scale(irrigated_share_composite_df)),
    fert_df_z = as.numeric(scale(fertilizer_kg_ha_arable_df)),
    log_gdppc_df_z = as.numeric(scale(log_gdp_pc_df)),
    rural_pct_df_z = as.numeric(scale(rural_pop_pct_df))
  )

model_df <- data.frame(
  y = defac$log_TFP_Index_df,
  log_stress_lag1_df_z = defac$log_stress_lag1_df_z,
  irrig_share_df_z = defac$irrig_share_df_z,
  fert_df_z = defac$fert_df_z,
  log_gdppc_df_z = defac$log_gdppc_df_z,
  rural_pct_df_z = defac$rural_pct_df_z,
  i_index = defac$country_iso3,
  t_index = defac$year
)
model_df <- model_df[complete.cases(model_df), ]
cat("\nDefactored, complete-case data:", nrow(model_df), "rows,",
    length(unique(model_df$i_index)), "countries\n\n")

# ---- Estimate DF-PAGFL over the tuning-parameter grid ----------------------
lambda_grid <- exp(log(10) * seq(log10(1e-3), log10(10), length.out = 12))
results <- vector("list", length(lambda_grid))

cat("=== DF-PAGFL estimation (defactored estimator, full sample) ===\n")
for (i in seq_along(lambda_grid)) {
  lam <- lambda_grid[i]
  fit <- pagfl(
    y ~ log_stress_lag1_df_z + irrig_share_df_z + fert_df_z + log_gdppc_df_z + rural_pct_df_z,
    data = model_df, index = c("i_index", "t_index"),
    lambda = lam, method = "PLS", min_group_frac = 0.05,
    max_iter = 100000, tol_convergence = 1e-8, parallel = FALSE, verbose = FALSE
  )
  results[[i]] <- list(
    lambda = lam, K = fit$groups$n_groups, IC = fit$IC$IC,
    converged = fit$convergence$convergence, iter = fit$convergence$iter,
    residuals = as.numeric(fit$residuals)
  )
  cat(sprintf("[%2d/%d] lambda=%.4f: conv=%s(%d), K=%d, IC=%.4f\n",
              i, length(lambda_grid), lam, fit$convergence$convergence,
              fit$convergence$iter, fit$groups$n_groups, fit$IC$IC))
}

ics <- sapply(results, function(r) r$IC)
best_i <- which.min(ics)
best_fit <- results[[best_i]]
cat(sprintf("\nSelected: lambda=%.4f, K=%d, IC=%.4f\n",
            best_fit$lambda, best_fit$K, best_fit$IC))

table3_defactored_row <- data.frame(
  specification = "Total factor productivity, defactored estimator, full sample",
  countries = length(unique(model_df$i_index)),
  selected_lambda = round(best_fit$lambda, 4),
  groups_K = best_fit$K,
  information_criterion = round(best_fit$IC, 4)
)
write.csv(table3_defactored_row, "output/table3_defactored_row.csv", row.names = FALSE)

# CD test on the defactored estimator's residuals (feeds Table 4)
M_defactored <- build_resid_matrix(model_df$i_index, model_df$t_index, best_fit$residuals)
cd_defactored <- compute_cd(M_defactored)
cat(sprintf("CD test (defactored estimator): CD=%.2f, p=%.4g (%d pairs)\n",
            cd_defactored$CD, cd_defactored$pvalue, cd_defactored$n_pairs))

table4_defactored_row <- data.frame(
  residuals_from = "Defactored estimator",
  CD_statistic = round(cd_defactored$CD, 2),
  p_value = signif(cd_defactored$pvalue, 3)
)
write.csv(table4_defactored_row, "output/table4_defactored_row.csv", row.names = FALSE)

saveRDS(results, "output/pagfl_defactored_grid_full.rds")
cat("04_defactored_estimation.R complete\n\n")
