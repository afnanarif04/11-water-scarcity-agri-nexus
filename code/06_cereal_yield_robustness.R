# 06_cereal_yield_robustness.R
# Robustness check: re-estimates the standard PAGFL specification using
# cereal yield instead of agricultural total factor productivity as the
# outcome, on the expanded sample of countries with available yield data
# (Section 5.4 of the paper). Produces the "cereal yield" row of Table 3.
#
# Requires: 01_packages_data.R has been run (panel_full in scope).

source("code/01_packages_data.R")
dir.create("output", showWarnings = FALSE)

# ---- Build the yield-model data --------------------------------------------
yield_vars <- c("country_iso3", "year", "log_cereal_yield", "log_water_stress_lag1",
                 "irrigated_share_composite", "fertilizer_kg_ha_arable", "log_gdp_pc",
                 "rural_pop_pct")
yield_data <- panel_full[, yield_vars]
yield_data <- yield_data[yield_data$year >= 1992 & yield_data$year <= 2021, ]
yield_data <- yield_data[complete.cases(yield_data), ]

cat("Yield-model complete cases:", nrow(yield_data), "rows,",
    length(unique(yield_data$country_iso3)), "countries\n")

model_yield <- data.frame(
  y = yield_data$log_cereal_yield,
  log_stress_lag1_z = as.numeric(scale(yield_data$log_water_stress_lag1)),
  irrig_share_z = as.numeric(scale(yield_data$irrigated_share_composite)),
  fert_z = as.numeric(scale(yield_data$fertilizer_kg_ha_arable)),
  log_gdppc_z = as.numeric(scale(yield_data$log_gdp_pc)),
  rural_pct_z = as.numeric(scale(yield_data$rural_pop_pct)),
  i_index = yield_data$country_iso3,
  t_index = yield_data$year
)

# Drop any country with near-zero within-country variance in any regressor
# (the same conditioning issue documented in 01_packages_data.R can recur
# on this expanded, differently-composed sample).
within_check <- model_yield %>%
  group_by(i_index) %>%
  summarise(across(c(log_stress_lag1_z, irrig_share_z, fert_z, log_gdppc_z, rural_pct_z), var),
            n = n(), .groups = "drop")
zero_var_countries <- within_check %>% filter(if_any(2:6, ~ . < 1e-8)) %>% pull(i_index)
if (length(zero_var_countries) > 0) {
  cat("Excluding", length(zero_var_countries), "near-zero-variance countries:",
      paste(zero_var_countries, collapse = ", "), "\n")
}
model_yield <- model_yield %>% filter(!i_index %in% zero_var_countries)
cat("Final yield-model data:", nrow(model_yield), "rows,",
    length(unique(model_yield$i_index)), "countries\n\n")

# ---- Estimate PAGFL on the yield outcome -----------------------------------
lambda_grid <- exp(log(10) * seq(log10(1e-3), log10(10), length.out = 12))
results <- vector("list", length(lambda_grid))

cat("=== Cereal yield robustness estimation ===\n")
for (i in seq_along(lambda_grid)) {
  lam <- lambda_grid[i]
  fit <- pagfl(y ~ log_stress_lag1_z + irrig_share_z + fert_z + log_gdppc_z + rural_pct_z,
               data = model_yield, index = c("i_index", "t_index"), lambda = lam, method = "PLS",
               min_group_frac = 0.05, max_iter = 100000, tol_convergence = 1e-8,
               parallel = FALSE, verbose = FALSE)
  results[[i]] <- list(lambda = lam, K = fit$groups$n_groups, IC = fit$IC$IC,
                        converged = fit$convergence$convergence, iter = fit$convergence$iter)
  cat(sprintf("[%2d/%d] lambda=%.4f: conv=%s(%d) K=%d IC=%.4f\n",
              i, length(lambda_grid), lam, fit$convergence$convergence,
              fit$convergence$iter, fit$groups$n_groups, fit$IC$IC))
}

best_fit <- results[[which.min(sapply(results, function(r) r$IC))]]
cat(sprintf("\nSelected: lambda=%.4f, K=%d, IC=%.4f\n",
            best_fit$lambda, best_fit$K, best_fit$IC))

table3_yield_row <- data.frame(
  specification = "Cereal yield, standard estimator, full sample",
  countries = length(unique(model_yield$i_index)),
  selected_lambda = round(best_fit$lambda, 4),
  groups_K = best_fit$K,
  information_criterion = round(best_fit$IC, 4)
)
write.csv(table3_yield_row, "output/table3_yield_row.csv", row.names = FALSE)

saveRDS(results, "output/pagfl_yield_grid.rds")
cat("06_cereal_yield_robustness.R complete\n\n")
