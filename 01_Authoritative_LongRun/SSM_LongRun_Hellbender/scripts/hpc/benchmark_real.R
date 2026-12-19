file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  iterations = 10L,
  models = "m0,m1,m2,m3",
  seed = 20252101L,
  output = file.path(root, "results", "manuscript", "full", "benchmark_real_chains.csv")
))
if (options$iterations < 3L) stop("--iterations must be at least 3")

models <- csv_values(options$models)
unknown <- setdiff(models, available_models())
if (length(unknown)) stop("Unknown models: ", paste(unknown, collapse = ", "))
data_file <- file.path(root, "data", "derived", "analysis_data.rds")
if (!file.exists(data_file)) stop("Controlled data file missing: ", data_file)
data <- readRDS(data_file)
assert_model_data(data)

rows <- lapply(seq_along(models), function(index) {
  model <- models[index]
  seed <- as.integer(options$seed + index * 10000L)
  message("Benchmarking ", model, " for ", options$iterations, " iterations")
  started <- proc.time()[["elapsed"]]
  fit <- fit_ssm_model(model, data, options$iterations, seed = seed)
  elapsed <- proc.time()[["elapsed"]] - started
  data.frame(
    model = model,
    benchmark_iterations = options$iterations,
    elapsed_seconds = elapsed,
    seconds_per_iteration = elapsed / options$iterations,
    projected_10000_iteration_hours = elapsed / options$iterations * 10000 / 3600,
    requested_real_job_hours = 47.5,
    projected_fraction_of_request = elapsed / options$iterations * 10000 / (47.5 * 3600),
    seed = seed,
    subjects = nrow(data$data),
    visits = ncol(data$data),
    stringsAsFactors = FALSE
  )
})
result <- do.call(rbind, rows)
dir.create(dirname(options$output), recursive = TRUE, showWarnings = FALSE)
utils::write.csv(result, options$output, row.names = FALSE)
print(result, row.names = FALSE)
message("Benchmark written to ", normalizePath(options$output, mustWork = TRUE))
