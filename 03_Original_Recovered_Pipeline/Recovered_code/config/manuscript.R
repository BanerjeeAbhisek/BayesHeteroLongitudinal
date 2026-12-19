# Reproducible settings for the manuscript-output pipeline.
#
# The smoke profile proves that every stage and output works. Its results are
# deliberately labelled PROVISIONAL and must not be reported scientifically.
# The full profile restores the intended simulation scale from the manuscript.

manuscript_profiles <- list(
  smoke = list(
    label = "PROVISIONAL SMOKE RUN",
    prior_draws = 120L,
    sensitivity = list(
      alpha = c(0.5, 0.75, 1, 1.5, 2, 5),
      replicates = 1L,
      subjects = 12L,
      visits = 5L,
      iterations = 20L,
      burn = 5L,
      max_sample = 500L
    ),
    accuracy = list(
      replicates = 1L,
      subjects = 12L,
      visits = 5L,
      iterations = 5L,
      burn = 1L,
      max_coverage_draws = 20L
    ),
    predictive_draws = 15L,
    real_data = list(
      run_models = FALSE,
      models = "m0",
      chains = 1L,
      iterations = 5L,
      burn = 1L
    )
  ),
  full = list(
    label = "PUBLICATION-SCALE RUN",
    prior_draws = 2000L,
    sensitivity = list(
      alpha = c(0.5, 0.75, 1, 1.5, 2, 5),
      replicates = 10L,
      subjects = 100L,
      visits = 10L,
      iterations = 10000L,
      burn = 5000L,
      max_sample = 10000L
    ),
    accuracy = list(
      replicates = 100L,
      subjects = 100L,
      visits = 10L,
      iterations = 500L,
      burn = 100L,
      max_coverage_draws = 200L
    ),
    predictive_draws = 1000L,
    real_data = list(
      run_models = TRUE,
      models = c("m0", "m1", "m2", "m3"),
      chains = 4L,
      iterations = 10000L,
      burn = 2000L
    )
  )
)

manuscript_profile <- function(name = "smoke") {
  name <- tolower(name)
  if (!name %in% names(manuscript_profiles)) {
    stop("Unknown manuscript profile: ", name, ". Choose smoke or full.")
  }
  profile <- manuscript_profiles[[name]]
  profile$name <- name
  profile
}
