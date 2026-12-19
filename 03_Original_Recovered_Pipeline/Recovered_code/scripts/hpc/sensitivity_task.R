file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root, compile_cpp = TRUE)

options <- parse_cli(list(
  task_id = as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID", "0")),
  profile = "full",
  manifest = file.path(root, "hpc", "hellbender", "manifests", "sensitivity_tasks.csv"),
  overwrite = FALSE
))
task <- read_hpc_task(options$manifest, options$task_id)
run_hpc_sensitivity_task(root, task, options$profile, options$overwrite)
