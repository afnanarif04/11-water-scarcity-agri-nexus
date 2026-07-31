# 09_levels_vs_logs.R
# Robustness check: re-estimates PAGFL with total factor productivity and
# lagged water stress entered in levels rather than logarithms, with all
# variables (including the outcome) standardized before estimation, to test
# whether the logarithmic transformation is responsible for the paper's
# central homogeneity finding (Section 5.9 of the paper).
#
# Requires: 01_packages_data.R has been run (panel_full in scope).

source("code/01_packages_data.R")
dir.create("output", showWarnings = FALSE)

levels_vars <- c("country_iso3", "year", "TFP_Index", "water_stress_pct_lag1",
                  "irrigated_share_composite", "fertilizer_kg_ha_arable",
                  "gdp_pc_constant2015usd", "rural_pop_pct")
levels_data <- panel_full[, levels_vars]
levels_data <- levels_data[complete.cases(levels_data), ]
cat("Levels data:", nrow(levels_data), "rows,",
    length(unique(levels_data$country_iso3)), "countries\n")

# The outcome itself must be standardized here, not only the regressors:
# TFP_Index ranges from roughly 29 to 241 (SD approximately 20) across the
# sample, an order of magnitude that would otherwise dominate the fused-lasso
# penalty regardless of any genuine grouping in the underlying relationship.
model_levels <- data.frame(
  y = as.numeric(scale(levels_data$TFP_Index)),
  stress_lag1_z = as.numeric(scale(levels_data$water_stress_pct_lag1)),
  irrig_share_z = as.numeric(scale(levels_data$irrigated_share_composite)),
  fert_z = as.numeric(scale(levels_data$fertilizer_kg_ha_arable)),
  gdppc_z = as.numeric(scale(levels_data$gdp_pc_constant2015usd)),
  rural_pct_z = as.numeric(scale(levels_data$rural_pop_pct)),
  i_index = levels_data$country_iso3,
  t_index = levels_data$year
)

within_check <- model_levels %>%
  group_by(i_index) %>%
  summarise(across(c(stress_lag1_z, irrig_share_z, fert_z, gdppc_z, rural_pct_z), var),
            n = n(), .groups = "drop")
zero_var <- within_check %>% filter(if_any(2:6, ~ . < 1e-8)) %>% pull(i_index)
model_clean <- model_levels %>% filter(!i_index %in% zero_var)
cat("Final levels-model data:", nrow(model_clean), "rows,",
    length(unique(model_clean$i_index)), "countries\n\n")

# ---- Estimate PAGFL on the levels specification ----------------------------
# NOTE: this specification is markedly slower to converge and more resistant
# to fusion than the logarithmic specification (see 03_main_estimation.R);
# a wider and higher-reaching lambda grid is used here for that reason.
lambda_grid <- exp(log(10) * seq(log10(0.05), log10(10), length.out = 8))
results <- vector("list", length(lambda_grid))

cat("=== Levels-specification PAGFL estimation ===\n")
for (i in seq_along(lambda_grid)) {
  lam <- lambda_grid[i]
  fit <- pagfl(y ~ stress_lag1_z + irrig_share_z + fert_z + gdppc_z + rural_pct_z,
               data = model_clean, index = c("i_index", "t_index"), lambda = lam, method = "PLS",
               min_group_frac = 0.05, max_iter = 100000, tol_convergence = 1e-8,
               parallel = FALSE, verbose = FALSE)
  results[[i]] <- list(lambda = lam, K = fit$groups$n_groups, IC = fit$IC$IC,
                        converged = fit$convergence$convergence, iter = fit$convergence$iter)
  cat(sprintf("[%2d/%d] lambda=%.4f: conv=%s(%d) K=%d IC=%.4f\n",
              i, length(lambda_grid), lam, fit$convergence$convergence,
              fit$convergence$iter, fit$groups$n_groups, fit$IC$IC))
}

table_levels <- data.frame(
  lambda = sapply(results, function(r) round(r$lambda, 4)),
  groups_K = sapply(results, function(r) r$K),
  information_criterion = sapply(results, function(r) round(r$IC, 4)),
  converged = sapply(results, function(r) r$converged)
)
write.csv(table_levels, "output/table_levels_vs_logs.csv", row.names = FALSE)

saveRDS(results, "output/pagfl_levels_grid.rds")
cat("09_levels_vs_logs.R complete\n\n")
