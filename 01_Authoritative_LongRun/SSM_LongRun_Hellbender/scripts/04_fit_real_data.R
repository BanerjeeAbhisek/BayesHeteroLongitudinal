file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  models = "m0,m1,m2,m3",
  data = file.path(root, "data", "derived", "analysis_data.rds"),
  iterations = 10000L,
  burn = 2000L,
  chains = 4L,
  seed = 20250411L,
  overwrite = FALSE,
  output = file.path(root, "results", "real_data")
))
if (!file.exists(options$data)) {
  stop("Prepared data not found. Run Rscript scripts/01_prepare_data.R first.")
}
if (options$burn >= options$iterations) stop("burn must be smaller than iterations")
data <- readRDS(options$data)
assert_model_data(data)
models <- tolower(csv_values(options$models))
if (length(setdiff(models, available_models()))) stop("Unknown model in --models")

for (model_index in seq_along(models)) {
  model <- models[model_index]
  model_dir <- file.path(options$output, model)
  dir.create(model_dir, recursive = TRUE, showWarnings = FALSE)
  bundle_file <- file.path(model_dir, "chains.rds")
  if (file.exists(bundle_file) && !options$overwrite) {
    message("Skipping existing real-data fit for ", model)
    next
  }
  model_seed <- as.integer(options$seed + model_index * 10000L)
  message("Fitting ", model, " with ", options$chains, " chain(s) x ",
          options$iterations, " iterations")
  bundle <- fit_ssm_chains(model, data, options$iterations, options$chains, model_seed)
  saveRDS(bundle, bundle_file)
  write_analysis_outputs(bundle, data, model_dir, options$burn)
  utils::write.csv(
    data.frame(
      model = model,
      chains = options$chains,
      iterations = options$iterations,
      burn = options$burn,
      seeds = paste(attr(bundle, "seeds"), collapse = ","),
      analysis_subjects = nrow(data$data),
      visits = ncol(data$data)
    ),
    file.path(model_dir, "run_metadata.csv"),
    row.names = FALSE
  )
}
message("Real-data workflow complete.")
