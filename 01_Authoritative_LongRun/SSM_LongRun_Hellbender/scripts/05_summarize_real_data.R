file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  models = "m0,m1,m2,m3",
  data = file.path(root, "data", "derived", "analysis_data.rds"),
  burn = 2000L,
  output = file.path(root, "results", "real_data")
))
data <- readRDS(options$data)
for (model in tolower(csv_values(options$models))) {
  model_dir <- file.path(options$output, model)
  bundle_file <- file.path(model_dir, "chains.rds")
  if (!file.exists(bundle_file)) {
    warning("No chain bundle for ", model)
    next
  }
  bundle <- readRDS(bundle_file)
  write_analysis_outputs(bundle, data, model_dir, options$burn)
  message("Updated summaries for ", model)
}
