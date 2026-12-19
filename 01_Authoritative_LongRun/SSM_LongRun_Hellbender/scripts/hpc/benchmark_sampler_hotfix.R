file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."),
                      mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

benchmark_fit <- function(label, model, data, iterations, seed,
                          summary_burn = 0L, summary_draws = 0L) {
  message("Benchmarking ", label, " for ", iterations, " iterations")
  elapsed <- unname(system.time(
    fit <- fit_ssm_model(model, data, iterations, seed = seed)
  )["elapsed"])
  if (model_iteration_count(fit) != iterations || !all(is.finite(fit$beta))) {
    stop("Invalid fit returned for ", label)
  }
  summary_elapsed <- NA_real_
  if (summary_draws > 0L) {
    message("Benchmarking recovery summaries for ", label,
            " with ", summary_draws, " retained draws")
    summary_elapsed <- unname(system.time(
      simulation_accuracy_row(
        fit, data, model, burn = summary_burn,
        max_coverage_draws = summary_draws
      )
    )["elapsed"])
  }
  projected_fit <- elapsed / iterations * 10000 / 3600
  projected_summary <- if (is.finite(summary_elapsed)) {
    summary_elapsed / summary_draws * 8000 / 3600
  } else {
    NA_real_
  }
  data.frame(
    label = label,
    model = model,
    subjects = nrow(data$data),
    visits = ncol(data$data),
    benchmark_iterations = iterations,
    elapsed_seconds = elapsed,
    seconds_per_iteration = elapsed / iterations,
    projected_10000_iteration_hours = projected_fit,
    summary_benchmark_draws = summary_draws,
    summary_elapsed_seconds = summary_elapsed,
    projected_8000_draw_summary_hours = projected_summary,
    projected_total_hours = projected_fit + ifelse(is.na(projected_summary), 0, projected_summary),
    stringsAsFactors = FALSE
  )
}

accuracy_cases <- data.frame(
  model = c("m0", "m1", "m2", "m3"),
  data_seed = c(20561104L, 20571116L, 20581102L, 20591102L),
  stringsAsFactors = FALSE
)

rows <- lapply(seq_len(nrow(accuracy_cases)), function(index) {
  case <- accuracy_cases[index, ]
  data <- simulate_scenario(
    "D2", n_subjects = 100L, n_visits = 10L, seed = case$data_seed
  )
  benchmark_fit(
    paste0("accuracy_", case$model, "_D2"), case$model, data,
    iterations = 500L, seed = case$data_seed + 1L,
    summary_burn = 100L, summary_draws = 400L
  )
})

real_data <- readRDS(file.path(root, "data", "derived", "analysis_data.rds"))
assert_model_data(real_data)
rows[[length(rows) + 1L]] <- benchmark_fit(
  "real_m3_chain2", "m3", real_data, iterations = 1000L, seed = 20292102L
)

result <- do.call(rbind, rows)
output <- file.path(
  root, "results", "manuscript", "full", "benchmark_sampler_hotfix.csv"
)
dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
utils::write.csv(result, output, row.names = FALSE)
print(result, row.names = FALSE)

real_projection <- result$projected_10000_iteration_hours[
  result$label == "real_m3_chain2"
]
if (!length(real_projection) || !is.finite(real_projection) || real_projection >= 36) {
  stop("The repaired real M3 projection is not safely below the job limit")
}
if (any(result$elapsed_seconds[startsWith(result$label, "accuracy_")] >= 3600)) {
  stop("A repaired 500-iteration accuracy fit still exceeds one hour")
}
if (any(result$projected_total_hours[startsWith(result$label, "accuracy_")] >= 30)) {
  stop("A projected long-run accuracy task is too close to its 36-hour limit")
}
message("Sampler hotfix benchmark passed: ", output)
