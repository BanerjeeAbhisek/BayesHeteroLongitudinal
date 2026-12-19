file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  input = file.path(root, "data", "raw", "anish.ced.cohort.0.csv"),
  output = file.path(root, "data", "derived", "analysis_data.rds")
))

data <- read_longitudinal_data(options$input)
dir.create(dirname(options$output), recursive = TRUE, showWarnings = FALSE)
saveRDS(data, options$output)
utils::write.csv(
  data_summary_frame(data),
  file.path(dirname(options$output), "preprocessing_summary.csv"),
  row.names = FALSE
)
message("Prepared ", nrow(data$data), " subjects x ", ncol(data$data), " visits")
message("Saved: ", normalizePath(options$output, mustWork = TRUE))
