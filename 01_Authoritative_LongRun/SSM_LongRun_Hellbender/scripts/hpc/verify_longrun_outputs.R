file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."),
                      mustWork = TRUE)
output_dir <- file.path(root, "results", "manuscript", "full")
table_dir <- file.path(output_dir, "tables")

required_tables <- c(
  "longrun_accuracy_replicates.csv",
  "longrun_accuracy_summary.csv",
  "longrun_accuracy_cell_counts.csv",
  "longrun_real_convergence_summary.csv"
)
required <- c(file.path(table_dir, required_tables),
              file.path(output_dir, "LONGRUN_RUN_METADATA.txt"))
missing <- required[!file.exists(required) | file.info(required)$size <= 0]
if (length(missing)) stop("Missing or empty final output: ", paste(missing, collapse = ", "))

accuracy <- utils::read.csv(file.path(table_dir, "longrun_accuracy_replicates.csv"),
                            stringsAsFactors = FALSE, check.names = FALSE)
stopifnot(
  nrow(accuracy) == 160L,
  length(unique(accuracy$model)) == 4L,
  length(unique(accuracy$scenario)) == 4L,
  all(accuracy$iterations == 10000L),
  all(accuracy$burn == 2000L)
)
counts <- table(accuracy$model, accuracy$scenario)
if (!all(counts == 10L)) stop("Not every model/scenario cell has 10 replicates")

for (model in paste0("m", 0:3)) {
  model_dir <- file.path(output_dir, "real_data", model)
  model_files <- c(
    "chains.rds", "coefficients.csv", "hyperparameters.csv", "fit_metrics.csv",
    "rhat.csv", "diagnostics.pdf", "fitted_mean.csv", "run_metadata.csv"
  )
  paths <- file.path(model_dir, model_files)
  if (any(!file.exists(paths) | file.info(paths)$size <= 0)) {
    stop("Incomplete real-data output for ", model)
  }
  run <- utils::read.csv(file.path(model_dir, "run_metadata.csv"),
                         stringsAsFactors = FALSE)
  stopifnot(run$chains == 4L, run$iterations == 10000L, run$burn == 2000L,
            run$analysis_subjects == 537L, run$visits == 5L)
}

files <- c(required, unlist(lapply(paste0("m", 0:3), function(model) {
  file.path(output_dir, "real_data", model,
            c("coefficients.csv", "hyperparameters.csv", "fit_metrics.csv",
              "rhat.csv", "diagnostics.pdf", "run_metadata.csv"))
})))
manifest <- data.frame(
  path = normalizePath(files, mustWork = TRUE),
  bytes = as.numeric(file.info(files)$size),
  md5 = unname(tools::md5sum(files)),
  row.names = NULL
)
utils::write.csv(manifest, file.path(output_dir, "LONGRUN_OUTPUT_MANIFEST.csv"),
                 row.names = FALSE)
writeLines(
  c("status=COMPLETE", paste0("verified_utc=", format(Sys.time(), tz = "UTC", usetz = TRUE))),
  file.path(output_dir, "LONGRUN_COMPLETE.txt")
)
message("Verified 160 long-chain simulation fits and 16 real-data chains.")

