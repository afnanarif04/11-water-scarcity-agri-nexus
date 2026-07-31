# 03_main_estimation.R
# Main PAGFL (standard, non-defactored) estimation over a grid of tuning
# parameters, full sample, log(TFP) outcome. Produces the "standard
# estimator, full sample" row of Table 3 and the CD test result on its
# residuals reported in Table 4.
#
# Requires: 01_packages_data.R and 02_prelim_tests.R have been run
# (model_std, compute_cd, build_resid_matrix in scope).

source("code/01_packages_data.R")
source("code/02_prelim_tests.R")
dir.create("output", showWarnings = FALSE)

lambda_grid <- exp(log(10) * seq(log10(1e-3), log10(10), length.out = 12))
results <- vector("list", length(lambda_grid))

cat("=== Main PAGFL estimation (standard estimator, full sample) ===\n")
for (i in seq_along(lambda_grid)) {
  lam <- lambda_grid[i]
  fit <- pagfl(
    y ~ log_stress_lag1_z + irrig_share_z + fert_z + log_gdppc_z + rural_pct_z,
    data = model_std, index = c("i_index", "t_index"),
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

# Select the tuning parameter minimizing the information criterion
ics <- sapply(results, function(r) r$IC)
best_i <- which.min(ics)
best_fit <- results[[best_i]]
cat(sprintf("\nSelected: lambda=%.4f, K=%d, IC=%.4f\n",
            best_fit$lambda, best_fit$K, best_fit$IC))

table3_standard_row <- data.frame(
  specification = "Total factor productivity, standard estimator, full sample",
  countries = length(unique(model_std$i_index)),
  selected_lambda = round(best_fit$lambda, 4),
  groups_K = best_fit$K,
  information_criterion = round(best_fit$IC, 4)
)
write.csv(table3_standard_row, "output/table3_standard_row.csv", row.names = FALSE)

# CD test on the standard estimator's residuals (feeds Table 4)
M_standard <- build_resid_matrix(model_std$i_index, model_std$t_index, best_fit$residuals)
cd_standard <- compute_cd(M_standard)
cat(sprintf("CD test (standard estimator): CD=%.2f, p=%.4g (%d pairs)\n",
            cd_standard$CD, cd_standard$pvalue, cd_standard$n_pairs))

table4_standard_row <- data.frame(
  residuals_from = "Standard estimator",
  CD_statistic = round(cd_standard$CD, 2),
  p_value = signif(cd_standard$pvalue, 3)
)
write.csv(table4_standard_row, "output/table4_standard_row.csv", row.names = FALSE)

saveRDS(results, "output/pagfl_standard_grid_full.rds")
cat("03_main_estimation.R complete\n\n")
