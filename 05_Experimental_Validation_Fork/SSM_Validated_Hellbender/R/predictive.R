longitudinal_statistics <- function(y) {
  y <- as.matrix(y)
  lag_correlation <- if (ncol(y) > 1L) {
    stats::cor(as.numeric(y[, -ncol(y), drop = FALSE]),
               as.numeric(y[, -1, drop = FALSE]))
  } else NA_real_
  c(
    overall_mean = mean(y),
    overall_sd = stats::sd(as.numeric(y)),
    q10 = unname(stats::quantile(y, 0.10)),
    median = unname(stats::quantile(y, 0.50)),
    q90 = unname(stats::quantile(y, 0.90)),
    mean_within_subject_sd = mean(apply(y, 1, stats::sd)),
    sd_subject_means = stats::sd(rowMeans(y)),
    lag1_correlation = lag_correlation,
    stats::setNames(colMeans(y), paste0("visit_mean_", seq_len(ncol(y))))
  )
}

prior_predictive_check <- function(model, analysis, prior_profile = "primary",
                                   draws = prior_predictive_draws,
                                   seed = 20260821L) {
  set.seed(as.integer(seed))
  y_observed <- as.matrix(analysis$raw$data)
  x_std <- analysis$stan_data$X
  n <- nrow(x_std)
  visits <- ncol(y_observed)
  replicated <- matrix(NA_real_, as.integer(draws), length(longitudinal_statistics(y_observed)))
  colnames(replicated) <- names(longitudinal_statistics(y_observed))
  for (draw in seq_len(nrow(replicated))) {
    truth <- draw_sbc_truth(model, prior_profile)
    if (model == "gaussian_ar1") {
      b <- stats::rnorm(n, 0, truth$tau_b)
    } else {
      b <- truth$tau_b * stats::rt(n, df = truth$nu)
    }
    covariance <- truth$sigma_ar^2 * ar1_correlation(visits, truth$rho)
    mu <- as.numeric(x_std %*% truth$beta) + b
    errors <- matrix(stats::rnorm(n * visits), n, visits) %*% chol(covariance)
    y_standardized <- matrix(mu, n, visits) + errors
    y_raw <- analysis$transform$y_center + analysis$transform$y_scale * y_standardized
    replicated[draw, ] <- longitudinal_statistics(y_raw)
  }
  observed <- longitudinal_statistics(y_observed)
  data.frame(
    statistic = names(observed), observed = as.numeric(observed),
    prior_predictive_median = apply(replicated, 2, stats::median),
    prior_predictive_q025 = apply(replicated, 2, stats::quantile, 0.025),
    prior_predictive_q975 = apply(replicated, 2, stats::quantile, 0.975),
    observed_inside_95 = observed >= apply(replicated, 2, stats::quantile, 0.025) &
      observed <= apply(replicated, 2, stats::quantile, 0.975)
  )
}

posterior_predictive_check <- function(fit, model, analysis, draws = 500L,
                                       seed = 20260821L) {
  set.seed(as.integer(seed))
  posterior <- posterior_draw_frame(
    fit, model, analysis, include_local = TRUE, raw_scale = TRUE
  )
  draw_ids <- sample(seq_len(nrow(posterior)), min(as.integer(draws), nrow(posterior)))
  x <- as.matrix(analysis$raw$fixed.eff)
  y <- as.matrix(analysis$raw$data)
  n <- nrow(y)
  visits <- ncol(y)
  beta_names <- paste0("beta[", seq_len(ncol(x)), "]")
  b_names <- paste0("b[", seq_len(n), "]")
  replicated <- matrix(NA_real_, length(draw_ids), length(longitudinal_statistics(y)))
  colnames(replicated) <- names(longitudinal_statistics(y))
  for (j in seq_along(draw_ids)) {
    row <- posterior[draw_ids[j], , drop = FALSE]
    beta <- as.numeric(row[, beta_names])
    b <- as.numeric(row[, b_names])
    covariance <- as.numeric(row$sigma_ar)^2 *
      ar1_correlation(visits, as.numeric(row$rho))
    mu <- as.numeric(x %*% beta) + b
    errors <- matrix(stats::rnorm(n * visits), n, visits) %*% chol(covariance)
    y_rep <- matrix(mu, n, visits) + errors
    replicated[j, ] <- longitudinal_statistics(y_rep)
  }
  observed <- longitudinal_statistics(y)
  summary <- data.frame(
    statistic = names(observed),
    observed = as.numeric(observed),
    replicated_mean = colMeans(replicated),
    replicated_q025 = apply(replicated, 2, stats::quantile, 0.025),
    replicated_q975 = apply(replicated, 2, stats::quantile, 0.975),
    bayesian_p = colMeans(sweep(replicated, 2, observed, ">="))
  )
  list(summary = summary, replicated = replicated)
}

subject_level_loo <- function(fit) {
  draws <- fit$draws(variables = "log_lik", format = "draws_array")
  dimensions <- dim(draws)
  log_lik <- posterior::as_draws_matrix(draws)
  chain_id <- rep(seq_len(dimensions[2]), each = dimensions[1])
  relative_efficiency <- loo::relative_eff(exp(log_lik), chain_id = chain_id)
  loo::loo(log_lik, r_eff = relative_efficiency)
}

write_real_outputs <- function(fit, model, analysis, settings, output_dir) {
  draws <- posterior_draw_frame(fit, model, analysis, include_local = FALSE, raw_scale = TRUE)
  parameters <- grep("^(beta\\[|tau_b$|sigma_ar$|rho$|nu$)", names(draws), value = TRUE)
  summary <- do.call(rbind, lapply(parameters, function(parameter) {
    x <- as.numeric(draws[[parameter]])
    interval <- stats::quantile(x, c(0.025, 0.5, 0.975), names = FALSE)
    data.frame(
      parameter = parameter, mean = mean(x), sd = stats::sd(x),
      q025 = interval[1], median = interval[2], q975 = interval[3]
    )
  }))
  atomic_write_csv(summary, file.path(output_dir, "posterior_summary_raw_scale.csv"))

  ppc <- posterior_predictive_check(
    fit, model, analysis, draws = settings$ppc_draws,
    seed = 20260821L + match(model, validation_models)
  )
  atomic_write_csv(ppc$summary, file.path(output_dir, "posterior_predictive_checks.csv"))

  grDevices::pdf(file.path(output_dir, "posterior_predictive_checks.pdf"), width = 9, height = 6)
  old <- graphics::par(no.readonly = TRUE)
  on.exit({graphics::par(old); grDevices::dev.off()}, add = TRUE)
  positions <- seq_len(nrow(ppc$summary))
  graphics::plot(
    positions, ppc$summary$observed, pch = 19, col = "#b22222",
    xaxt = "n", xlab = "", ylab = "statistic value",
    ylim = range(c(ppc$summary$observed, ppc$summary$replicated_q025,
                  ppc$summary$replicated_q975)),
    main = paste("Posterior predictive checks:", model)
  )
  graphics::arrows(
    positions, ppc$summary$replicated_q025,
    positions, ppc$summary$replicated_q975,
    angle = 90, code = 3, length = 0.04, col = "#1f4e79"
  )
  graphics::points(positions, ppc$summary$replicated_mean, pch = 4, col = "#1f4e79")
  graphics::axis(1, at = positions, labels = ppc$summary$statistic, las = 2, cex.axis = 0.7)
  graphics::legend("topright", c("observed", "replicated mean and 95% interval"),
                   pch = c(19, 4), col = c("#b22222", "#1f4e79"), bty = "n")
  grDevices::dev.off()
  on.exit(NULL, add = FALSE)

  trace_draws <- posterior::as_draws_df(
    fit$draws(variables = global_parameter_names(model))
  )
  trace_parameters <- grep("^(beta\\[|tau_b$|sigma_ar$|rho$|nu$)",
                           names(trace_draws), value = TRUE)
  grDevices::pdf(file.path(output_dir, "global_trace_and_marginal.pdf"), width = 10, height = 7)
  for (parameter in trace_parameters) {
    graphics::par(mfrow = c(1, 2), mar = c(4, 4, 3, 1))
    values <- range(trace_draws[[parameter]])
    graphics::plot(NA, xlim = range(trace_draws$.iteration), ylim = values,
                   xlab = "iteration", ylab = parameter, main = "chain traces")
    colors <- c("#1b9e77", "#d95f02", "#7570b3", "#e7298a")
    for (chain in sort(unique(trace_draws$.chain))) {
      keep <- trace_draws$.chain == chain
      graphics::lines(trace_draws$.iteration[keep], trace_draws[[parameter]][keep],
                      col = colors[chain])
    }
    graphics::hist(trace_draws[[parameter]], breaks = "FD", col = "#d9eaf7",
                   border = "white", xlab = parameter, main = "pooled marginal")
  }
  grDevices::dev.off()

  loo_result <- subject_level_loo(fit)
  loo_table <- as.data.frame(loo_result$estimates)
  loo_table$quantity <- rownames(loo_table)
  rownames(loo_table) <- NULL
  loo_table <- loo_table[, c("quantity", setdiff(names(loo_table), "quantity"))]
  atomic_write_csv(loo_table, file.path(output_dir, "subject_level_loo.csv"))
  invisible(list(summary = summary, ppc = ppc$summary, loo = loo_result))
}
