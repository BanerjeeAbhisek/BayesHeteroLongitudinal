file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  profile = "full",
  seed = 20250101L,
  output = ""
))

manifest_dir <- file.path(root, "hpc", "hellbender", "manifests")
stages <- list(
  accuracy = "accuracy_tasks.csv",
  sensitivity = "sensitivity_tasks.csv",
  real = "real_chain_tasks.csv"
)
for (stage in names(stages)) {
  missing <- hpc_missing_task_ids(
    root, file.path(manifest_dir, stages[[stage]]), stage, options$profile
  )
  if (length(missing)) {
    stop(stage, " has ", length(missing), " incomplete task(s): ",
         paste(utils::head(missing, 20L), collapse = ","))
  }
}

assemble_hpc_real_chains(root, options$profile)
output <- if (nzchar(options$output)) options$output else NULL
run_manuscript_pipeline(
  project_root = root,
  profile = options$profile,
  output_dir = output,
  seed = options$seed,
  overwrite = FALSE
)
