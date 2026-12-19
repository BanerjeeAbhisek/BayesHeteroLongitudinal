assert_longitudinal_data <- function(data) {
  if (!is.list(data) || is.null(data$data) || is.null(data$fixed.eff)) {
    stop("Expected a list with data and fixed.eff")
  }
  y <- as.matrix(data$data)
  x <- as.matrix(data$fixed.eff)
  if (!is.numeric(y) || !is.numeric(x) || any(!is.finite(y)) || any(!is.finite(x))) {
    stop("Outcome and design matrices must be finite numeric matrices")
  }
  if (nrow(y) != nrow(x)) stop("Outcome and design matrices have different subjects")
  if (nrow(y) < 3L || ncol(y) < 2L) stop("At least 3 subjects and 2 visits are required")
  if (qr(x)$rank < ncol(x)) stop("The fixed-effect design matrix is rank deficient")
  invisible(TRUE)
}

prepare_analysis_data <- function(data, standardize = TRUE, prior_profile = "primary") {
  assert_longitudinal_data(data)
  y_raw <- as.matrix(data$data)
  x_raw <- as.matrix(data$fixed.eff)
  p <- ncol(x_raw)
  intercept <- which(vapply(seq_len(p), function(j) {
    max(abs(x_raw[, j] - 1)) < 1e-12
  }, logical(1)))
  if (!length(intercept)) stop("A column of ones is required in fixed.eff")
  intercept <- intercept[1]

  x_center <- rep(0, p)
  x_scale <- rep(1, p)
  y_center <- 0
  y_scale <- 1
  x <- x_raw
  y <- y_raw

  if (isTRUE(standardize)) {
    non_intercept <- setdiff(seq_len(p), intercept)
    x_center[non_intercept] <- colMeans(x_raw[, non_intercept, drop = FALSE])
    x_scale[non_intercept] <- apply(x_raw[, non_intercept, drop = FALSE], 2, stats::sd)
    if (any(!is.finite(x_scale[non_intercept])) || any(x_scale[non_intercept] <= 0)) {
      stop("Every non-intercept predictor must vary")
    }
    x[, non_intercept] <- sweep(
      sweep(x_raw[, non_intercept, drop = FALSE], 2, x_center[non_intercept], "-"),
      2, x_scale[non_intercept], "/"
    )
    y_center <- mean(y_raw)
    y_scale <- stats::sd(as.numeric(y_raw))
    if (!is.finite(y_scale) || y_scale <= 0) stop("Outcome must vary")
    y <- (y_raw - y_center) / y_scale
  }

  prior <- validation_prior(prior_profile)
  list(
    stan_data = list(
      N = nrow(y), T = ncol(y), P = ncol(x),
      X = unname(x), y = unname(y),
      prior_beta_sd = prior$beta_sd,
      prior_scale_sd = prior$scale_sd,
      prior_rho_raw_sd = prior$rho_raw_sd,
      prior_nu_rate = prior$nu_rate
    ),
    raw = data,
    transform = list(
      standardized = isTRUE(standardize), intercept = intercept,
      x_center = x_center, x_scale = x_scale,
      y_center = y_center, y_scale = y_scale,
      coefficient_names = colnames(x_raw) %||% paste0("beta_", seq_len(p)),
      prior_profile = prior_profile
    )
  )
}

truth_to_standardized <- function(truth, transform) {
  beta <- as.numeric(truth$beta)
  intercept <- transform$intercept
  non_intercept <- setdiff(seq_along(beta), intercept)
  beta_std <- beta
  beta_std[non_intercept] <- beta[non_intercept] *
    transform$x_scale[non_intercept] / transform$y_scale
  beta_std[intercept] <- (
    beta[intercept] + sum(beta[non_intercept] * transform$x_center[non_intercept]) -
      transform$y_center
  ) / transform$y_scale
  output <- truth
  output$beta <- beta_std
  output$tau_b <- truth$tau_b / transform$y_scale
  output$sigma_ar <- truth$sigma_ar / transform$y_scale
  output
}

unstandardize_draws <- function(draws, transform) {
  output <- as.data.frame(draws, check.names = FALSE)
  p <- length(transform$x_center)
  beta_names <- paste0("beta[", seq_len(p), "]")
  if (!all(beta_names %in% names(output))) stop("Posterior draws omit beta")
  beta_std <- as.matrix(output[, beta_names, drop = FALSE])
  intercept <- transform$intercept
  non_intercept <- setdiff(seq_len(p), intercept)
  beta_raw <- beta_std
  beta_raw[, non_intercept] <- sweep(
    beta_std[, non_intercept, drop = FALSE], 2,
    transform$y_scale / transform$x_scale[non_intercept], "*"
  )
  beta_raw[, intercept] <- transform$y_center + transform$y_scale * beta_std[, intercept] -
    as.numeric(beta_raw[, non_intercept, drop = FALSE] %*%
      transform$x_center[non_intercept])
  output[, beta_names] <- beta_raw
  if ("tau_b" %in% names(output)) output$tau_b <- output$tau_b * transform$y_scale
  if ("sigma_ar" %in% names(output)) output$sigma_ar <- output$sigma_ar * transform$y_scale
  b_names <- grep("^b\\[[0-9]+\\]$", names(output), value = TRUE)
  if (length(b_names)) output[, b_names] <- output[, b_names, drop = FALSE] * transform$y_scale
  output
}
