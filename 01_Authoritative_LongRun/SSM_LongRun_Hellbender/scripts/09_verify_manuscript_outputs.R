file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  profile = "smoke",
  output = ""
))
output <- if (nzchar(options$output)) {
  normalizePath(options$output, mustWork = TRUE)
} else {
  normalizePath(file.path(root, "results", "manuscript", options$profile), mustWork = TRUE)
}

manifest_file <- file.path(output, "figure_manifest.csv")
if (!file.exists(manifest_file)) stop("Figure manifest is missing: ", manifest_file)
manifest <- utils::read.csv(manifest_file, stringsAsFactors = FALSE)
stopifnot(nrow(manifest) == 18L)
stopifnot(identical(sort(unique(manifest$figure)), sprintf("Figure_%02d", seq_len(9L))))
stopifnot(all(file.exists(manifest$path)))
stopifnot(all(file.info(manifest$path)$size > 1000L))
current_md5 <- unname(tools::md5sum(manifest$path))
stopifnot(identical(current_md5, manifest$md5))

required_tables <- c(
  "simulation_accuracy_replicates.csv",
  "simulation_accuracy_summary.csv",
  "manuscript_simulation_tables.pdf",
  "sensitivity_estimates.csv",
  "posterior_predictive_differences.csv",
  "posterior_predictive_pvalues.csv",
  "real_data_preprocessing.csv"
)
table_paths <- file.path(output, "tables", required_tables)
stopifnot(all(file.exists(table_paths)))
stopifnot(all(file.info(table_paths)$size > 0L))

metadata <- readLines(file.path(output, "RUN_METADATA.txt"), warn = FALSE)
if (tolower(options$profile) == "smoke") {
  stopifnot(any(grepl("PROVISIONAL", metadata, fixed = TRUE)))
}
message("Verified all nine figures, both formats, checksums, metadata, and manuscript tables.")
