# 02_prelim_tests.R
# Cross-sectional dependence (CD) test helper functions (Pesaran 2021), and a
# summary of the sample-composition and data-quality flags reported in
# Section 3.1 (Data) and Table 5 (robustness to data-quality flags).
#
# Requires: 01_packages_data.R has been run (panel_full, model_std in scope).

source("code/01_packages_data.R")
dir.create("output", showWarnings = FALSE)

# ---- Pesaran (2021) CD test ------------------------------------------------
# Pesaran, M. H. (2021). General diagnostic tests for cross-sectional
# dependence in panels. Empirical Economics, 60(1), 13-50.
# NOTE: this is the 2021 published version. Do NOT cite the 2004 working
# paper version for this test.
#
# CD = sqrt(2T / (N(N-1))) * sum_{i<j} sqrt(T_ij) * rho_hat_ij
# where rho_hat_ij is the pairwise correlation of residuals between units
# i and j over their common overlap. Under H0 (cross-sectional independence),
# CD is asymptotically distributed as standard normal.
compute_cd <- function(resid_matrix) {
  N <- ncol(resid_matrix)
  rho_sum <- 0
  pair_count <- 0
  for (i in 1:(N - 1)) {
    for (j in (i + 1):N) {
      ri <- resid_matrix[, i]; rj <- resid_matrix[, j]
      ok <- !is.na(ri) & !is.na(rj)
      Tij <- sum(ok)
      if (Tij > 3) {
        rho <- cor(ri[ok], rj[ok])
        if (!is.na(rho)) {
          rho_sum <- rho_sum + sqrt(Tij) * rho
          pair_count <- pair_count + 1
        }
      }
    }
  }
  CD <- sqrt(2 / (N * (N - 1))) * rho_sum
  pval <- 2 * (1 - pnorm(abs(CD)))
  list(CD = CD, pvalue = pval, n_pairs = pair_count)
}

# Build a T x N residual matrix from long-format data plus a residual vector,
# as required by compute_cd().
build_resid_matrix <- function(i_index, t_index, resid) {
  units <- sort(unique(i_index)); times <- sort(unique(t_index))
  M <- matrix(NA, nrow = length(times), ncol = length(units),
              dimnames = list(as.character(times), as.character(units)))
  for (k in seq_along(resid)) {
    M[as.character(t_index[k]), as.character(i_index[k])] <- resid[k]
  }
  M
}

# ---- Sample composition summary (Section 3.1, Table 1 context) ------------
region_summary <- panel_full %>%
  filter(!duplicated(country_iso3)) %>%
  count(region, name = "n_countries")

income_summary <- panel_full %>%
  filter(!duplicated(country_iso3)) %>%
  count(income_level, name = "n_countries")

cat("=== Region composition ===\n"); print(region_summary)
cat("\n=== Income composition ===\n"); print(income_summary)

# ---- Data-quality flags (Table 5 inputs) -----------------------------------
# 32 countries with a water-stress series that stops updating after ~2006
# (survey-vintage limitation in the underlying WDI/AQUASTAT series). These
# countries are retained in the full-sample estimation but excluded from the
# second sub-period (2007-2021) window, where the lack of within-period
# variation would otherwise be mechanical rather than substantive.
stale_flag_summary <- panel_full %>%
  filter(!duplicated(country_iso3)) %>%
  count(stale_water_stress_flag, name = "n_countries")
cat("\n=== Stale water-stress flag summary ===\n"); print(stale_flag_summary)

write.csv(region_summary, "output/table_region_composition.csv", row.names = FALSE)
write.csv(income_summary, "output/table_income_composition.csv", row.names = FALSE)
write.csv(stale_flag_summary, "output/table_stale_flag_summary.csv", row.names = FALSE)

cat("02_prelim_tests.R complete\n\n")
