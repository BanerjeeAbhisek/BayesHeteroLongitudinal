file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

message("Checking all R files parse...")
r_files <- list.files(root, pattern = "[.]R$", recursive = TRUE, full.names = TRUE)
for (file in r_files) parse(file = file)

message("Checking bounded correlation proposal...")
set.seed(10)
proposals <- replicate(2000, propose_bounded_rw(0, 0.25, -0.995, 0.995))
stopifnot(all(proposals > -0.995), all(proposals < 0.995), any(proposals < 0), any(proposals > 0))

message("Checking exact bounded-distribution helpers...")
set.seed(2501)
normal_tail <- replicate(200L, draw_truncated_normal(100, 1, -20, 20))
normal_gap <- replicate(
  200L, draw_truncated_normal(0, 1, -20, 20, -1e-4, 1e-4)
)
gamma_tail <- replicate(200L, draw_truncated_gamma(3, 1e-5, 0, 50))
inverse_gamma <- replicate(
  200L, draw_truncated_inverse_gamma_sqrt(4, 2, 0.01, 10)
)
gig_tail <- replicate(
  20L, draw_truncated_gig_sqrt(1, -0.2, 1, 1e-8, 0.01, 20,
                                rejection_attempts = 1L)
)
stopifnot(
  all(normal_tail >= -20 & normal_tail <= 20),
  all(abs(normal_gap) >= 1e-4 & abs(normal_gap) <= 20),
  all(gamma_tail >= 0 & gamma_tail <= 50),
  all(inverse_gamma >= 0.01 & inverse_gamma <= 10),
  all(gig_tail >= 0.01 & gig_tail <= 20),
  all(is.finite(c(normal_tail, normal_gap, gamma_tail, inverse_gamma, gig_tail)))
)

message("Checking AR covariance positive definiteness...")
for (rho in c(-0.95, -0.5, 0, 0.5, 0.95)) {
  covariance <- create.Hmat(6, 1:6, 2.5, rho)
  stopifnot(min(eigen(covariance, symmetric = TRUE, only.values = TRUE)$values) > 0)
}

message("Checking simulation scenarios...")
for (scenario in paste0("D", 0:3)) {
  simulated <- simulate_scenario(scenario, n_subjects = 12, n_visits = 4, seed = 100 + as.integer(sub("D", "", scenario)))
  stopifnot(identical(dim(simulated$data), c(12L, 4L)))
  stopifnot(identical(dim(simulated$fixed.eff), c(12L, 3L)))
  stopifnot(all(is.finite(simulated$data)))
}

message("Checking manuscript-specific simulation and prior calculations...")
trend <- simulate_trend_data(alpha = 0.5, n_subjects = 12, n_visits = 5, seed = 202)
stopifnot(identical(dim(trend$data), c(12L, 5L)))
stopifnot(identical(dim(trend$truth$random_effect), c(12L, 2L)))
prior_check <- dirichlet_spacing_summary(n = 20L, alpha = 0.33, draws = 20L, seed = 203)
serial_check <- serial_spacing_summary(n = 20L, visits = 5L, alpha = 0.33,
                                       draws = 20L, seed = 204)
stopifnot(nrow(prior_check) == 19L, nrow(serial_check) == 19L)
stopifnot(all(is.finite(as.matrix(prior_check))))
stopifnot(all(is.finite(as.matrix(serial_check))))

message("Checking recovered real-data pipeline...")
real_path <- file.path(root, "data", "raw", "anish.ced.cohort.0.csv")
if (file.exists(real_path)) {
  real_data <- read_longitudinal_data(real_path)
  stopifnot(identical(dim(real_data$data), c(537L, 5L)))
  stopifnot(identical(dim(real_data$fixed.eff), c(537L, 3L)))
  stopifnot(identical(as.numeric(real_data$time), c(5, 7, 9, 11, 13)))
} else {
  message("Controlled real data not present; skipping real-data checks.")
}

message("Checking M3 truth leaks are absent from active code...")
m3_lines <- trimws(readLines(file.path(root, "R", "models", "m3.R"), warn = FALSE))
m3_text <- paste(m3_lines[!startsWith(m3_lines, "#")], collapse = "\n")
forbidden <- c("b <- data$rand.eff", "w.mat <- data$serial.eff", "beta <- c(20,1,5)", "rho[i] <- 0.25")
stopifnot(!any(vapply(forbidden, grepl, logical(1), x = m3_text, fixed = TRUE)))

message("Running short model smoke tests...")
smoke_data <- simulate_scenario("D0", n_subjects = 8, n_visits = 4, seed = 303L)
for (index in seq_along(available_models())) {
  model <- available_models()[index]
  fit <- fit_ssm_model(model, smoke_data, n_iter = 3L, seed = 400L + index)
  stopifnot(model_iteration_count(fit) == 3L)
  stopifnot(all(is.finite(fit$beta)))
  summary <- summarize_fit(fit, smoke_data, burn = 1L, true_beta = smoke_data$truth$beta)
  stopifnot(all(is.finite(summary$metrics$value)))
}

message("All tests passed.")
