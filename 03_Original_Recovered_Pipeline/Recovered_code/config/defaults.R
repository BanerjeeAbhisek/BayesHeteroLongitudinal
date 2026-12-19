ssm_defaults <- list(
  master_seed = 20250101L,
  simulation = list(
    models = paste0("m", 0:3),
    scenarios = paste0("D", 0:3),
    replicates = 100L,
    subjects = 100L,
    visits = 10L,
    iterations = 500L,
    burn = 100L
  ),
  real_data = list(
    models = paste0("m", 0:3),
    chains = 4L,
    iterations = 10000L,
    burn = 2000L
  )
)
