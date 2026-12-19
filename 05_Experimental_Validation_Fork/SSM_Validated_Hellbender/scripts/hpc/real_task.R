root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
if (!file.exists(file.path(validation_result_root(root), "gates", "VALIDATION_PASS"))) {
  stop("VALIDATION_PASS is absent; real-data fitting is blocked")
}
args <- parse_named_args()
task <- task_row(file.path(root, "hpc", "hellbender", "manifests", "real_tasks.csv"),
                 args$task_id)
settings <- validation_profile("real")
model <- task$model[[1]]
prior_profile <- task$prior_profile[[1]]
seed <- as.integer(task$seed)
output <- file.path(validation_result_root(root), "real", model, prior_profile)
dir.create(output, recursive = TRUE, showWarnings = FALSE)

data <- readRDS(file.path(root, "data", "derived", "analysis_data.rds"))
analysis <- prepare_analysis_data(data, standardize = TRUE, prior_profile = prior_profile)
fit <- fit_validation_model(
  model, analysis, settings, seed,
  output_dir = file.path(output, "cmdstan_audit"), refresh = 100L
)
gate <- write_fit_diagnostics(fit, model, settings, output, scientific = TRUE)
atomic_write_csv(data.frame(
  model = model, prior_profile = prior_profile, seed = seed, pass = gate$pass,
  failures = paste(gate$failures, collapse = ";"),
  subjects = analysis$stan_data$N, visits = analysis$stan_data$T,
  chains = settings$chains, iter_warmup = settings$iter_warmup,
  iter_sampling = settings$iter_sampling
), file.path(output, "run_metadata.csv"))
if (!gate$pass) stop("Real-data sampler diagnostics failed for ", model)
write_real_outputs(fit, model, analysis, settings, output)
message("Real-data task complete: ", model, " / ", prior_profile)
