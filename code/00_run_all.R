# 00_run_all.R
# Master replication script. Set the working directory to the repository
# root before running (the folder containing code/, data/, and output/).
rm(list = ls())
set.seed(20260718)

code_dir <- "code"
scripts <- c(
  "01_packages_data.R",
  "02_prelim_tests.R",
  "03_main_estimation.R",
  "04_defactored_estimation.R",
  "05_subperiod_stability.R",
  "06_cereal_yield_robustness.R",
  "07_dynamic_cce_check.R",
  "08_country_diagnostic.R",
  "09_levels_vs_logs.R"
)

for (s in scripts) {
  cat(sprintf("--- Running %-35s", s))
  t0 <- proc.time()["elapsed"]
  tryCatch(
    source(file.path(code_dir, s), echo = FALSE),
    error = function(e) cat("\n  *** ERROR:", conditionMessage(e), "\n")
  )
  cat(sprintf(" [%.1f s]\n", proc.time()["elapsed"] - t0))
}

cat("=== All scripts complete. Check output/ for results tables. ===\n")
