ar1_correlation <- function(visits, rho) {
  index <- seq_len(as.integer(visits))
  outer(index, index, function(i, j) rho^abs(i - j))
}

validation_truth <- function(model, scenario = "easy") {
  model <- match.arg(model, validation_models)
  scenario <- match.arg(
    scenario,
    c("easy", "high_correlation", "weak_random_effect")
  )
  truth <- list(
    beta = c(0.2, 0.6, -0.4), tau_b = 0.8,
    sigma_ar = 1.0, rho = 0.30, nu = 7
  )
  if (scenario == "high_correlation") truth$rho <- 0.85
  if (scenario == "weak_random_effect") {
    truth$tau_b <- 0.15
    truth$rho <- 0.50
  }
  if (model == "gaussian_ar1") truth$nu <- NULL
  truth
}

generate_validation_design <- function(subjects) {
  continuous <- stats::rnorm(subjects)
  binary <- stats::rbinom(subjects, 1, 0.5)
  cbind(intercept = 1, continuous = continuous, binary = binary)
}

simulate_validation_data <- function(model, subjects, visits, truth, seed = NULL,
                                     design = NULL) {
  model <- match.arg(model, validation_models)
  if (!is.null(seed)) set.seed(as.integer(seed))
  subjects <- as.integer(subjects)
  visits <- as.integer(visits)
  x <- design %||% generate_validation_design(subjects)
  if (nrow(x) != subjects || length(truth$beta) != ncol(x)) {
    stop("Design dimensions do not match the requested simulation")
  }
  if (model == "gaussian_ar1") {
    b <- stats::rnorm(subjects, 0, truth$tau_b)
  } else {
    b <- truth$tau_b * stats::rt(subjects, df = truth$nu)
  }
  covariance <- truth$sigma_ar^2 * ar1_correlation(visits, truth$rho)
  mean_i <- as.numeric(x %*% truth$beta) + b
  errors <- matrix(stats::rnorm(subjects * visits), subjects, visits) %*%
    chol(covariance)
  y <- matrix(mean_i, subjects, visits) + errors
  list(
    data = y, fixed.eff = x, time = seq_len(visits),
    truth = truth, latent_random_intercept = b,
    simulation_model = model
  )
}

draw_sbc_truth <- function(model, prior_profile = "primary") {
  model <- match.arg(model, validation_models)
  prior <- validation_prior(prior_profile)
  output <- list(
    beta = stats::rnorm(3, 0, prior$beta_sd),
    tau_b = abs(stats::rnorm(1, 0, prior$scale_sd)),
    sigma_ar = abs(stats::rnorm(1, 0, prior$scale_sd)),
    rho_raw = stats::rnorm(1, 0, prior$rho_raw_sd)
  )
  output$tau_b <- max(output$tau_b, 1e-6)
  output$sigma_ar <- max(output$sigma_ar, 1e-6)
  output$rho <- validation_rho_bound * tanh(output$rho_raw)
  if (model == "robust_ar1") {
    output$nu_minus_two <- stats::rexp(1, rate = prior$nu_rate)
    output$nu <- 2 + output$nu_minus_two
  }
  output
}

simulation_parameter_truth <- function(truth, model) {
  output <- c(
    setNames(as.numeric(truth$beta), paste0("beta[", seq_along(truth$beta), "]")),
    tau_b = truth$tau_b, sigma_ar = truth$sigma_ar, rho = truth$rho
  )
  if (model == "robust_ar1") output <- c(output, nu = truth$nu)
  output
}
