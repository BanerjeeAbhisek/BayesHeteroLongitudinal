# Data preparation and simulation scenarios.

read_longitudinal_data <- function(
    path,
    outcome = "ATTT",
    covariates = c("BSTOTR", "H3EDGRD"),
    id = "IDM",
    time = "TIME_AGE",
    remove_static_profiles = TRUE) {
  if (!file.exists(path)) {
    stop("Data file not found: ", path)
  }
  raw <- utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
  needed <- c(id, time, outcome, covariates)
  missing <- setdiff(needed, names(raw))
  if (length(missing)) {
    stop("CSV is missing columns: ", paste(missing, collapse = ", "))
  }

  dat <- raw[needed]
  bad_ids <- unique(dat[[id]][!stats::complete.cases(dat)])
  dat <- dat[!dat[[id]] %in% bad_ids, , drop = FALSE]
  dat <- dat[order(dat[[id]], dat[[time]]), , drop = FALSE]

  visit_grid <- sort(unique(dat[[time]]))
  counts <- table(dat[[id]])
  complete_ids <- names(counts[counts == length(visit_grid)])
  dat <- dat[as.character(dat[[id]]) %in% complete_ids, , drop = FALSE]

  split_rows <- split(dat, dat[[id]])
  balanced <- vapply(split_rows, function(x) identical(sort(x[[time]]), visit_grid), logical(1))
  split_rows <- split_rows[balanced]
  if (!length(split_rows)) {
    stop("No complete balanced subject profiles remain")
  }

  response <- do.call(rbind, lapply(split_rows, function(x) x[[outcome]]))
  fixed <- do.call(rbind, lapply(split_rows, function(x) c(1, as.numeric(x[1, covariates]))))
  colnames(response) <- paste0("age_", visit_grid)
  colnames(fixed) <- c("intercept", covariates)

  keep <- rep(TRUE, nrow(response))
  if (remove_static_profiles) {
    keep <- apply(response, 1, stats::sd) > 0
  }
  response <- response[keep, , drop = FALSE]
  fixed <- fixed[keep, , drop = FALSE]
  subject_ids <- names(split_rows)[keep]

  result <- list(
    data = response,
    fixed.eff = fixed,
    time = visit_grid,
    time_index = seq_along(visit_grid),
    subject_id = subject_ids,
    preprocessing = list(
      raw_rows = nrow(raw),
      raw_subjects = length(unique(raw[[id]])),
      excluded_for_missingness = length(unique(bad_ids)),
      excluded_unbalanced = sum(!balanced),
      excluded_static = sum(!keep),
      analysis_subjects = nrow(response),
      visits = ncol(response),
      outcome = outcome,
      covariates = covariates
    )
  )
  assert_model_data(result)
  result
}

scenario_parameters <- function(scenario) {
  scenario <- toupper(scenario)
  random_grid <- seq(1, 5, by = 0.5)
  serial_grid <- seq(1, 5, by = 0.5)
  rho_grid <- c(0, 0.25, 0.5, 0.75, 0.95)
  switch(
    scenario,
    D0 = list(random_sd = 2.5, serial_sd = 2.5, serial_rho = 0),
    D1 = list(random_sd = random_grid, serial_sd = 2.5, serial_rho = 0.25),
    D2 = list(random_sd = 2.5, serial_sd = serial_grid, serial_rho = rho_grid),
    D3 = list(random_sd = random_grid, serial_sd = serial_grid, serial_rho = rho_grid),
    stop("Unknown scenario: ", scenario, ". Choose D0, D1, D2, or D3.")
  )
}

simulate_scenario <- function(
    scenario,
    n_subjects = 100L,
    n_visits = 10L,
    beta = c(20, 2, 1),
    error_sd_grid = seq(0.5, 5, by = 0.5),
    seed = NULL) {
  if (!is.null(seed)) {
    set.seed(seed)
  }
  n_subjects <- as.integer(n_subjects)
  n_visits <- as.integer(n_visits)
  if (n_subjects < 3L || n_visits < 2L) {
    stop("Simulation requires at least 3 subjects and 2 visits")
  }
  config <- scenario_parameters(scenario)
  draw_parameter <- function(values, n) sample(values, n, replace = TRUE)

  x <- cbind(
    intercept = 1,
    continuous = stats::rnorm(n_subjects, mean = 10, sd = sqrt(2)),
    binary = stats::rbinom(n_subjects, size = 1, prob = 0.5)
  )
  if (length(beta) != ncol(x)) {
    stop("beta must contain ", ncol(x), " coefficients")
  }

  random_sd <- draw_parameter(config$random_sd, n_subjects)
  serial_sd <- draw_parameter(config$serial_sd, n_subjects)
  serial_rho <- draw_parameter(config$serial_rho, n_subjects)
  error_sd <- draw_parameter(error_sd_grid, n_subjects)
  random_effect <- stats::rnorm(n_subjects, sd = random_sd)
  serial_effect <- matrix(0, n_subjects, n_visits)
  response <- matrix(0, n_subjects, n_visits)
  covariance <- vector("list", n_subjects)

  for (i in seq_len(n_subjects)) {
    serial_cov <- create.Hmat(n_visits, seq_len(n_visits), serial_sd[i], serial_rho[i])
    serial_effect[i, ] <- MASS::mvrnorm(1, rep(0, n_visits), serial_cov)
    response[i, ] <- as.numeric(x[i, ] %*% beta) + random_effect[i] +
      serial_effect[i, ] + stats::rnorm(n_visits, sd = error_sd[i])
    covariance[[i]] <- random_sd[i]^2 + serial_cov + diag(error_sd[i]^2, n_visits)
  }

  result <- list(
    data = response,
    fixed.eff = x,
    time = seq_len(n_visits),
    scenario = toupper(scenario),
    truth = list(
      beta = beta,
      random_effect = random_effect,
      random_sd = random_sd,
      serial_effect = serial_effect,
      serial_sd = serial_sd,
      serial_rho = serial_rho,
      error_sd = error_sd,
      covariance = covariance
    )
  )
  assert_model_data(result)
  result
}

data_summary_frame <- function(data) {
  prep <- data$preprocessing
  data.frame(
    item = names(prep),
    value = vapply(prep, function(x) paste(x, collapse = ","), character(1)),
    row.names = NULL
  )
}
