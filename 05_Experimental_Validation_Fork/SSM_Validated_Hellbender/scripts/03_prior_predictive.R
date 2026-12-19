root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
data <- readRDS(file.path(root, "data", "derived", "analysis_data.rds"))
output <- file.path(validation_result_root(root), "prior_predictive")
for (prior_profile in real_prior_profiles) {
  analysis <- prepare_analysis_data(data, standardize = TRUE, prior_profile = prior_profile)
  for (model in validation_models) {
    message("Prior predictive: ", model, " / ", prior_profile)
    result <- prior_predictive_check(
      model, analysis, prior_profile, prior_predictive_draws,
      seed = 20260821L + 100L * match(prior_profile, real_prior_profiles) +
        match(model, validation_models)
    )
    result <- cbind(model = model, prior_profile = prior_profile, result)
    atomic_write_csv(
      result,
      file.path(output, paste0(model, "_", prior_profile, ".csv"))
    )
  }
}
atomic_write_lines(
  "Inspect every prior-predictive table before interpreting posterior results.",
  file.path(output, "REVIEW_REQUIRED.txt")
)
