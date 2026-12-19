root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
args <- parse_named_args()
task <- task_row(file.path(root, "hpc", "hellbender", "manifests", "pilot_tasks.csv"),
                 args$task_id)
settings <- validation_profile("pilot")
model <- task$model[[1]]
scenario <- task$scenario[[1]]
replicate <- as.integer(task$replicate)
seed <- as.integer(task$seed)
output <- file.path(validation_result_root(root), "pilot", model, scenario,
                    sprintf("replicate_%03d", replicate))
dir.create(output, recursive = TRUE, showWarnings = FALSE)

truth <- validation_truth(model, scenario)
data <- simulate_validation_data(
  model, settings$subjects, settings$visits, truth, seed = seed
)
analysis <- prepare_analysis_data(data, standardize = TRUE)
temporary <- tempfile(pattern = "ssmv2-pilot-")
dir.create(temporary)
on.exit(unlink(temporary, recursive = TRUE), add = TRUE)
fit <- fit_validation_model(model, analysis, settings, seed + 1L, temporary)
gate <- write_fit_diagnostics(fit, model, settings, output, scientific = TRUE)
recovery <- summarize_recovery(fit, model, analysis, truth)
recovery <- cbind(
  model = model, scenario = scenario, replicate = replicate, seed = seed,
  recovery
)
atomic_write_csv(recovery, file.path(output, "recovery.csv"))
atomic_write_csv(data.frame(
  model = model, scenario = scenario, replicate = replicate, seed = seed,
  pass = gate$pass, failures = paste(gate$failures, collapse = ";")
), file.path(output, "fit_status.csv"))
if (replicate == 1L || !gate$pass) save_cmdstan_audit_files(fit, file.path(output, "cmdstan_audit"))
message("Pilot task complete: ", model, "/", scenario, "/", replicate,
        " pass=", gate$pass)
