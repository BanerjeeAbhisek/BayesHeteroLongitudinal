root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)

required <- c(
  "stan/gaussian_ar1.stan", "stan/robust_ar1.stan",
  "hpc/hellbender/submit_setup.sh", "hpc/hellbender/submit_smoke.sh",
  "hpc/hellbender/submit_validation.sh", "hpc/hellbender/submit_real.sh"
)
stopifnot(all(file.exists(file.path(root, required))))

for (model in validation_models) {
  truth <- validation_truth(model, "easy")
  data <- simulate_validation_data(model, 20, 5, truth, seed = 100 + match(model, validation_models))
  assert_longitudinal_data(data)
  analysis <- prepare_analysis_data(data, standardize = TRUE)
  truth_std <- truth_to_standardized(truth, analysis$transform)
  fake <- as.data.frame(matrix(nrow = 1, ncol = 0))
  for (j in seq_along(truth_std$beta)) fake[[paste0("beta[", j, "]")]] <- truth_std$beta[j]
  fake$tau_b <- truth_std$tau_b
  fake$sigma_ar <- truth_std$sigma_ar
  fake$rho <- truth_std$rho
  if (model == "robust_ar1") fake$nu <- truth_std$nu
  raw <- unstandardize_draws(fake, analysis$transform)
  stopifnot(max(abs(as.numeric(raw[1, paste0("beta[", seq_along(truth$beta), "]")]) - truth$beta)) < 1e-8)
  stopifnot(abs(raw$tau_b - truth$tau_b) < 1e-8)
  stopifnot(abs(raw$sigma_ar - truth$sigma_ar) < 1e-8)
}

set.seed(818)
for (model in validation_models) {
  sbc_truth <- draw_sbc_truth(model)
  stopifnot(abs(sbc_truth$rho) < validation_rho_bound)
}

parameter <- data.frame(
  variable = "beta[1]", rhat = 1.001, ess_bulk = 1000,
  ess_tail = 900, mcse_fraction = 0.01
)
sampler <- data.frame(chain = 1:4, divergences = 0, treedepth_hits = 0, ebfmi = 0.8)
stopifnot(evaluate_fit_gate(parameter, sampler)$pass)

controlled_path <- file.path(root, "data", "derived", "analysis_data.rds")
if (file.exists(controlled_path)) {
  controlled <- readRDS(controlled_path)
  assert_longitudinal_data(controlled)
  stopifnot(nrow(controlled$data) == 537L, ncol(controlled$data) == 5L)
} else {
  message("Controlled real data not present; skipping controlled-data checks.")
}

active_files <- c(
  list.files(file.path(root, "R"), pattern = "[.]R$", full.names = TRUE),
  list.files(file.path(root, "scripts"), pattern = "[.]R$", recursive = TRUE, full.names = TRUE),
  list.files(file.path(root, "hpc"), pattern = "[.](sh|sbatch)$", recursive = TRUE,
             full.names = TRUE)
)
active_text <- unlist(lapply(active_files, readLines, warn = FALSE))
stopifnot(!any(grepl("source.+Recovered_code", active_text)))

message("All local structural and transformation tests passed.")
