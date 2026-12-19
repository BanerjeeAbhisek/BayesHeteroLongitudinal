load_validation_project <- function(project_root = getwd()) {
  project_root <- normalizePath(project_root, mustWork = TRUE)
  source(file.path(project_root, "config", "validation.R"), local = .GlobalEnv)
  files <- c(
    "utils.R", "data.R", "simulation.R", "cmdstan.R", "diagnostics.R",
    "recovery.R", "predictive.R", "reporting.R"
  )
  for (file in files) source(file.path(project_root, "R", file), local = .GlobalEnv)
  options(ssmv2.project_root = project_root)
  invisible(project_root)
}
