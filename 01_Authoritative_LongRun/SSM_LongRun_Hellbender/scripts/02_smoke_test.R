file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(models = "m0,m1,m2,m3", iterations = 4L, seed = 101L))
models <- csv_values(options$models)
unknown <- setdiff(models, available_models())
if (length(unknown)) stop("Unknown models: ", paste(unknown, collapse = ", "))

data <- simulate_scenario("D0", n_subjects = 8, n_visits = 4, seed = options$seed)
for (i in seq_along(models)) {
  model <- models[i]
  message("Smoke testing ", model, "...")
  fit <- fit_ssm_model(model, data, options$iterations, seed = options$seed + i)
  stopifnot(model_iteration_count(fit) == options$iterations)
  stopifnot(all(is.finite(fit$beta)))
  summary <- summarize_fit(fit, data, burn = 1L, true_beta = data$truth$beta)
  stopifnot(all(is.finite(summary$coefficients$mean)))
  message("  passed in ", round(attr(fit, "elapsed_seconds"), 3), " seconds")
}
message("All requested model smoke tests passed.")
