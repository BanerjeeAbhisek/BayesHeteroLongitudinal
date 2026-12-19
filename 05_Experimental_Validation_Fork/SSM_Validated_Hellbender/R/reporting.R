read_result_csvs <- function(path, pattern) {
  files <- list.files(path, pattern = pattern, recursive = TRUE, full.names = TRUE)
  if (!length(files)) return(NULL)
  do.call(rbind, lapply(files, utils::read.csv, stringsAsFactors = FALSE))
}

aggregate_task_status <- function(status) {
  aggregate(
    as.integer(status$pass),
    by = status[c("model", intersect("scenario", names(status)))],
    FUN = mean
  ) |>
    setNames(c(intersect(c("model", "scenario"), names(status)), "pass_fraction"))
}

coverage_summary <- function(recovery, group_names) {
  aggregate(
    cbind(covered95 = as.integer(recovery$covered95), bias = recovery$bias,
          interval_width = recovery$interval_width),
    by = recovery[c(group_names, "parameter")],
    FUN = mean
  )
}

write_pilot_recovery_figure <- function(coverage, file) {
  grDevices::pdf(file, width = 10, height = 7)
  groups <- split(coverage, interaction(coverage$model, coverage$scenario, drop = TRUE))
  for (name in names(groups)) {
    x <- groups[[name]]
    graphics::par(mar = c(8, 4, 3, 1))
    graphics::barplot(
      x$covered95, names.arg = x$parameter, las = 2,
      ylim = c(0, 1), col = "#4c78a8", ylab = "empirical 95% coverage",
      main = name
    )
    graphics::abline(h = 0.95, lty = 2, col = "#b22222")
  }
  grDevices::dev.off()
  invisible(file)
}

write_sbc_rank_figure <- function(ranks, file) {
  grDevices::pdf(file, width = 9, height = 6)
  groups <- split(ranks, interaction(ranks$model, ranks$parameter, drop = TRUE))
  for (name in names(groups)) {
    x <- groups[[name]]
    scaled <- x$rank / (x$draws + 1)
    graphics::hist(
      scaled, breaks = seq(0, 1, length.out = 11),
      xlim = c(0, 1), col = "#72b7b2", border = "white",
      xlab = "scaled posterior rank", main = paste("SBC ranks:", name)
    )
    graphics::abline(h = nrow(x) / 10, lty = 2, col = "#b22222")
  }
  grDevices::dev.off()
  invisible(file)
}

write_gate_marker <- function(pass, directory, name, details) {
  dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  pass_file <- file.path(directory, paste0(name, "_PASS"))
  fail_file <- file.path(directory, paste0(name, "_FAIL"))
  if (file.exists(pass_file)) unlink(pass_file)
  if (file.exists(fail_file)) unlink(fail_file)
  target <- if (isTRUE(pass)) pass_file else fail_file
  atomic_write_lines(c(
    paste("status=", if (pass) "PASS" else "FAIL", sep = ""),
    paste("timestamp=", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), sep = ""),
    details
  ), target)
  target
}

assemble_pilot_gate <- function(project_root) {
  root <- validation_result_root(project_root)
  pilot <- file.path(root, "pilot")
  status <- read_result_csvs(pilot, "fit_status[.]csv$")
  recovery <- read_result_csvs(pilot, "recovery[.]csv$")
  if (is.null(status) || is.null(recovery)) stop("Pilot results are incomplete")
  task_summary <- aggregate_task_status(status)
  coverage <- coverage_summary(recovery, c("model", "scenario"))
  atomic_write_csv(task_summary, file.path(root, "pilot_task_pass_rates.csv"))
  atomic_write_csv(coverage, file.path(root, "pilot_recovery_summary.csv"))
  write_pilot_recovery_figure(coverage, file.path(root, "pilot_recovery_coverage.pdf"))
  expected <- length(validation_models) *
    length(validation_profile("pilot")$scenarios) * validation_profile("pilot")$replicates
  complete <- nrow(status) == expected
  pass <- complete && all(task_summary$pass_fraction >=
    validation_thresholds$task_pass_fraction_min) &&
    all(coverage$covered95 >= validation_thresholds$pilot_coverage_min)
  details <- c(
    paste0("completed_tasks=", nrow(status), "/", expected),
    paste0("minimum_task_pass_fraction=", min(task_summary$pass_fraction)),
    paste0("minimum_parameter_coverage=", min(coverage$covered95))
  )
  marker <- write_gate_marker(pass, file.path(root, "gates"), "PILOT", details)
  message("Pilot gate: ", if (pass) "PASS" else "FAIL", " (", marker, ")")
  if (!pass) stop("Pilot gate failed; SBC and real-data fitting are blocked")
  invisible(TRUE)
}

sbc_rank_summary <- function(ranks) {
  groups <- split(ranks, interaction(ranks$model, ranks$parameter, drop = TRUE))
  rows <- lapply(groups, function(x) {
    bins <- cut(x$rank / (x$draws + 1), breaks = seq(0, 1, length.out = 11),
                include.lowest = TRUE)
    counts <- table(bins)
    chisq <- suppressWarnings(stats::chisq.test(counts))
    data.frame(
      model = x$model[1], parameter = x$parameter[1],
      replicates = nrow(x), coverage95 = mean(x$covered95),
      mean_scaled_rank = mean(x$rank / x$draws),
      rank_chisq_p = unname(chisq$p.value)
    )
  })
  do.call(rbind, rows)
}

assemble_validation_gate <- function(project_root) {
  root <- validation_result_root(project_root)
  if (!file.exists(file.path(root, "gates", "PILOT_PASS"))) {
    stop("PILOT_PASS is absent")
  }
  sbc <- file.path(root, "sbc")
  status <- read_result_csvs(sbc, "fit_status[.]csv$")
  ranks <- read_result_csvs(sbc, "sbc_ranks[.]csv$")
  if (is.null(status) || is.null(ranks)) stop("SBC results are incomplete")
  task_summary <- aggregate_task_status(status)
  rank_summary <- sbc_rank_summary(ranks)
  atomic_write_csv(task_summary, file.path(root, "sbc_task_pass_rates.csv"))
  atomic_write_csv(rank_summary, file.path(root, "sbc_rank_summary.csv"))
  write_sbc_rank_figure(ranks, file.path(root, "sbc_rank_histograms.pdf"))
  expected <- length(validation_models) * validation_profile("sbc")$replicates
  complete <- nrow(status) == expected
  pass <- complete && all(task_summary$pass_fraction >=
    validation_thresholds$task_pass_fraction_min) &&
    all(rank_summary$coverage95 >= validation_thresholds$sbc_coverage_min) &&
    all(rank_summary$rank_chisq_p >= 0.01)
  details <- c(
    paste0("completed_tasks=", nrow(status), "/", expected),
    paste0("minimum_task_pass_fraction=", min(task_summary$pass_fraction)),
    paste0("minimum_parameter_coverage=", min(rank_summary$coverage95)),
    paste0("minimum_rank_chisq_p=", min(rank_summary$rank_chisq_p))
  )
  marker <- write_gate_marker(pass, file.path(root, "gates"), "VALIDATION", details)
  message("Validation gate: ", if (pass) "PASS" else "FAIL", " (", marker, ")")
  if (!pass) stop("Validation gate failed; real-data fitting is blocked")
  invisible(TRUE)
}

assemble_final_report <- function(project_root) {
  root <- validation_result_root(project_root)
  if (!file.exists(file.path(root, "gates", "VALIDATION_PASS"))) {
    stop("VALIDATION_PASS is absent")
  }
  cells <- expand.grid(
    prior_profile = real_prior_profiles, model = validation_models,
    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
  )
  directories <- file.path(root, "real", cells$model, cells$prior_profile)
  if (any(!dir.exists(directories))) {
    stop("Some model/prior real-data results are missing")
  }
  summaries <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
    x <- utils::read.csv(file.path(directories[i], "posterior_summary_raw_scale.csv"))
    cbind(model = cells$model[i], prior_profile = cells$prior_profile[i], x)
  }))
  ppc <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
    x <- utils::read.csv(file.path(directories[i], "posterior_predictive_checks.csv"))
    cbind(model = cells$model[i], prior_profile = cells$prior_profile[i], x)
  }))
  loo_rows <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
    x <- utils::read.csv(file.path(directories[i], "subject_level_loo.csv"))
    cbind(model = cells$model[i], prior_profile = cells$prior_profile[i], x)
  }))
  atomic_write_csv(summaries, file.path(root, "real_posterior_comparison.csv"))
  atomic_write_csv(ppc, file.path(root, "real_ppc_comparison.csv"))
  atomic_write_csv(loo_rows, file.path(root, "real_loo_comparison.csv"))
  atomic_write_lines(c(
    "SSM validated analysis complete",
    paste0("timestamp=", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
    "Interpret model comparison together with convergence, PPC, prior sensitivity, and science.",
    "Do not select a model solely from in-sample fit."
  ), file.path(root, "FINAL_REPORT_COMPLETE.txt"))
  invisible(TRUE)
}
