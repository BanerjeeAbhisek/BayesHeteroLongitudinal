# Diagnostics shared by all recovered models. These replace the incompatible
# copied mcmc.diagnostics.m* functions in the abandoned branches.

as_draw_matrix <- function(x, keep) {
  dims <- dim(x)
  if (is.null(dims)) {
    return(matrix(x[keep], ncol = 1L))
  }
  if (length(dims) == 2L) {
    return(x[keep, , drop = FALSE])
  }
  if (length(dims) == 3L) {
    selected <- x[keep, , 1L, drop = FALSE]
    return(matrix(selected, nrow = length(keep), ncol = dims[2L]))
  }
  stop("Unsupported draw-array dimension: ", length(dims))
}

parameter_draws <- function(fit, parameter, burn = 0L) {
  if (!parameter %in% names(fit)) {
    return(NULL)
  }
  as_draw_matrix(fit[[parameter]], retained_iterations(fit, burn))
}

fitted_components <- function(fit, data, burn = 0L) {
  beta_draws <- parameter_draws(fit, "beta", burn)
  b_draws <- parameter_draws(fit, "b", burn)
  beta_mean <- colMeans(beta_draws)
  b_mean <- colMeans(b_draws)
  n <- nrow(data$data)
  ni <- ncol(data$data)
  fitted <- matrix(rep(as.numeric(data$fixed.eff %*% beta_mean) + b_mean, each = ni),
                   nrow = n, byrow = TRUE)
  w_mean <- NULL
  if (!is.null(fit$w)) {
    w_mean <- colMeans(parameter_draws(fit, "w", burn))
    fitted <- fitted + matrix(w_mean, nrow = n, byrow = TRUE)
  }
  list(beta = beta_mean, b = b_mean, w = w_mean, fitted = fitted)
}

fit_metric_frame <- function(data, components, true_beta = NULL) {
  observed_cov <- stats::cov(data$data)
  fitted_cov <- stats::cov(components$fitted)
  lower <- lower.tri(observed_cov, diag = TRUE)
  cov_error <- observed_cov[lower] - fitted_cov[lower]
  cov_scale <- pmax(abs(observed_cov[lower]), 1e-8)

  metrics <- c(
    outcome_msd = mean((data$data - components$fitted)^2),
    covariance_msd = mean(cov_error^2),
    covariance_msrd = mean((cov_error / cov_scale)^2)
  )
  if (!is.null(true_beta)) {
    if (length(true_beta) != length(components$beta)) {
      stop("true_beta has the wrong length")
    }
    nonzero <- abs(true_beta) > sqrt(.Machine$double.eps)
    metrics <- c(
      metrics,
      beta_msd = mean((components$beta - true_beta)^2),
      beta_msrd = mean(((components$beta[nonzero] - true_beta[nonzero]) /
                          true_beta[nonzero])^2)
    )
  }
  data.frame(metric = names(metrics), value = as.numeric(metrics), row.names = NULL)
}

hyperparameter_names <- function(fit) {
  candidates <- c(
    "sigma.r", "sigma.s", "sigma", "lambda.r", "lambda.s", "lambda.e",
    "alpha.r", "alpha.s", "alpha.e", "gamma.r", "gamma.s", "gamma.e",
    "tau.r", "tau.s", "tau.e", "rho", "M.r", "M.s", "M.e"
  )
  intersect(candidates, names(fit))
}

summarize_draw_matrix <- function(draws, parameter) {
  flattened <- as.numeric(draws)
  data.frame(
    parameter = parameter,
    mean = mean(flattened),
    sd = stats::sd(flattened),
    q025 = unname(stats::quantile(flattened, 0.025)),
    median = unname(stats::quantile(flattened, 0.5)),
    q975 = unname(stats::quantile(flattened, 0.975)),
    row.names = NULL
  )
}

summarize_fit <- function(fit, data, burn = 0L, true_beta = NULL) {
  components <- fitted_components(fit, data, burn)
  beta_draws <- parameter_draws(fit, "beta", burn)
  coefficients <- data.frame(
    term = colnames(data$fixed.eff) %||% paste0("beta_", seq_len(ncol(beta_draws))),
    mean = colMeans(beta_draws),
    sd = apply(beta_draws, 2, stats::sd),
    q025 = apply(beta_draws, 2, stats::quantile, 0.025),
    median = apply(beta_draws, 2, stats::quantile, 0.5),
    q975 = apply(beta_draws, 2, stats::quantile, 0.975),
    row.names = NULL
  )
  hyper <- do.call(rbind, lapply(hyperparameter_names(fit), function(name) {
    summarize_draw_matrix(parameter_draws(fit, name, burn), name)
  }))
  list(
    coefficients = coefficients,
    hyperparameters = hyper,
    metrics = fit_metric_frame(data, components, true_beta),
    fitted = components$fitted
  )
}

`%||%` <- function(x, y) if (is.null(x)) y else x

combine_bundle_draws <- function(bundle, parameter, burn = 0L) {
  draws <- lapply(bundle, parameter_draws, parameter = parameter, burn = burn)
  draws <- Filter(Negate(is.null), draws)
  if (!length(draws)) NULL else do.call(rbind, draws)
}

summarize_chain_bundle <- function(bundle, data, burn = 0L, true_beta = NULL) {
  if (!inherits(bundle, "ssm_chain_bundle") || !length(bundle)) {
    stop("Expected a nonempty ssm_chain_bundle")
  }
  beta_draws <- combine_bundle_draws(bundle, "beta", burn)
  b_draws <- combine_bundle_draws(bundle, "b", burn)
  beta_mean <- colMeans(beta_draws)
  b_mean <- colMeans(b_draws)
  n <- nrow(data$data)
  ni <- ncol(data$data)
  fitted <- matrix(rep(as.numeric(data$fixed.eff %*% beta_mean) + b_mean, each = ni),
                   nrow = n, byrow = TRUE)
  w_draws <- combine_bundle_draws(bundle, "w", burn)
  if (!is.null(w_draws)) {
    fitted <- fitted + matrix(colMeans(w_draws), nrow = n, byrow = TRUE)
  }
  components <- list(beta = beta_mean, b = b_mean, fitted = fitted)

  coefficients <- data.frame(
    term = colnames(data$fixed.eff) %||% paste0("beta_", seq_len(ncol(beta_draws))),
    mean = colMeans(beta_draws),
    sd = apply(beta_draws, 2, stats::sd),
    q025 = apply(beta_draws, 2, stats::quantile, 0.025),
    median = apply(beta_draws, 2, stats::quantile, 0.5),
    q975 = apply(beta_draws, 2, stats::quantile, 0.975),
    row.names = NULL
  )
  parameters <- unique(unlist(lapply(bundle, hyperparameter_names)))
  hyper <- do.call(rbind, lapply(parameters, function(name) {
    summarize_draw_matrix(combine_bundle_draws(bundle, name, burn), name)
  }))
  list(
    coefficients = coefficients,
    hyperparameters = hyper,
    metrics = fit_metric_frame(data, components, true_beta),
    fitted = fitted
  )
}

gelman_rhat <- function(chain_matrix) {
  chain_matrix <- as.matrix(chain_matrix)
  n <- nrow(chain_matrix)
  m <- ncol(chain_matrix)
  if (n < 2L || m < 2L) {
    return(NA_real_)
  }
  within <- mean(apply(chain_matrix, 2, stats::var))
  between <- n * stats::var(colMeans(chain_matrix))
  if (!is.finite(within) || within <= 0) {
    return(NA_real_)
  }
  sqrt((((n - 1) / n) * within + between / n) / within)
}

bundle_rhat <- function(bundle, burn = 0L) {
  if (length(bundle) < 2L) {
    return(data.frame(parameter = character(), rhat = numeric()))
  }
  targets <- c("beta", "sigma.r", "sigma.s", "sigma", "alpha.r", "alpha.s",
               "alpha.e", "tau.r", "tau.s", "tau.e", "rho")
  rows <- list()
  index <- 1L
  for (parameter in targets) {
    chain_draws <- lapply(bundle, parameter_draws, parameter = parameter, burn = burn)
    if (any(vapply(chain_draws, is.null, logical(1)))) next
    variables <- min(vapply(chain_draws, ncol, integer(1)))
    variables <- min(variables, if (parameter == "beta") variables else 3L)
    for (j in seq_len(variables)) {
      series <- do.call(cbind, lapply(chain_draws, function(x) x[, j]))
      rows[[index]] <- data.frame(
        parameter = if (variables == 1L) parameter else paste0(parameter, "[", j, "]"),
        rhat = gelman_rhat(series)
      )
      index <- index + 1L
    }
  }
  if (!length(rows)) data.frame(parameter = character(), rhat = numeric()) else do.call(rbind, rows)
}

trace_series <- function(fit, burn = 0L) {
  preferred <- c("beta", "b", "sigma.r", "sigma.s", "sigma", "lambda.r",
                 "lambda.s", "lambda.e", "alpha.r", "alpha.s", "alpha.e",
                 "gamma.r", "gamma.s", "gamma.e", "tau.r", "tau.s", "tau.e", "rho")
  output <- list()
  for (parameter in intersect(preferred, names(fit))) {
    draws <- parameter_draws(fit, parameter, burn)
    count <- if (parameter == "beta") ncol(draws) else min(ncol(draws), 2L)
    for (j in seq_len(count)) {
      label <- if (ncol(draws) == 1L) parameter else paste0(parameter, "[", j, "]")
      output[[label]] <- draws[, j]
    }
  }
  output
}

plot_chain_bundle <- function(bundle, file, burn = 0L) {
  grDevices::pdf(file, width = 10, height = 7)
  on.exit(grDevices::dev.off(), add = TRUE)
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  for (chain_index in seq_along(bundle)) {
    series <- trace_series(bundle[[chain_index]], burn)
    for (label in names(series)) {
      x <- series[[label]]
      graphics::par(mfrow = c(1, 2), mar = c(4, 4, 3, 1))
      graphics::plot(x, type = "l", col = "#1f4e79", xlab = "retained iteration",
                     ylab = label, main = paste("Chain", chain_index, "trace"))
      graphics::hist(x, breaks = "FD", col = "#d9eaf7", border = "white",
                     xlab = label, main = paste("Chain", chain_index, "marginal"))
    }
  }
  invisible(file)
}

write_analysis_outputs <- function(bundle, data, output_dir, burn = 0L, true_beta = NULL) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  summary <- summarize_chain_bundle(bundle, data, burn, true_beta)
  utils::write.csv(summary$coefficients, file.path(output_dir, "coefficients.csv"), row.names = FALSE)
  utils::write.csv(summary$hyperparameters, file.path(output_dir, "hyperparameters.csv"), row.names = FALSE)
  utils::write.csv(summary$metrics, file.path(output_dir, "fit_metrics.csv"), row.names = FALSE)
  utils::write.csv(bundle_rhat(bundle, burn), file.path(output_dir, "rhat.csv"), row.names = FALSE)
  utils::write.csv(summary$fitted, file.path(output_dir, "fitted_mean.csv"), row.names = FALSE)
  plot_chain_bundle(bundle, file.path(output_dir, "diagnostics.pdf"), burn)
  invisible(summary)
}
