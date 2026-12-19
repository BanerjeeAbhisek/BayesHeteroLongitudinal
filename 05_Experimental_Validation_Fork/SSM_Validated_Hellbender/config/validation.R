validation_profiles <- list(
  smoke = list(
    chains = 2L, parallel_chains = 2L,
    iter_warmup = 50L, iter_sampling = 50L,
    adapt_delta = 0.90, max_treedepth = 10L,
    subjects = 20L, visits = 5L
  ),
  pilot = list(
    chains = 4L, parallel_chains = 4L,
    iter_warmup = 1000L, iter_sampling = 1000L,
    adapt_delta = 0.95, max_treedepth = 12L,
    subjects = 100L, visits = 5L, replicates = 20L,
    scenarios = c("easy", "high_correlation", "weak_random_effect")
  ),
  sbc = list(
    chains = 4L, parallel_chains = 4L,
    iter_warmup = 750L, iter_sampling = 750L,
    adapt_delta = 0.95, max_treedepth = 12L,
    subjects = 60L, visits = 5L, replicates = 100L
  ),
  real = list(
    chains = 4L, parallel_chains = 4L,
    iter_warmup = 2000L, iter_sampling = 4000L,
    adapt_delta = 0.97, max_treedepth = 14L,
    ppc_draws = 500L
  )
)

validation_prior_profiles <- list(
  primary = list(beta_sd = 1.0, scale_sd = 1.0, rho_raw_sd = 0.8, nu_rate = 0.10),
  weak = list(beta_sd = 2.5, scale_sd = 2.5, rho_raw_sd = 1.5, nu_rate = 0.05)
)

real_prior_profiles <- c("primary", "weak")
prior_predictive_draws <- 1000L

validation_thresholds <- list(
  rhat_max = 1.01,
  ess_bulk_min = 400,
  ess_tail_min = 400,
  mcse_fraction_max = 0.05,
  divergences_max = 0L,
  treedepth_hits_max = 0L,
  ebfmi_min = 0.30,
  task_pass_fraction_min = 0.95,
  pilot_coverage_min = 0.80,
  sbc_coverage_min = 0.88
)

validation_models <- c("gaussian_ar1", "robust_ar1")
validation_rho_bound <- 0.98

validation_profile <- function(name) {
  name <- tolower(name)
  if (!name %in% names(validation_profiles)) stop("Unknown profile: ", name)
  validation_profiles[[name]]
}

validation_prior <- function(name = "primary") {
  name <- tolower(name)
  if (!name %in% names(validation_prior_profiles)) stop("Unknown prior profile: ", name)
  validation_prior_profiles[[name]]
}
