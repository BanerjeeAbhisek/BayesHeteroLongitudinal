file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(stage = "accuracy", profile = "full", output = ""))
manifest <- file.path(
  root, "hpc", "hellbender", "manifests",
  switch(options$stage,
         accuracy = "accuracy_tasks.csv",
         sensitivity = "sensitivity_tasks.csv",
         real = "real_chain_tasks.csv",
         stop("--stage must be accuracy, sensitivity, or real"))
)
missing <- hpc_missing_task_ids(root, manifest, options$stage, options$profile)
line <- paste(missing, collapse = ",")
cat(options$stage, ": ", if (nzchar(line)) line else "NONE", "\n", sep = "")
if (nzchar(options$output)) {
  dir.create(dirname(options$output), recursive = TRUE, showWarnings = FALSE)
  writeLines(line, options$output)
}
