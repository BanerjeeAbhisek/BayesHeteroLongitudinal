# Metrics and posterior summaries used by the manuscript pipeline.

stable_relative_scale <- function(x) {
  floor <- max(stats::median(abs(x[is.finite(x)])), 1) * 1e-8
  pmax(abs(x), floor)
}

discrepancy_metrics <- function(estimate, truth) {
  estimate <- as.numeric(estimate)
  truth <- as.numeric(truth)
  if (length(estimate) != length(truth)) {
    stop("Estimate and truth have different lengths")
  }
  keep <- is.finite(estimate) & is.finite(truth)
  estimate <- estimate[keep]
  truth <- truth[keep]
  if (!length(truth)) stop("No finite values available for discrepancy calculation")
  difference <- estimate - truth
  scale <- stable_relative_scale(truth)
  c(
    asd = mean(difference^2),
    asrb = mean((difference / scale)^2),
    aad = mean(abs(difference)),
    ard = mean(abs(difference) / scale)
  )
}

central_coverage <- function(draws, truth, probability = 0.95) {
  draws <- as.matrix(draws)
  truth <- as.numeric(truth)
  if (ncol(draws) != length(truth)) {
    stop("Posterior draws and truth have different parameter counts")
  }
  tail <- (1 - probability) / 2
  lower <- apply(draws, 2, stats::quantile, probs = tail, na.rm = TRUE)
  upper <- apply(draws, 2, stats::quantile, probs = 1 - tail, na.rm = TRUE)
  mean(lower <= truth & truth <= upper)
}

retained_draw_indices <- function(fit, burn = 0L, max_draws = 200L) {
  index <- retained_iterations(fit, burn)
  max_draws <- as.integer(max_draws)
  if (length(index) > max_draws) {
    index <- unique(round(seq(min(index), max(index), length.out = max_draws)))
  }
  index
}

draw_matrix_at <- function(fit, parameter, index) {
  if (!parameter %in% names(fit)) return(NULL)
  as_draw_matrix(fit[[parameter]], index)
}

posterior_theta_draws <- function(fit, data, index) {
  beta <- draw_matrix_at(fit, "beta", index)
  random <- draw_matrix_at(fit, "b", index)
  n <- nrow(data$data)
  ni <- ncol(data$data)
  if (is.null(beta) || is.null(random)) {
    stop("Fit does not contain beta and random-effect draws")
  }
  if (ncol(random) != n) {
    stop("The active M0-M3 fit must contain one random intercept per subject")
  }
  subject_mean <- beta %*% t(data$fixed.eff) + random
  theta <- subject_mean[, rep(seq_len(n), each = ni), drop = FALSE]
  serial <- draw_matrix_at(fit, "w", index)
  if (!is.null(serial)) {
    if (ncol(serial) != n * ni) stop("Serial-effect draw dimension is inconsistent")
    theta <- theta + serial
  }
  theta
}

average_true_covariance <- function(data) {
  covariance <- data$truth$covariance
  if (is.null(covariance) || !length(covariance)) {
    stop("Simulation object has no true covariance matrices")
  }
  Reduce(`+`, covariance) / length(covariance)
}

covariance_vector <- function(x) {
  x[lower.tri(x, diag = TRUE)]
}

posterior_average_covariance_draws <- function(fit, data, index, model) {
  model <- tolower(model)
  ni <- ncol(data$data)
  n <- nrow(data$data)
  result <- matrix(NA_real_, nrow = length(index), ncol = ni * (ni + 1L) / 2L)

  get_draw <- function(parameter, row) {
    draws <- draw_matrix_at(fit, parameter, index)
    if (is.null(draws)) NULL else draws[row, ]
  }

  cached <- lapply(names(fit), function(parameter) draw_matrix_at(fit, parameter, index))
  names(cached) <- names(fit)
  value <- function(parameter, row) {
    draws <- cached[[parameter]]
    if (is.null(draws)) NULL else draws[row, ]
  }

  for (row in seq_along(index)) {
    covariance <- matrix(0, ni, ni)
    if (model == "m0") {
      sigma_r <- value("sigma.r", row)[1]
      sigma_e <- value("sigma", row)[1]
      sigma_s <- value("sigma.s", row)
      rho <- value("rho", row)
      serial <- Reduce(`+`, Map(function(s, r) create.Hmat(ni, seq_len(ni), s, r),
                                sigma_s, rho)) / length(sigma_s)
      covariance <- sigma_r^2 + serial + diag(sigma_e^2, ni)
    } else if (model == "m1") {
      random_var <- mean((value("lambda.r", row) * value("tau.r", row)[1])^2)
      serial <- create.Hmat(ni, seq_len(ni), value("sigma.s", row)[1],
                            value("rho", row)[1])
      covariance <- random_var + serial + diag(value("sigma", row)[1]^2, ni)
    } else if (model == "m2") {
      random_var <- value("sigma.r", row)[1]^2
      local_sd <- value("lambda.s", row) * value("tau.s", row)[1]
      rho <- value("rho", row)
      serial <- Reduce(`+`, Map(function(s, r) create.Hmat(ni, seq_len(ni), s, r),
                                local_sd, rho)) / n
      covariance <- random_var + serial + diag(value("sigma", row)[1]^2, ni)
    } else if (model == "m3") {
      random_var <- mean((value("lambda.r", row) * value("tau.r", row)[1])^2)
      local_sd <- value("lambda.e", row) * value("tau.e", row)[1]
      rho <- value("rho", row)
      serial <- Reduce(`+`, Map(function(s, r) create.Hmat(ni, seq_len(ni), s, r),
                                local_sd, rho)) / n
      covariance <- random_var + serial
    } else {
      stop("Unknown model: ", model)
    }
    result[row, ] <- covariance_vector(covariance)
  }
  result
}

simulation_accuracy_row <- function(fit, data, model, burn = 0L,
                                    max_coverage_draws = 200L) {
  index <- retained_draw_indices(fit, burn, max_coverage_draws)
  theta_draws <- posterior_theta_draws(fit, data, index)
  theta_truth <- as.numeric(t(
    matrix(as.numeric(data$fixed.eff %*% data$truth$beta) + data$truth$random_effect,
           nrow = nrow(data$data), ncol = ncol(data$data)) + data$truth$serial_effect
  ))

  beta_draws <- draw_matrix_at(fit, "beta", index)
  beta_truth <- data$truth$beta
  nu_draws <- posterior_average_covariance_draws(fit, data, index, model)
  nu_truth <- covariance_vector(average_true_covariance(data))

  theta_metrics <- discrepancy_metrics(colMeans(theta_draws), theta_truth)
  beta_metrics <- discrepancy_metrics(colMeans(beta_draws), beta_truth)
  nu_metrics <- discrepancy_metrics(colMeans(nu_draws), nu_truth)

  output <- c(
    stats::setNames(theta_metrics, paste0("theta_", names(theta_metrics))),
    stats::setNames(nu_metrics, paste0("nu_", names(nu_metrics))),
    stats::setNames(beta_metrics, paste0("beta_", names(beta_metrics))),
    theta_coverage = central_coverage(theta_draws, theta_truth),
    nu_coverage = central_coverage(nu_draws, nu_truth),
    beta_coverage = central_coverage(beta_draws, beta_truth)
  )
  as.data.frame(as.list(output), check.names = FALSE)
}

summarize_accuracy_results <- function(results) {
  targets <- c("theta", "nu", "beta")
  metrics <- c("asd", "asrb", "aad", "ard")
  groups <- split(results, interaction(results$scenario, results$model, drop = TRUE))
  rows <- list()
  counter <- 1L
  for (group in groups) {
    for (target in targets) {
      for (metric in metrics) {
        column <- paste(target, metric, sep = "_")
        values <- group[[column]]
        rows[[counter]] <- data.frame(
          scenario = group$scenario[1],
          model = toupper(group$model[1]),
          target = target,
          metric = toupper(metric),
          q1 = unname(stats::quantile(values, 0.25, na.rm = TRUE)),
          mean = mean(values, na.rm = TRUE),
          q3 = unname(stats::quantile(values, 0.75, na.rm = TRUE)),
          sd = if (sum(is.finite(values)) > 1L) stats::sd(values, na.rm = TRUE) else NA_real_,
          coverage = mean(group[[paste0(target, "_coverage")]], na.rm = TRUE),
          replicates = nrow(group),
          row.names = NULL
        )
        counter <- counter + 1L
      }
    }
  }
  do.call(rbind, rows)
}
