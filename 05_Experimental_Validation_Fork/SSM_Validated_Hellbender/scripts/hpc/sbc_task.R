root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
args <- parse_named_args()
task <- task_row(file.path(root, "hpc", "hellbender", "manifests", "sbc_tasks.csv"),
                 args$task_id)
settings <- validation_profile("sbc")
model <- task$model[[1]]
replicate <- as.integer(task$replicate)
seed <- as.integer(task$seed)
output <- file.path(validation_result_root(root), "sbc", model,
                    sprintf("replicate_%03d", replicate))
dir.create(output, recursive = TRUE, showWarnings = FALSE)

set.seed(seed)
truth <- draw_sbc_truth(model, "primary")
data <- simulate_validation_data(
  model, settings$subjects, settings$visits, truth,
  seed = seed + 1L
)
# No empirical standardization here: SBC must fit under exactly the same prior
# that generated the parameter draw.
analysis <- prepare_analysis_data(data, standardize = FALSE, prior_profile = "primary")
temporary <- tempfile(pattern = "ssmv2-sbc-")
dir.create(temporary)
on.exit(unlink(temporary, recursive = TRUE), add = TRUE)
fit <- fit_validation_model(model, analysis, settings, seed + 2L, temporary)
gate <- write_fit_diagnostics(fit, model, settings, output, scientific = TRUE)
ranks <- sbc_rank_rows(fit, model, analysis, truth)
ranks <- cbind(model = model, replicate = replicate, seed = seed, ranks)
atomic_write_csv(ranks, file.path(output, "sbc_ranks.csv"))
atomic_write_csv(data.frame(
  model = model, replicate = replicate, seed = seed,
  pass = gate$pass, failures = paste(gate$failures, collapse = ";")
), file.path(output, "fit_status.csv"))
if (replicate == 1L || !gate$pass) save_cmdstan_audit_files(fit, file.path(output, "cmdstan_audit"))
message("SBC task complete: ", model, "/", replicate, " pass=", gate$pass)
