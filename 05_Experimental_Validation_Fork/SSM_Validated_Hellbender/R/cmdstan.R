required_validation_packages <- function() {
  c("MASS", "posterior", "cmdstanr", "loo", "jsonlite")
}

assert_validation_runtime <- function(require_compiled = FALSE,
                                      project_root = getOption("ssmv2.project_root")) {
  missing <- required_validation_packages()[
    !vapply(required_validation_packages(), requireNamespace, logical(1), quietly = TRUE)
  ]
  if (length(missing)) stop("Missing R packages: ", paste(missing, collapse = ", "))
  path <- tryCatch(cmdstanr::cmdstan_path(), error = function(e) "")
  if (!nzchar(path) || !dir.exists(path)) stop("CmdStan is not installed/configured")
  if (isTRUE(require_compiled)) {
    absent <- validation_models[!file.exists(vapply(validation_models, function(model) {
      file.path(project_root, "stan", model)
    }, character(1)))]
    if (length(absent)) stop("Uncompiled Stan models: ", paste(absent, collapse = ", "))
  }
  invisible(TRUE)
}

compile_validation_models <- function(project_root = getOption("ssmv2.project_root"),
                                      force = FALSE) {
  assert_validation_runtime(FALSE, project_root)
  for (model in validation_models) {
    stan_file <- file.path(project_root, "stan", paste0(model, ".stan"))
    message("Compiling ", stan_file)
    cmdstanr::cmdstan_model(stan_file, force_recompile = isTRUE(force), quiet = FALSE)
  }
  invisible(TRUE)
}

load_validation_model <- function(model,
                                  project_root = getOption("ssmv2.project_root")) {
  model <- match.arg(model, validation_models)
  stan_file <- file.path(project_root, "stan", paste0(model, ".stan"))
  exe_file <- file.path(project_root, "stan", model)
  if (!file.exists(exe_file)) stop("Compiled model missing: ", exe_file)
  cmdstanr::cmdstan_model(stan_file = stan_file, exe_file = exe_file, compile = FALSE)
}

fit_validation_model <- function(model, analysis, settings, seed, output_dir = NULL,
                                 refresh = 100L) {
  model <- match.arg(model, validation_models)
  assert_validation_runtime(TRUE)
  mod <- load_validation_model(model)
  if (!is.null(output_dir)) dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  mod$sample(
    data = analysis$stan_data,
    seed = as.integer(seed),
    chains = as.integer(settings$chains),
    parallel_chains = as.integer(settings$parallel_chains),
    iter_warmup = as.integer(settings$iter_warmup),
    iter_sampling = as.integer(settings$iter_sampling),
    adapt_delta = as.numeric(settings$adapt_delta),
    max_treedepth = as.integer(settings$max_treedepth),
    refresh = as.integer(refresh),
    output_dir = output_dir
  )
}

global_parameter_names <- function(model) {
  output <- c("beta", "tau_b", "sigma_ar", "rho")
  if (model == "robust_ar1") output <- c(output, "nu")
  output
}

monitored_parameter_names <- function(model) {
  c(global_parameter_names(model), "b")
}

posterior_draw_frame <- function(fit, model, analysis, include_local = FALSE,
                                 raw_scale = TRUE) {
  variables <- global_parameter_names(model)
  if (isTRUE(include_local)) variables <- c(variables, "b")
  draws <- posterior::as_draws_df(fit$draws(variables = variables))
  if (isTRUE(raw_scale)) draws <- unstandardize_draws(draws, analysis$transform)
  draws
}

save_cmdstan_audit_files <- function(fit, directory) {
  dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  files <- fit$output_files()
  copied <- file.copy(files, file.path(directory, basename(files)), overwrite = TRUE)
  if (!all(copied)) warning("Some CmdStan CSV files could not be copied")
  invisible(file.path(directory, basename(files)))
}
