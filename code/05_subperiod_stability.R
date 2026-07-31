# 05_subperiod_stability.R
# Re-estimates the standard PAGFL specification separately on two
# non-overlapping sub-periods, 1992-2006 and 2007-2021, to check whether the
# full-sample homogeneity finding is an artifact of pooling across a longer
# span rather than a stable feature of the data (Section 5.3 of the paper).
# Produces the two sub-period rows of Table 3.
#
# Requires: 01_packages_data.R and 02_prelim_tests.R have been run.

source("code/01_packages_data.R")
source("code/02_prelim_tests.R")
dir.create("output", showWarnings = FALSE)

# ---- Split into windows -----------------------------------------------------
panel_windows <- panel_full %>%
  mutate(period_window = case_when(
    year >= 1992 & year <= 2006 ~ "W1",
    year >= 2007 & year <= 2021 ~ "W2",
    TRUE ~ "other"
  ))

# Window 1 (1992-2006): six countries show no within-window variation in one
# or more regressors over this shorter span (their irrigated-share series is
# flat within 1992-2006 even though it varies over the full 1992-2021 sample)
# and are excluded from Window 1 only.
w1_exclude <- c("ARE", "CAF", "COD", "EGY", "OMN", "TKM")

# Window 2 (2007-2021): the 32 countries flagged with a stale (non-updating)
# water-stress series are excluded here, since the lack of within-period
# variation over this window would be mechanical rather than substantive
# (see Section 3.1 and 02_prelim_tests.R). A further five countries
# (Bahrain, Guyana, Mauritania, Namibia, Kuwait) show flat within-window
# variance specific to Window 2 and are excluded from Window 2 only.
w2_exclude_extra <- c("BHR", "GUY", "MRT", "NAM", "KWT")

w1_raw <- panel_windows %>% filter(period_window == "W1", !country_iso3 %in% w1_exclude)
w2_raw <- panel_windows %>% filter(period_window == "W2",
                                    !stale_water_stress_flag,
                                    !country_iso3 %in% w2_exclude_extra)

# ---- Standardize within each window separately -----------------------------
prep_window <- function(w) {
  df <- data.frame(
    y = w$log_TFP_Index,
    log_stress_lag1_z = as.numeric(scale(w$log_water_stress_lag1)),
    irrig_share_z = as.numeric(scale(w$irrigated_share_composite)),
    fert_z = as.numeric(scale(w$fertilizer_kg_ha_arable)),
    log_gdppc_z = as.numeric(scale(w$log_gdp_pc)),
    rural_pct_z = as.numeric(scale(w$rural_pop_pct)),
    i_index = w$country_iso3, t_index = w$year
  )
  df[complete.cases(df), ]
}
w1_data <- prep_window(w1_raw)
w2_data <- prep_window(w2_raw)

cat("Window 1 (1992-2006):", nrow(w1_data), "rows,",
    length(unique(w1_data$i_index)), "countries\n")
cat("Window 2 (2007-2021):", nrow(w2_data), "rows,",
    length(unique(w2_data$i_index)), "countries\n\n")

# ---- Estimate PAGFL on each window ------------------------------------------
lambda_grid <- exp(log(10) * seq(log10(1e-3), log10(10), length.out = 10))

run_grid <- function(data, tag) {
  results <- vector("list", length(lambda_grid))
  for (i in seq_along(lambda_grid)) {
    lam <- lambda_grid[i]
    fit <- pagfl(y ~ log_stress_lag1_z + irrig_share_z + fert_z + log_gdppc_z + rural_pct_z,
                 data = data, index = c("i_index", "t_index"), lambda = lam, method = "PLS",
                 min_group_frac = 0.05, max_iter = 100000, tol_convergence = 1e-8,
                 parallel = FALSE, verbose = FALSE)
    results[[i]] <- list(lambda = lam, K = fit$groups$n_groups, IC = fit$IC$IC,
                          converged = fit$convergence$convergence, iter = fit$convergence$iter)
    cat(sprintf("[%s %2d/%d] lambda=%.4f: conv=%s(%d) K=%d IC=%.4f\n",
                tag, i, length(lambda_grid), lam, fit$convergence$convergence,
                fit$convergence$iter, fit$groups$n_groups, fit$IC$IC))
  }
  results
}

cat("=== Window 1 (1992-2006) ===\n")
res_w1 <- run_grid(w1_data, "W1")
cat("\n=== Window 2 (2007-2021) ===\n")
res_w2 <- run_grid(w2_data, "W2")

pick_best <- function(res) res[[which.min(sapply(res, function(r) r$IC))]]
best_w1 <- pick_best(res_w1)
best_w2 <- pick_best(res_w2)

table3_windows <- data.frame(
  specification = c("Total factor productivity, standard estimator, 1992 to 2006",
                     "Total factor productivity, standard estimator, 2007 to 2021"),
  countries = c(length(unique(w1_data$i_index)), length(unique(w2_data$i_index))),
  selected_lambda = c(round(best_w1$lambda, 4), round(best_w2$lambda, 4)),
  groups_K = c(best_w1$K, best_w2$K),
  information_criterion = c(round(best_w1$IC, 4), round(best_w2$IC, 4))
)
write.csv(table3_windows, "output/table3_subperiod_rows.csv", row.names = FALSE)

saveRDS(res_w1, "output/pagfl_window1_grid.rds")
saveRDS(res_w2, "output/pagfl_window2_grid.rds")
cat("05_subperiod_stability.R complete\n\n")
