load_recovered_project <- function(project_root = getwd(), compile_cpp = FALSE) {
  project_root <- normalizePath(project_root, mustWork = TRUE)
  required <- c("MASS", "GIGrvg", "invgamma", "mvtnorm")
  missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) {
    stop(
      "Missing packages: ", paste(missing, collapse = ", "),
      ". Run Rscript scripts/00_install_dependencies.R"
    )
  }
  suppressPackageStartupMessages({
    library(MASS)
    library(GIGrvg)
    library(invgamma)
    library(mvtnorm)
  })

  source(file.path(project_root, "R", "core_utils.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "data.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "cli.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "models", "m0.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "models", "m1.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "models", "m2.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "models", "m3.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "model_api.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "diagnostics.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "cpp_api.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "manuscript_metrics.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "manuscript_figures.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "manuscript_pipeline.R"), local = .GlobalEnv)
  source(file.path(project_root, "R", "hpc_pipeline.R"), local = .GlobalEnv)
  if (isTRUE(compile_cpp)) {
    load_cpp_samplers(project_root)
  }
  options(ssm.project_root = project_root)
  invisible(project_root)
}
