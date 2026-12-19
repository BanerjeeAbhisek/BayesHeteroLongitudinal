file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  models = "m0,m1,m2,m3",
  scenarios = "D0,D1,D2,D3",
  replicates = 100L,
  subjects = 100L,
  visits = 10L,
  iterations = 500L,
  burn = 100L,
  seed = 20250101L,
  save_draws = FALSE,
  overwrite = FALSE,
  output = file.path(root, "results", "simulations")
))

models <- tolower(csv_values(options$models))
scenarios <- toupper(csv_values(options$scenarios))
if (length(setdiff(models, available_models()))) stop("Unknown model in --models")
if (length(setdiff(scenarios, paste0("D", 0:3)))) stop("Unknown scenario in --scenarios")
if (options$burn >= options$iterations) stop("burn must be smaller than iterations")
if (options$replicates < 1L) stop("replicates must be positive")

dir.create(options$output, recursive = TRUE, showWarnings = FALSE)
new_files <- character()
failures <- character()

for (scenario_index in seq_along(scenarios)) {
  scenario <- scenarios[scenario_index]
  for (model_index in seq_along(models)) {
    model <- models[model_index]
    cell_dir <- file.path(options$output, model, scenario)
    dir.create(cell_dir, recursive = TRUE, showWarnings = FALSE)
    for (replicate in seq_len(options$replicates)) {
      replicate_seed <- as.integer(options$seed + scenario_index * 100000L +
                                     model_index * 10000L + replicate)
      result_file <- file.path(cell_dir, sprintf("replicate_%04d.csv", replicate))
      draw_file <- file.path(cell_dir, sprintf("replicate_%04d.rds", replicate))
      if (file.exists(result_file) && !options$overwrite) {
        message("Skipping existing ", model, "/", scenario, " replicate ", replicate)
        next
      }
      message("Running ", model, "/", scenario, " replicate ", replicate,
              " (seed ", replicate_seed, ")")
      outcome <- tryCatch({
        simulated <- simulate_scenario(
          scenario,
          n_subjects = options$subjects,
          n_visits = options$visits,
          seed = replicate_seed
        )
        fit <- fit_ssm_model(model, simulated, options$iterations, seed = replicate_seed + 1L)
        summary <- summarize_fit(fit, simulated, options$burn, simulated$truth$beta)
        metric_values <- stats::setNames(summary$metrics$value, summary$metrics$metric)
        row <- data.frame(
          model = model,
          scenario = scenario,
          replicate = replicate,
          seed = replicate_seed,
          subjects = options$subjects,
          visits = options$visits,
          iterations = options$iterations,
          burn = options$burn,
          elapsed_seconds = attr(fit, "elapsed_seconds"),
          outcome_msd = metric_values[["outcome_msd"]],
          beta_msd = metric_values[["beta_msd"]],
          beta_msrd = metric_values[["beta_msrd"]],
          covariance_msd = metric_values[["covariance_msd"]],
          covariance_msrd = metric_values[["covariance_msrd"]]
        )
        utils::write.csv(row, result_file, row.names = FALSE)
        if (options$save_draws) saveRDS(fit, draw_file)
        result_file
      }, error = function(error) {
        failure_file <- file.path(cell_dir, sprintf("replicate_%04d.error.txt", replicate))
        writeLines(conditionMessage(error), failure_file)
        failures <<- c(failures, paste(model, scenario, replicate, conditionMessage(error), sep = ": "))
        NA_character_
      })
      if (!is.na(outcome)) new_files <- c(new_files, outcome)
    }
  }
}

result_files <- list.files(options$output, pattern = "^replicate_[0-9]+[.]csv$",
                           recursive = TRUE, full.names = TRUE)
if (!length(result_files)) stop("No successful simulation results were produced")
results <- do.call(rbind, lapply(result_files, utils::read.csv, stringsAsFactors = FALSE))
results <- results[order(results$model, results$scenario, results$replicate), ]
utils::write.csv(results, file.path(options$output, "simulation_results.csv"), row.names = FALSE)

groups <- split(results, interaction(results$model, results$scenario, drop = TRUE))
summary_rows <- lapply(groups, function(x) {
  numeric_metrics <- c("outcome_msd", "beta_msd", "beta_msrd", "covariance_msd", "covariance_msrd")
  row <- data.frame(model = x$model[1], scenario = x$scenario[1], replicates = nrow(x))
  for (name in numeric_metrics) {
    row[[paste0(name, "_mean")]] <- mean(x[[name]])
    row[[paste0(name, "_sd")]] <- stats::sd(x[[name]])
  }
  row
})
simulation_summary <- do.call(rbind, summary_rows)
utils::write.csv(simulation_summary, file.path(options$output, "simulation_summary.csv"), row.names = FALSE)
message("Combined ", nrow(results), " successful replicate results.")
if (length(failures)) {
  stop(length(failures), " replicate(s) failed. See *.error.txt files. First failure: ", failures[1])
}
