# Shared numerical utilities for the recovered samplers.

clamp_correlation <- function(rho, lower = -0.995, upper = 0.995) {
  if (!is.finite(rho)) {
    return(0)
  }
  min(max(rho, lower), upper)
}

propose_bounded_rw <- function(current, step, lower, upper) {
  stopifnot(is.finite(current), is.finite(step), step > 0, lower < upper)
  proposal <- current + stats::runif(1, -step, step)
  while (proposal < lower || proposal > upper) {
    if (proposal < lower) {
      proposal <- lower + (lower - proposal)
    }
    if (proposal > upper) {
      proposal <- upper - (proposal - upper)
    }
  }
  proposal
}

mh_accept <- function(log_ratio) {
  if (!is.finite(log_ratio)) {
    return(is.infinite(log_ratio) && log_ratio > 0)
  }
  log(stats::runif(1)) < min(0, log_ratio)
}

logspace_add <- function(log_x, log_y) {
  if (is.infinite(log_x) && log_x < 0) return(log_y)
  if (is.infinite(log_y) && log_y < 0) return(log_x)
  maximum <- max(log_x, log_y)
  maximum + log(exp(log_x - maximum) + exp(log_y - maximum))
}

logspace_subtract <- function(log_x, log_y) {
  if (is.infinite(log_y) && log_y < 0) return(log_x)
  if (!is.finite(log_x) || log_y > log_x) {
    stop("Invalid log-space subtraction")
  }
  if (identical(log_x, log_y)) return(-Inf)
  log_x + log1p(-exp(log_y - log_x))
}

standard_normal_interval_logmass <- function(lower, upper) {
  if (!is.finite(lower) || !is.finite(upper) || lower >= upper) {
    stop("Truncated-normal limits must be finite and ordered")
  }
  if (lower >= 0) {
    return(logspace_subtract(
      stats::pnorm(lower, lower.tail = FALSE, log.p = TRUE),
      stats::pnorm(upper, lower.tail = FALSE, log.p = TRUE)
    ))
  }
  if (upper <= 0) {
    return(logspace_subtract(
      stats::pnorm(upper, log.p = TRUE),
      stats::pnorm(lower, log.p = TRUE)
    ))
  }
  log(stats::pnorm(upper) - stats::pnorm(lower))
}

draw_standard_truncated_normal <- function(lower, upper) {
  if (lower >= 0) {
    log_survival_lower <- stats::pnorm(lower, lower.tail = FALSE, log.p = TRUE)
    log_survival_upper <- stats::pnorm(upper, lower.tail = FALSE, log.p = TRUE)
    log_mass <- logspace_subtract(log_survival_lower, log_survival_upper)
    log_probability <- logspace_add(
      log_survival_upper,
      log(stats::runif(1)) + log_mass
    )
    return(stats::qnorm(log_probability, lower.tail = FALSE, log.p = TRUE))
  }
  if (upper <= 0) {
    return(-draw_standard_truncated_normal(-upper, -lower))
  }
  probability <- stats::runif(
    1, stats::pnorm(lower), stats::pnorm(upper)
  )
  stats::qnorm(probability)
}

draw_truncated_normal <- function(mean, sd, lower, upper,
                                  exclude_lower = NULL,
                                  exclude_upper = NULL) {
  if (!is.finite(mean) || !is.finite(sd) || sd <= 0 ||
      !is.finite(lower) || !is.finite(upper) || lower >= upper) {
    stop("Invalid truncated-normal parameters")
  }
  standard_lower <- (lower - mean) / sd
  standard_upper <- (upper - mean) / sd
  if (is.null(exclude_lower) && is.null(exclude_upper)) {
    return(mean + sd * draw_standard_truncated_normal(
      standard_lower, standard_upper
    ))
  }
  if (is.null(exclude_lower) || is.null(exclude_upper) ||
      exclude_lower <= lower || exclude_upper >= upper ||
      exclude_lower >= exclude_upper) {
    stop("Invalid truncated-normal exclusion interval")
  }

  left_lower <- standard_lower
  left_upper <- (exclude_lower - mean) / sd
  right_lower <- (exclude_upper - mean) / sd
  right_upper <- standard_upper
  log_left <- standard_normal_interval_logmass(left_lower, left_upper)
  log_right <- standard_normal_interval_logmass(right_lower, right_upper)
  log_total <- logspace_add(log_left, log_right)
  if (stats::runif(1) < exp(log_left - log_total)) {
    draw <- draw_standard_truncated_normal(left_lower, left_upper)
  } else {
    draw <- draw_standard_truncated_normal(right_lower, right_upper)
  }
  mean + sd * draw
}

draw_truncated_gamma <- function(shape, rate, lower = 0, upper) {
  if (!is.finite(shape) || shape <= 0 || !is.finite(rate) || rate <= 0 ||
      !is.finite(lower) || lower < 0 || !is.finite(upper) || lower >= upper) {
    stop("Invalid truncated-gamma parameters")
  }
  distribution_mean <- shape / rate
  if (upper <= distribution_mean) {
    log_cdf_lower <- stats::pgamma(lower, shape = shape, rate = rate,
                                   log.p = TRUE)
    log_cdf_upper <- stats::pgamma(upper, shape = shape, rate = rate,
                                   log.p = TRUE)
    log_mass <- logspace_subtract(log_cdf_upper, log_cdf_lower)
    log_probability <- logspace_add(
      log_cdf_lower, log(stats::runif(1)) + log_mass
    )
    return(stats::qgamma(log_probability, shape = shape, rate = rate,
                         log.p = TRUE))
  }
  log_survival_lower <- stats::pgamma(
    lower, shape = shape, rate = rate, lower.tail = FALSE, log.p = TRUE
  )
  log_survival_upper <- stats::pgamma(
    upper, shape = shape, rate = rate, lower.tail = FALSE, log.p = TRUE
  )
  log_mass <- logspace_subtract(log_survival_lower, log_survival_upper)
  log_probability <- logspace_add(
    log_survival_upper, log(stats::runif(1)) + log_mass
  )
  stats::qgamma(log_probability, shape = shape, rate = rate,
                lower.tail = FALSE, log.p = TRUE)
}

draw_truncated_inverse_gamma_sqrt <- function(shape, rate, lower, upper) {
  inverse_draw <- draw_truncated_gamma(
    shape = shape, rate = rate,
    lower = 1 / upper^2, upper = 1 / lower^2
  )
  1 / sqrt(inverse_draw)
}

gig_log_density_on_log_scale <- function(log_x, lambda, chi, psi) {
  lambda * log_x - 0.5 * (chi * exp(-log_x) + psi * exp(log_x))
}

draw_truncated_gig_sqrt <- function(current, lambda, chi, psi,
                                    lower, upper, rejection_attempts = 100L) {
  if (!is.finite(current) || !is.finite(lambda) || !is.finite(chi) || chi < 0 ||
      !is.finite(psi) || psi <= 0 || !is.finite(lower) || lower <= 0 ||
      !is.finite(upper) || lower >= upper) {
    stop("Invalid truncated-GIG parameters")
  }
  for (attempt in seq_len(as.integer(rejection_attempts))) {
    candidate <- sqrt(GIGrvg::rgig(
      1, lambda = lambda, chi = max(chi, .Machine$double.xmin), psi = psi
    ))
    if (is.finite(candidate) && candidate >= lower && candidate <= upper) {
      return(candidate)
    }
  }

  # Rejection can become arbitrarily slow when nearly all GIG mass lies beyond
  # the numerical guardrails. A bounded slice update has the same truncated
  # conditional as its invariant distribution and always completes.
  log_lower <- 2 * log(lower)
  log_upper <- 2 * log(upper)
  current_log <- min(max(2 * log(current), log_lower), log_upper)
  discriminant <- sqrt(lambda^2 + max(chi, .Machine$double.xmin) * psi)
  mode_x <- if (lambda >= 0) {
    (lambda + discriminant) / psi
  } else {
    max(chi, .Machine$double.xmin) / (discriminant - lambda)
  }
  mode_log <- min(max(log(mode_x), log_lower), log_upper)
  target <- function(value) {
    gig_log_density_on_log_scale(
      value, lambda, max(chi, .Machine$double.xmin), psi
    )
  }
  slice_level <- target(current_log) + log(stats::runif(1))
  left <- if (mode_log <= log_lower || target(log_lower) >= slice_level) {
    log_lower
  } else {
    stats::uniroot(function(value) target(value) - slice_level,
                   c(log_lower, mode_log))$root
  }
  right <- if (mode_log >= log_upper || target(log_upper) >= slice_level) {
    log_upper
  } else {
    stats::uniroot(function(value) target(value) - slice_level,
                   c(mode_log, log_upper))$root
  }
  sqrt(exp(stats::runif(1, left, right)))
}

h.mat <- function(ni, tt = seq_len(ni), rho) {
  rho <- clamp_correlation(rho)
  lag <- abs(outer(tt, tt, "-"))
  rho^lag
}

create.Hmat <- function(ni, tt = seq_len(ni), sd, rho) {
  if (!is.finite(sd) || sd <= 0) {
    stop("AR innovation standard deviation must be positive and finite")
  }
  rho <- clamp_correlation(rho)
  sd^2 * h.mat(ni, tt, rho) / (1 - rho^2)
}

get.rho.est <- function(data) {
  data <- as.matrix(data)
  apply(data, 1, function(x) {
    if (length(x) < 2L || stats::sd(x) == 0 || any(!is.finite(x))) {
      return(0)
    }
    estimate <- as.numeric(stats::acf(x, plot = FALSE, lag.max = 1)$acf[2])
    clamp_correlation(estimate)
  })
}

safe_initial_rho <- function(data) {
  estimates <- get.rho.est(data)
  clamp_correlation(mean(estimates[is.finite(estimates)], na.rm = TRUE), -0.9, 0.9)
}

safe_rho_sd <- function(data) {
  estimate <- stats::sd(get.rho.est(data), na.rm = TRUE)
  if (!is.finite(estimate) || estimate < 0.05) 0.1 else estimate
}

assert_model_data <- function(data) {
  required <- c("data", "fixed.eff")
  missing <- setdiff(required, names(data))
  if (length(missing)) {
    stop("Model data is missing: ", paste(missing, collapse = ", "))
  }
  y <- as.matrix(data$data)
  x <- as.matrix(data$fixed.eff)
  if (nrow(y) != nrow(x)) {
    stop("Response and fixed-effect matrices have different subject counts")
  }
  if (nrow(y) < 2L || ncol(y) < 2L) {
    stop("At least two subjects and two visits are required")
  }
  if (any(!is.finite(y)) || any(!is.finite(x))) {
    stop("Model matrices must be finite and complete")
  }
  if (qr(x)$rank < ncol(x)) {
    stop("Fixed-effect design matrix is rank deficient")
  }
  invisible(TRUE)
}

model_iteration_count <- function(fit) {
  if (is.null(fit$beta) || length(dim(fit$beta)) < 2L) {
    stop("Fit object has no valid beta draw array")
  }
  dim(fit$beta)[1]
}

retained_iterations <- function(fit, burn = 0L) {
  total <- model_iteration_count(fit)
  burn <- as.integer(burn)
  if (burn < 0L || burn >= total) {
    stop("burn must be between 0 and n_iter - 1")
  }
  seq.int(burn + 1L, total)
}
