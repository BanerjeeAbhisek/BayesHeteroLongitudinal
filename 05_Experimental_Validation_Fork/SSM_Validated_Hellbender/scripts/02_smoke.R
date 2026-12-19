root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
settings <- validation_profile("smoke")
output_root <- file.path(validation_result_root(root), "smoke")

for (model in validation_models) {
  message("Smoke fitting ", model)
  truth <- validation_truth(model, "easy")
  data <- simulate_validation_data(
    model, settings$subjects, settings$visits, truth,
    seed = 20260821L + match(model, validation_models)
  )
  analysis <- prepare_analysis_data(data, standardize = TRUE)
  output <- file.path(output_root, model)
  fit <- fit_validation_model(
    model, analysis, settings,
    seed = 20261821L + match(model, validation_models),
    output_dir = file.path(output, "cmdstan"), refresh = 25L
  )
  gate <- write_fit_diagnostics(fit, model, settings, output, scientific = FALSE)
  recovery <- summarize_recovery(fit, model, analysis, truth)
  atomic_write_csv(recovery, file.path(output, "recovery.csv"))
  message("Smoke execution complete for ", model,
          "; short-chain diagnostics pass=", gate$pass)
}
atomic_write_lines(
  c("SMOKE EXECUTION COMPLETE", "Short smoke chains are not scientific results."),
  file.path(output_root, "SMOKE_COMPLETE.txt")
)
