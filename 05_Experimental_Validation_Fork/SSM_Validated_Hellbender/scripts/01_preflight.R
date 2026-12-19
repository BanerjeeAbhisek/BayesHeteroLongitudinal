root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
assert_validation_runtime(TRUE, root)

data_file <- file.path(root, "data", "derived", "analysis_data.rds")
if (!file.exists(data_file) || file.info(data_file)$size <= 0) {
  stop("Controlled analysis_data.rds is absent")
}
data <- readRDS(data_file)
assert_longitudinal_data(data)
analysis <- prepare_analysis_data(data, standardize = TRUE)
if (analysis$stan_data$N != 537L || analysis$stan_data$T != 5L) {
  warning("Controlled data dimensions differ from the recovered 537 x 5 analysis set")
}

message("Preflight passed")
message("R: ", R.version.string)
message("CmdStan: ", cmdstanr::cmdstan_version())
message("Data: ", analysis$stan_data$N, " subjects x ", analysis$stan_data$T, " visits")
