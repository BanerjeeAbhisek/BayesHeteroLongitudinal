file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."),
                      mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)
source(file.path(root, "config", "manuscript.R"), local = environment())

profile <- "full"
manifest_dir <- file.path(root, "hpc", "hellbender", "manifests")
accuracy_manifest <- file.path(manifest_dir, "accuracy_tasks.csv")
real_manifest <- file.path(manifest_dir, "real_chain_tasks.csv")

missing_accuracy <- hpc_missing_task_ids(root, accuracy_manifest, "accuracy", profile)
missing_real <- hpc_missing_task_ids(root, real_manifest, "real", profile)
if (length(missing_accuracy) || length(missing_real)) {
  stop(
    "Long-run assembly blocked. Missing accuracy tasks: ",
    if (length(missing_accuracy)) paste(missing_accuracy, collapse = ",") else "NONE",
    "; missing real-data tasks: ",
    if (length(missing_real)) paste(missing_real, collapse = ",") else "NONE"
  )
}

output_dir <- file.path(root, "results", "manuscript", profile)
table_dir <- file.path(output_dir, "tables")
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)

accuracy_tasks <- utils::read.csv(accuracy_manifest, stringsAsFactors = FALSE)
accuracy_files <- vapply(seq_len(nrow(accuracy_tasks)), function(i) {
  hpc_expected_output(root, "accuracy", accuracy_tasks[i, , drop = FALSE], profile)
}, character(1))
accuracy_rows <- do.call(rbind, lapply(accuracy_files, function(file) {
  utils::read.csv(file, stringsAsFactors = FALSE, check.names = FALSE)
}))

cell_counts <- stats::aggregate(
  replicate ~ model + scenario, data = accuracy_rows, FUN = length
)
names(cell_counts)[3] <- "completed_replicates"
if (nrow(accuracy_rows) != 160L || nrow(cell_counts) != 16L ||
    any(cell_counts$completed_replicates != 10L)) {
  stop("Accuracy results do not contain exactly 10 replicates in all 16 cells")
}
if (any(accuracy_rows$iterations != 10000L) || any(accuracy_rows$burn != 2000L)) {
  stop("Accuracy result metadata do not match 10,000 iterations and 2,000 burn-in")
}

atomic_write_csv(accuracy_rows,
                 file.path(table_dir, "longrun_accuracy_replicates.csv"))
atomic_write_csv(summarize_accuracy_results(accuracy_rows),
                 file.path(table_dir, "longrun_accuracy_summary.csv"))
atomic_write_csv(cell_counts,
                 file.path(table_dir, "longrun_accuracy_cell_counts.csv"))

assemble_hpc_real_chains(root, profile)

models <- manuscript_profile(profile)$real_data$models
convergence_rows <- do.call(rbind, lapply(models, function(model) {
  file <- file.path(output_dir, "real_data", model, "rhat.csv")
  values <- utils::read.csv(file, stringsAsFactors = FALSE)
  data.frame(
    model = model,
    maximum_rhat = if (nrow(values)) max(values$rhat, na.rm = TRUE) else NA_real_,
    count_above_1_01 = sum(values$rhat > 1.01, na.rm = TRUE),
    count_above_1_10 = sum(values$rhat > 1.10, na.rm = TRUE),
    monitored_parameters = nrow(values),
    row.names = NULL
  )
}))
atomic_write_csv(convergence_rows,
                 file.path(table_dir, "longrun_real_convergence_summary.csv"))

metadata <- c(
  "SSM separate long-chain validation run",
  paste("assembled_utc=", format(Sys.time(), tz = "UTC", usetz = TRUE), sep = ""),
  "simulation_models=M0,M1,M2,M3",
  "simulation_scenarios=D0,D1,D2,D3",
  "simulation_replicates_per_cell=10",
  "simulation_total_fits=160",
  "simulation_subjects=100",
  "simulation_visits=10",
  "simulation_iterations=10000",
  "simulation_burn=2000",
  "simulation_retained_draws=8000",
  "simulation_chains_per_dataset=1",
  "real_models=M0,M1,M2,M3",
  "real_chains_per_model=4",
  "real_iterations_per_chain=10000",
  "real_burn_per_chain=2000",
  "real_retained_draws_per_chain=8000",
  "real_subjects=537",
  "real_visits=5",
  "warning=Simulation fits use one chain per independently generated dataset; R-hat is therefore unavailable for individual simulation fits.",
  "warning=Iteration count alone does not establish convergence; inspect real-data R-hat and diagnostic PDFs before interpretation."
)
writeLines(metadata, file.path(output_dir, "LONGRUN_RUN_METADATA.txt"))

message("Long-run assembly complete: ", output_dir)
