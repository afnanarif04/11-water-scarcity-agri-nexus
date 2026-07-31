# 08_country_diagnostic.R
# For each country, computes the average pairwise residual correlation with
# every other country in the sample, using the standard (non-defactored)
# estimator's residuals. Diagnoses whether the cross-sectional dependence
# documented in Table 4 is concentrated in a specific subset of countries or
# diffused broadly across the panel (Section 5.7 of the paper; Table 7).
#
# Requires: 01_packages_data.R, 02_prelim_tests.R, and 03_main_estimation.R
# have been run (the standard estimator's fitted residuals are re-estimated
# here at a single representative lambda for the diagnostic, matching the
# specification in 03_main_estimation.R).

source("code/01_packages_data.R")
source("code/02_prelim_tests.R")
dir.create("output", showWarnings = FALSE)

fit_raw <- pagfl(y ~ log_stress_lag1_z + irrig_share_z + fert_z + log_gdppc_z + rural_pct_z,
                  data = model_std, index = c("i_index", "t_index"), lambda = 2.0, method = "PLS",
                  max_iter = 50000, tol_convergence = 1e-6, parallel = FALSE, verbose = FALSE)

M_raw <- build_resid_matrix(model_std$i_index, model_std$t_index, as.numeric(fit_raw$residuals))
N <- ncol(M_raw)
countries <- colnames(M_raw)

avg_corr <- numeric(N)
for (i in 1:N) {
  corrs <- c()
  for (j in 1:N) {
    if (i != j) {
      ri <- M_raw[, i]; rj <- M_raw[, j]
      ok <- !is.na(ri) & !is.na(rj)
      if (sum(ok) > 3) {
        r <- cor(ri[ok], rj[ok])
        if (!is.na(r)) corrs <- c(corrs, r)
      }
    }
  }
  avg_corr[i] <- if (length(corrs) > 0) mean(corrs) else NA
}

result_df <- data.frame(country_iso3 = countries, avg_pairwise_corr = avg_corr)
result_df <- result_df[order(-result_df$avg_pairwise_corr), ]

cat("=== Top 10 countries by average pairwise residual correlation ===\n")
print(head(result_df, 10))
cat("\n=== Bottom 10 countries ===\n")
print(tail(result_df, 10))
cat("\n=== Distribution summary ===\n")
print(summary(result_df$avg_pairwise_corr))

write.csv(result_df, "output/table7_country_residual_correlation.csv", row.names = FALSE)
cat("08_country_diagnostic.R complete\n\n")
