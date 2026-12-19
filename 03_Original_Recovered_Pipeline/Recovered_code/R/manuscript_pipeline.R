# End-to-end orchestration for the recovered manuscript.

fit_homogeneous_trend <- function(data) {
  n <- nrow(data$data)
  ni <- ncol(data$data)
  frame <- data.frame(
    id = factor(rep(seq_len(n), each = ni)),
    time = rep(data$time, times = n),
    outcome = as.numeric(t(data$data)),
    covariate_1 = rep(data$fixed.eff[, 2], each = ni),
    covariate_2 = rep(data$fixed.eff[, 3], each = ni)
  )
  fit <- NULL
  if (requireNamespace("nlme", quietly = TRUE)) {
    fit <- try(
      nlme::lme(
        outcome ~ covariate_1 + covariate_2,
        random = ~1 + time | id,
        correlation = nlme::corAR1(form = ~time | id),
        data = frame,
        control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
      ),
      silent = TRUE
    )
  }

  if (!inherits(fit, "try-error") && !is.null(fit)) {
    variance <- suppressWarnings(as.numeric(nlme::VarCorr(fit)[, "Variance"]))
    correlation <- suppressWarnings(as.numeric(nlme::VarCorr(fit)[2, "Corr"]))
    fixed <- as.numeric(nlme::fixed.effects(fit))
    return(data.frame(
      method = "Homogeneous",
      rho_r = correlation,
      rho_e = as.numeric(stats::coef(fit$modelStruct$corStruct, unconstrained = FALSE)),
      tau_r_sq = variance[2],
      tau_e_sq = variance[length(variance)],
      beta0 = fixed[1], beta1 = fixed[2], beta2 = fixed[3],
      fit_method = "nlme::lme",
      row.names = NULL
    ))
  }

  fixed_fit <- stats::lm(outcome ~ covariate_1 + covariate_2, data = frame)
  residual <- matrix(stats::residuals(fixed_fit), nrow = n, byrow = TRUE)
  subject_coefficients <- t(apply(residual, 1, function(x) stats::coef(stats::lm(x ~ data$time))))
  innovation <- residual - subject_coefficients[, 1] - subject_coefficients[, 2] *
    matrix(rep(data$time, each = n), nrow = n)
  lag <- cbind(as.numeric(t(innovation[, -ni, drop = FALSE])),
               as.numeric(t(innovation[, -1, drop = FALSE])))
  fixed <- stats::coef(fixed_fit)
  data.frame(
    method = "Homogeneous",
    rho_r = stats::cor(subject_coefficients[, 1], subject_coefficients[, 2]),
    rho_e = stats::cor(lag[, 1], lag[, 2]),
    tau_r_sq = stats::var(subject_coefficients[, 2]),
    tau_e_sq = mean(apply(innovation, 1, stats::var)),
    beta0 = fixed[1], beta1 = fixed[2], beta2 = fixed[3],
    fit_method = "least-squares fallback",
    row.names = NULL
  )
}

fit_heterogeneous_trend <- function(data, iterations, burn, max_sample) {
  if (!exists("m3_trend_gl_ar_sampler_I", mode = "function")) {
    stop("C++ samplers are not loaded. Call load_recovered_project(..., compile_cpp=TRUE).")
  }
  fit <- m3_trend_gl_ar_sampler_I(
    data,
    as.integer(iterations),
    as.integer(max_sample)
  )
  posterior <- fit$mcmc.df
  keep <- seq.int(as.integer(burn) + 1L, as.integer(iterations))
  beta <- colMeans(as.matrix(posterior$beta)[keep, , drop = FALSE])
  summary <- data.frame(
    method = "Heterogeneous",
    rho_r = mean(posterior$rho.r[keep]),
    rho_e = mean(posterior$rho.e[keep]),
    tau_r_sq = mean(posterior$tau.r2[keep]),
    tau_e_sq = mean(posterior$tau.e2[keep]),
    beta0 = beta[1], beta1 = beta[2], beta2 = beta[3],
    fit_method = "m3_trend_gl_ar_sampler_I",
    row.names = NULL
  )
  list(summary = summary, posterior = posterior, acceptance = fit$acc)
}

alpha_file_label <- function(alpha) gsub("[.]", "p", format(alpha, trim = TRUE))

run_sensitivity_grid <- function(settings, cache_dir, seed = 20250101L,
                                 overwrite = FALSE) {
  dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
  rows <- list()
  representative <- NULL
  counter <- 1L
  failures <- character()

  for (alpha_index in seq_along(settings$alpha)) {
    alpha <- settings$alpha[alpha_index]
    for (replicate in seq_len(settings$replicates)) {
      cell_seed <- as.integer(seed + alpha_index * 10000L + replicate)
      file <- file.path(
        cache_dir,
        sprintf("alpha_%s_replicate_%03d.rds", alpha_file_label(alpha), replicate)
      )
      cell <- NULL
      if (file.exists(file) && !overwrite) {
        cell <- readRDS(file)
      } else {
        message("Sensitivity alpha=", alpha, ", replicate=", replicate)
        cell <- tryCatch({
          data <- simulate_trend_data(
            alpha = alpha,
            n_subjects = settings$subjects,
            n_visits = settings$visits,
            seed = cell_seed
          )
          homogeneous <- fit_homogeneous_trend(data)
          set.seed(cell_seed + 1L)
          heterogeneous <- fit_heterogeneous_trend(
            data,
            settings$iterations,
            settings$burn,
            settings$max_sample
          )
          is_representative <- isTRUE(all.equal(alpha, 1)) && replicate == 1L
          output <- list(
            rows = rbind(homogeneous, heterogeneous$summary),
            data = if (is_representative) data else NULL,
            posterior = if (is_representative) heterogeneous$posterior else NULL,
            acceptance = if (is_representative) heterogeneous$acceptance else NULL,
            seed = cell_seed
          )
          saveRDS(output, file)
          output
        }, error = function(error) {
          failures <<- c(failures, paste0("alpha=", alpha, ", replicate=", replicate,
                                          ": ", conditionMessage(error)))
          NULL
        })
      }
      if (is.null(cell)) next
      cell$rows$alpha <- alpha
      cell$rows$replicate <- replicate
      cell$rows$seed <- cell$seed
      rows[[counter]] <- cell$rows
      counter <- counter + 1L
      if (!is.null(cell$posterior)) representative <- cell
    }
  }
  if (length(failures)) {
    stop("Sensitivity grid failed: ", paste(failures, collapse = " | "))
  }
  if (is.null(representative)) {
    stop("Sensitivity grid did not produce the alpha=1 representative fit")
  }
  list(results = do.call(rbind, rows), representative = representative)
}

run_accuracy_grid <- function(settings, cache_dir, seed = 20250101L,
                              overwrite = FALSE) {
  dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
  rows <- list()
  counter <- 1L
  failures <- character()
  models <- available_models()
  scenarios <- paste0("D", 0:3)

  for (scenario_index in seq_along(scenarios)) {
    scenario <- scenarios[scenario_index]
    for (model_index in seq_along(models)) {
      model <- models[model_index]
      for (replicate in seq_len(settings$replicates)) {
        cell_seed <- as.integer(seed + scenario_index * 100000L +
                                  model_index * 10000L + replicate)
        file <- file.path(cache_dir, model, scenario,
                          sprintf("replicate_%04d.csv", replicate))
        if (file.exists(file) && !overwrite) {
          row <- utils::read.csv(file, stringsAsFactors = FALSE)
        } else {
          dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
          message("Accuracy ", model, "/", scenario, " replicate ", replicate)
          row <- tryCatch({
            data <- simulate_scenario(
              scenario,
              n_subjects = settings$subjects,
              n_visits = settings$visits,
              seed = cell_seed
            )
            fit <- fit_ssm_model(model, data, settings$iterations, seed = cell_seed + 1L)
            metrics <- simulation_accuracy_row(
              fit, data, model, settings$burn, settings$max_coverage_draws
            )
            output <- cbind(
              data.frame(
                model = model, scenario = scenario, replicate = replicate,
                seed = cell_seed, subjects = settings$subjects,
                visits = settings$visits, iterations = settings$iterations,
                burn = settings$burn, elapsed_seconds = attr(fit, "elapsed_seconds")
              ),
              metrics
            )
            utils::write.csv(output, file, row.names = FALSE)
            output
          }, error = function(error) {
            failures <<- c(failures, paste(model, scenario, replicate,
                                            conditionMessage(error), sep = ": "))
            NULL
          })
        }
        if (!is.null(row)) {
          rows[[counter]] <- row
          counter <- counter + 1L
        }
      }
    }
  }
  if (length(failures)) stop("Accuracy grid failed: ", paste(failures, collapse = " | "))
  do.call(rbind, rows)
}

generate_prior_summaries <- function(draws, seed = 20250101L) {
  random <- list()
  serial <- list()
  counter <- 0L
  for (n in c(100L, 500L)) {
    for (alpha in c(0.1, 0.33, 1)) {
      counter <- counter + 1L
      random[[paste(n, alpha, sep = "_")]] <- dirichlet_spacing_summary(
        n, alpha, draws, seed + counter
      )
    }
  }
  for (n in c(100L, 500L)) {
    for (visits in c(5L, 10L)) {
      for (alpha in c(0.1, 0.33, 1)) {
        counter <- counter + 1L
        serial[[paste(n, visits, alpha, sep = "_")]] <- serial_spacing_summary(
          n, visits, alpha, draws, seed + counter
        )
      }
    }
  }
  list(random = random, serial = serial)
}

write_accuracy_tables <- function(results, table_dir, profile) {
  dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
  summary <- summarize_accuracy_results(results)
  utils::write.csv(results, file.path(table_dir, "simulation_accuracy_replicates.csv"),
                   row.names = FALSE)
  utils::write.csv(summary, file.path(table_dir, "simulation_accuracy_summary.csv"),
                   row.names = FALSE)
  for (scenario in unique(summary$scenario)) {
    utils::write.csv(summary[summary$scenario == scenario, ],
                     file.path(table_dir, paste0("table_accuracy_", scenario, ".csv")),
                     row.names = FALSE)
  }

  pdf_file <- file.path(table_dir, "manuscript_simulation_tables.pdf")
  grDevices::pdf(pdf_file, width = 14, height = 8.5)
  for (scenario in unique(summary$scenario)) {
    page <- summary[summary$scenario == scenario &
                      summary$metric %in% c("ASD", "AAD"), ]
    page <- page[, c("model", "target", "metric", "q1", "mean", "q3", "sd",
                     "coverage", "replicates")]
    if (requireNamespace("gridExtra", quietly = TRUE)) {
      grid::grid.newpage()
      grid::grid.draw(gridExtra::tableGrob(page, rows = NULL))
      grid::grid.text(paste("Corrected simulation results:", scenario), y = 0.97,
                      gp = grid::gpar(fontsize = 15, fontface = "bold"))
      if (profile == "smoke") {
        grid::grid.text("PROVISIONAL SMOKE OUTPUT", y = 0.025,
                        gp = grid::gpar(col = manuscript_palette[["red"]], fontface = "bold"))
      }
    } else {
      graphics::plot.new()
      graphics::title(main = paste("Corrected simulation results:", scenario))
      text <- capture.output(print(page, row.names = FALSE, digits = 4))
      graphics::text(0.01, 0.95, paste(text, collapse = "\n"), adj = c(0, 1),
                     family = "mono", cex = 0.65)
    }
  }
  grDevices::dev.off()
  invisible(list(summary = summary, pdf = pdf_file))
}

run_manuscript_real_models <- function(settings, data, output_dir,
                                       seed = 20250411L, overwrite = FALSE) {
  if (!isTRUE(settings$run_models)) {
    writeLines(
      c(
        "Real-data posterior models were intentionally skipped in the smoke profile.",
        "Figure 1 still uses the recovered real dataset.",
        "Run --profile=full to fit M0-M3 with the configured four chains."
      ),
      file.path(output_dir, "README.txt")
    )
    return(invisible(NULL))
  }
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  models <- settings$models
  for (model_index in seq_along(models)) {
    model <- models[model_index]
    model_dir <- file.path(output_dir, model)
    dir.create(model_dir, recursive = TRUE, showWarnings = FALSE)
    bundle_file <- file.path(model_dir, "chains.rds")
    if (file.exists(bundle_file) && !overwrite) {
      bundle <- readRDS(bundle_file)
    } else {
      bundle <- fit_ssm_chains(
        model, data, settings$iterations, settings$chains,
        seed + model_index * 10000L
      )
      saveRDS(bundle, bundle_file)
    }
    write_analysis_outputs(bundle, data, model_dir, settings$burn)
  }
  invisible(TRUE)
}

write_pipeline_manifest <- function(figure_files, output_dir, profile, seed,
                                    settings) {
  files <- unlist(figure_files, use.names = FALSE)
  manifest <- data.frame(
    figure = rep(sprintf("Figure_%02d", seq_len(9L)), each = 2L),
    format = rep(c("png", "pdf"), times = 9L),
    path = normalizePath(files, mustWork = TRUE),
    bytes = as.numeric(file.info(files)$size),
    md5 = unname(tools::md5sum(files)),
    profile = profile,
    row.names = NULL
  )
  utils::write.csv(manifest, file.path(output_dir, "figure_manifest.csv"), row.names = FALSE)
  metadata <- c(
    paste("profile:", profile),
    paste("master_seed:", seed),
    paste("generated_at:", format(Sys.time(), tz = "UTC", usetz = TRUE)),
    paste("R_version:", R.version.string),
    if (profile == "smoke")
      "scientific_status: PROVISIONAL; pipeline validation only"
    else
      "scientific_status: publication-scale configuration; convergence still requires review",
    paste("sensitivity_replicates:", settings$sensitivity$replicates),
    paste("sensitivity_iterations:", settings$sensitivity$iterations),
    paste("accuracy_replicates:", settings$accuracy$replicates),
    paste("accuracy_iterations:", settings$accuracy$iterations)
  )
  writeLines(metadata, file.path(output_dir, "RUN_METADATA.txt"))
  manifest
}

run_manuscript_pipeline <- function(project_root, profile = "smoke",
                                    output_dir = NULL, seed = 20250101L,
                                    overwrite = FALSE) {
  project_root <- normalizePath(project_root, mustWork = TRUE)
  source(file.path(project_root, "config", "manuscript.R"), local = environment())
  settings <- manuscript_profile(profile)
  profile <- settings$name
  if (is.null(output_dir)) {
    output_dir <- file.path(project_root, "results", "manuscript", profile)
  }
  figure_dir <- file.path(output_dir, "figures")
  table_dir <- file.path(output_dir, "tables")
  cache_dir <- file.path(output_dir, "cache")
  real_dir <- file.path(output_dir, "real_data")
  dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(real_dir, recursive = TRUE, showWarnings = FALSE)

  data_file <- file.path(project_root, "data", "derived", "analysis_data.rds")
  if (!file.exists(data_file)) stop("Prepared real data missing. Run scripts/01_prepare_data.R.")
  real_data <- readRDS(data_file)
  assert_model_data(real_data)

  message("Figure 1: motivating real-data diagnostics")
  motivating <- fit_motivating_diagnostics(real_data)
  figure_files <- list()
  figure_files[[1]] <- write_figure_pair(
    file.path(figure_dir, "Figure_01_motivating_data"),
    plot_figure_01(real_data, motivating, seed), 10, 8, profile = profile
  )

  message("Figure 2: simulated-data illustration")
  illustration <- simulate_trend_data(
    alpha = 0.5, n_subjects = max(40L, settings$sensitivity$subjects),
    n_visits = max(10L, settings$sensitivity$visits), seed = seed + 200L
  )
  figure_files[[2]] <- write_figure_pair(
    file.path(figure_dir, "Figure_02_simulated_data"),
    plot_figure_02(illustration), 12, 4.5, profile = profile
  )

  message("Figures 5-6: prior heterogeneity distributions")
  prior <- generate_prior_summaries(settings$prior_draws, seed + 500L)
  saveRDS(prior, file.path(cache_dir, "prior_spacing_summaries.rds"))
  figure_files[[5]] <- write_figure_pair(
    file.path(figure_dir, "Figure_05_random_effect_prior"),
    plot_figure_05(prior$random), 12, 7.5, profile = profile
  )
  figure_files[[6]] <- write_figure_pair(
    file.path(figure_dir, "Figure_06_serial_covariance_prior"),
    plot_figure_06(prior$serial), 14, 4.5, profile = profile
  )

  message("Figures 3-4 and 7-9: corrected sensitivity and posterior workflow")
  sensitivity <- run_sensitivity_grid(
    settings$sensitivity, file.path(cache_dir, "sensitivity"),
    seed + 700L, overwrite
  )
  utils::write.csv(sensitivity$results,
                   file.path(table_dir, "sensitivity_estimates.csv"), row.names = FALSE)
  representative <- sensitivity$representative
  figure_files[[3]] <- write_figure_pair(
    file.path(figure_dir, "Figure_03_mcmc_traces"),
    plot_figure_03(representative$posterior, settings$sensitivity$burn),
    11, 10, profile = profile
  )
  figure_files[[4]] <- write_figure_pair(
    file.path(figure_dir, "Figure_04_mcmc_marginals"),
    plot_figure_04(representative$posterior, settings$sensitivity$burn),
    11, 10, profile = profile
  )
  figure_files[[7]] <- write_figure_pair(
    file.path(figure_dir, "Figure_07_heterogeneity_sensitivity"),
    plot_figure_07(sensitivity$results), 10, 8, profile = profile
  )
  figure_files[[8]] <- write_figure_pair(
    file.path(figure_dir, "Figure_08_beta_sensitivity"),
    plot_figure_08(sensitivity$results), 12, 4.5, profile = profile
  )

  predictive <- posterior_predictive_differences(
    representative$data, representative$posterior,
    settings$sensitivity$burn, settings$predictive_draws, seed + 900L
  )
  utils::write.csv(predictive, file.path(table_dir, "posterior_predictive_differences.csv"),
                   row.names = FALSE)
  utils::write.csv(posterior_predictive_pvalues(predictive),
                   file.path(table_dir, "posterior_predictive_pvalues.csv"), row.names = FALSE)
  figure_files[[9]] <- write_figure_pair(
    file.path(figure_dir, "Figure_09_posterior_predictive_checks"),
    plot_figure_09(predictive), 11, 9, profile = profile
  )

  message("Tables: M0-M3 simulation accuracy")
  accuracy <- run_accuracy_grid(
    settings$accuracy, file.path(cache_dir, "accuracy"), seed + 1000L, overwrite
  )
  write_accuracy_tables(accuracy, table_dir, profile)
  utils::write.csv(data_summary_frame(real_data),
                   file.path(table_dir, "real_data_preprocessing.csv"), row.names = FALSE)

  message("Real-data posterior stage")
  run_manuscript_real_models(
    settings$real_data, real_data, real_dir, seed + 2000L, overwrite
  )

  manifest <- write_pipeline_manifest(figure_files, output_dir, profile, seed, settings)
  message("Manuscript pipeline complete: ", normalizePath(output_dir, mustWork = TRUE))
  invisible(list(
    output_dir = output_dir,
    figures = figure_files,
    manifest = manifest,
    sensitivity = sensitivity$results,
    accuracy = accuracy,
    predictive = predictive
  ))
}
