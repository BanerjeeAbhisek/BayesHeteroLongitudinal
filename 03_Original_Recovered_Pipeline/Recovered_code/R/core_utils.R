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
