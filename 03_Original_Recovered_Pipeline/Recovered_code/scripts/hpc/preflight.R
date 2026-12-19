file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

required <- c("MASS", "GIGrvg", "invgamma", "mvtnorm", "nlme", "Rcpp",
              "RcppArmadillo", "BH", "RcppProgress", "gridExtra")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Missing R packages: ", paste(missing, collapse = ", "))

data_file <- file.path(root, "data", "derived", "analysis_data.rds")
if (!file.exists(data_file)) stop("Controlled data file missing: ", data_file)
data <- readRDS(data_file)
assert_model_data(data)
stopifnot(identical(dim(data$data), c(537L, 5L)))

manifest_dir <- file.path(root, "hpc", "hellbender", "manifests")
expected <- c(accuracy_tasks.csv = 1600L, sensitivity_tasks.csv = 60L,
              real_chain_tasks.csv = 16L)
for (name in names(expected)) {
  file <- file.path(manifest_dir, name)
  if (!file.exists(file)) stop("Manifest missing: ", file)
  rows <- utils::read.csv(file, stringsAsFactors = FALSE)
  if (nrow(rows) != expected[[name]]) stop(name, " has an unexpected row count")
  if (!identical(as.integer(rows$task_id), seq_len(nrow(rows)))) {
    stop(name, " task IDs are not consecutive")
  }
}

r_files <- list.files(root, pattern = "[.]R$", recursive = TRUE, full.names = TRUE)
for (file in r_files) parse(file = file)
message("Hellbender preflight passed: packages, controlled data, manifests, and R syntax.")
