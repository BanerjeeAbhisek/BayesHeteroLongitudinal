summarize_recovery <- function(fit, model, analysis, truth) {
  draws <- posterior_draw_frame(fit, model, analysis, include_local = FALSE, raw_scale = TRUE)
  truth_vector <- simulation_parameter_truth(truth, model)
  rows <- lapply(names(truth_vector), function(parameter) {
    x <- as.numeric(draws[[parameter]])
    interval <- stats::quantile(x, c(0.025, 0.975), names = FALSE)
    data.frame(
      parameter = parameter,
      truth = unname(truth_vector[[parameter]]),
      posterior_mean = mean(x),
      posterior_sd = stats::sd(x),
      q025 = interval[1], q975 = interval[2],
      bias = mean(x) - unname(truth_vector[[parameter]]),
      covered95 = interval[1] <= truth_vector[[parameter]] &&
        truth_vector[[parameter]] <= interval[2],
      interval_width = diff(interval)
    )
  })
  do.call(rbind, rows)
}

sbc_rank_rows <- function(fit, model, analysis, truth) {
  draws <- posterior_draw_frame(fit, model, analysis, include_local = FALSE, raw_scale = FALSE)
  truth_vector <- simulation_parameter_truth(truth, model)
  rows <- lapply(names(truth_vector), function(parameter) {
    x <- as.numeric(draws[[parameter]])
    interval <- stats::quantile(x, c(0.025, 0.975), names = FALSE)
    data.frame(
      parameter = parameter,
      truth = unname(truth_vector[[parameter]]),
      rank = sum(x < truth_vector[[parameter]]),
      draws = length(x),
      covered95 = interval[1] <= truth_vector[[parameter]] &&
        truth_vector[[parameter]] <= interval[2]
    )
  })
  do.call(rbind, rows)
}
