# Single-cell and assembly helpers for Slurm job arrays.

atomic_save_rds <- function(object, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  temporary <- tempfile(pattern = paste0(".", basename(file), "."), tmpdir = dirname(file))
  on.exit(unlink(temporary), add = TRUE)
  saveRDS(object, temporary)
  if (!file.rename(temporary, file)) stop("Could not atomically install ", file)
  invisible(file)
}

atomic_write_csv <- function(object, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  temporary <- tempfile(pattern = paste0(".", basename(file), "."), tmpdir = dirname(file))
  on.exit(unlink(temporary), add = TRUE)
  utils::write.csv(object, temporary, row.names = FALSE)
  if (!file.rename(temporary, file)) stop("Could not atomically install ", file)
  invisible(file)
}

read_hpc_task <- function(manifest, task_id) {
  if (!file.exists(manifest)) stop("Task manifest not found: ", manifest)
  tasks <- utils::read.csv(manifest, stringsAsFactors = FALSE)
  task_id <- as.integer(task_id)
  if (!is.finite(task_id) || task_id < 1L || task_id > nrow(tasks)) {
    stop("task_id must be between 1 and ", nrow(tasks), "; received ", task_id)
  }
  task <- tasks[task_id, , drop = FALSE]
  if (!identical(as.integer(task$task_id), task_id)) {
    stop("Manifest task_id column is not aligned with its row number")
  }
  task
}

hpc_accuracy_output_file <- function(project_root, model, scenario, replicate,
                                     profile = "full") {
  file.path(
    project_root, "results", "manuscript", profile, "cache", "accuracy",
    tolower(model), toupper(scenario), sprintf("replicate_%04d.csv", as.integer(replicate))
  )
}

run_hpc_accuracy_task <- function(project_root, task, profile = "full",
                                  overwrite = FALSE) {
  source(file.path(project_root, "config", "manuscript.R"), local = environment())
  settings <- manuscript_profile(profile)$accuracy
  model <- tolower(task$model)
  scenario <- toupper(task$scenario)
  replicate <- as.integer(task$replicate)
  seed <- as.integer(task$seed)
  output <- hpc_accuracy_output_file(project_root, model, scenario, replicate, profile)
  if (file.exists(output) && !overwrite) {
    message("Already complete: ", output)
    return(invisible(output))
  }

  message("Accuracy task ", task$task_id, ": ", model, "/", scenario,
          " replicate ", replicate, " seed ", seed)
  data <- simulate_scenario(
    scenario,
    n_subjects = settings$subjects,
    n_visits = settings$visits,
    seed = seed
  )
  fit <- fit_ssm_model(model, data, settings$iterations, seed = seed + 1L)
  metrics <- simulation_accuracy_row(
    fit, data, model, settings$burn, settings$max_coverage_draws
  )
  row <- cbind(
    data.frame(
      model = model, scenario = scenario, replicate = replicate,
      seed = seed, subjects = settings$subjects, visits = settings$visits,
      iterations = settings$iterations, burn = settings$burn,
      elapsed_seconds = attr(fit, "elapsed_seconds")
    ),
    metrics
  )
  atomic_write_csv(row, output)
  message("Wrote ", output)
  invisible(output)
}

hpc_sensitivity_output_file <- function(project_root, alpha, replicate,
                                        profile = "full") {
  file.path(
    project_root, "results", "manuscript", profile, "cache", "sensitivity",
    sprintf("alpha_%s_replicate_%03d.rds", alpha_file_label(alpha), as.integer(replicate))
  )
}

run_hpc_sensitivity_task <- function(project_root, task, profile = "full",
                                     overwrite = FALSE) {
  source(file.path(project_root, "config", "manuscript.R"), local = environment())
  settings <- manuscript_profile(profile)$sensitivity
  alpha <- as.numeric(task$alpha)
  replicate <- as.integer(task$replicate)
  seed <- as.integer(task$seed)
  output <- hpc_sensitivity_output_file(project_root, alpha, replicate, profile)
  if (file.exists(output) && !overwrite) {
    message("Already complete: ", output)
    return(invisible(output))
  }

  message("Sensitivity task ", task$task_id, ": alpha=", alpha,
          " replicate ", replicate, " seed ", seed)
  data <- simulate_trend_data(
    alpha = alpha,
    n_subjects = settings$subjects,
    n_visits = settings$visits,
    seed = seed
  )
  homogeneous <- fit_homogeneous_trend(data)
  set.seed(seed + 1L)
  heterogeneous <- fit_heterogeneous_trend(
    data, settings$iterations, settings$burn, settings$max_sample
  )
  is_representative <- isTRUE(all.equal(alpha, 1)) && replicate == 1L
  cell <- list(
    rows = rbind(homogeneous, heterogeneous$summary),
    data = if (is_representative) data else NULL,
    posterior = if (is_representative) heterogeneous$posterior else NULL,
    acceptance = if (is_representative) heterogeneous$acceptance else NULL,
    seed = seed
  )
  atomic_save_rds(cell, output)
  message("Wrote ", output)
  invisible(output)
}

hpc_real_chain_file <- function(project_root, model, chain, profile = "full") {
  file.path(
    project_root, "results", "manuscript", profile, "real_data", tolower(model),
    sprintf("chain_%02d.rds", as.integer(chain))
  )
}

run_hpc_real_chain_task <- function(project_root, task, profile = "full",
                                    overwrite = FALSE) {
  source(file.path(project_root, "config", "manuscript.R"), local = environment())
  settings <- manuscript_profile(profile)$real_data
  model <- tolower(task$model)
  chain <- as.integer(task$chain)
  seed <- as.integer(task$seed)
  output <- hpc_real_chain_file(project_root, model, chain, profile)
  if (file.exists(output) && !overwrite) {
    message("Already complete: ", output)
    return(invisible(output))
  }
  data_file <- file.path(project_root, "data", "derived", "analysis_data.rds")
  if (!file.exists(data_file)) stop("Controlled analysis data missing: ", data_file)
  data <- readRDS(data_file)
  assert_model_data(data)

  message("Real-data task ", task$task_id, ": ", model,
          " chain ", chain, " seed ", seed)
  fit <- fit_ssm_model(model, data, settings$iterations, seed = seed)
  record <- list(
    fit = fit, model = model, chain = chain, seed = seed,
    iterations = settings$iterations, burn = settings$burn,
    analysis_subjects = nrow(data$data), visits = ncol(data$data)
  )
  atomic_save_rds(record, output)
  message("Wrote ", output)
  invisible(output)
}

assemble_hpc_real_chains <- function(project_root, profile = "full") {
  source(file.path(project_root, "config", "manuscript.R"), local = environment())
  settings <- manuscript_profile(profile)$real_data
  data <- readRDS(file.path(project_root, "data", "derived", "analysis_data.rds"))
  for (model in settings$models) {
    files <- vapply(seq_len(settings$chains), function(chain) {
      hpc_real_chain_file(project_root, model, chain, profile)
    }, character(1))
    missing <- files[!file.exists(files)]
    if (length(missing)) stop("Missing real-data chain files: ", paste(missing, collapse = ", "))
    records <- lapply(files, readRDS)
    bundle <- lapply(records, `[[`, "fit")
    names(bundle) <- paste0("chain_", seq_along(bundle))
    seeds <- vapply(records, `[[`, integer(1), "seed")
    bundle <- structure(
      bundle,
      class = c("ssm_chain_bundle", "list"),
      model = model,
      seeds = seeds,
      n_iter = as.integer(settings$iterations)
    )
    model_dir <- dirname(files[1])
    atomic_save_rds(bundle, file.path(model_dir, "chains.rds"))
    write_analysis_outputs(bundle, data, model_dir, settings$burn)
    atomic_write_csv(
      data.frame(
        model = model, chains = settings$chains,
        iterations = settings$iterations, burn = settings$burn,
        seeds = paste(seeds, collapse = ","),
        analysis_subjects = nrow(data$data), visits = ncol(data$data)
      ),
      file.path(model_dir, "run_metadata.csv")
    )
  }
  invisible(TRUE)
}

hpc_expected_output <- function(project_root, stage, task, profile = "full") {
  switch(
    stage,
    accuracy = hpc_accuracy_output_file(
      project_root, task$model, task$scenario, task$replicate, profile
    ),
    sensitivity = hpc_sensitivity_output_file(
      project_root, task$alpha, task$replicate, profile
    ),
    real = hpc_real_chain_file(project_root, task$model, task$chain, profile),
    stop("Unknown HPC stage: ", stage)
  )
}

hpc_missing_task_ids <- function(project_root, manifest, stage, profile = "full") {
  tasks <- utils::read.csv(manifest, stringsAsFactors = FALSE)
  complete <- vapply(seq_len(nrow(tasks)), function(i) {
    file <- hpc_expected_output(project_root, stage, tasks[i, , drop = FALSE], profile)
    if (!file.exists(file) || file.info(file)$size <= 0) return(FALSE)
    valid <- tryCatch({
      if (stage == "accuracy") {
        nrow(utils::read.csv(file, stringsAsFactors = FALSE)) == 1L
      } else {
        !is.null(readRDS(file))
      }
    }, error = function(error) FALSE)
    isTRUE(valid)
  }, logical(1))
  tasks$task_id[!complete]
}
