file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root, compile_cpp = TRUE)

options <- parse_cli(list(
  profile = "smoke",
  output = "",
  seed = 20250101L,
  overwrite = FALSE
))
output <- if (nzchar(options$output)) options$output else NULL

run_manuscript_pipeline(
  project_root = root,
  profile = options$profile,
  output_dir = output,
  seed = options$seed,
  overwrite = options$overwrite
)
