fit_diagnostic_table <- function(fit, model) {
  draws <- fit$draws(variables = monitored_parameter_names(model))
  summary <- posterior::summarise_draws(
    draws,
    "mean", "sd", "quantile2", "rhat", "ess_bulk", "ess_tail", "mcse_mean"
  )
  output <- as.data.frame(summary, check.names = FALSE)
  output$mcse_fraction <- abs(output$mcse_mean) / pmax(output$sd, .Machine$double.eps)
  output$parameter_class <- ifelse(grepl("^b\\[", output$variable), "local", "global")
  output
}

sampler_diagnostic_table <- function(fit, max_treedepth) {
  draws <- as.data.frame(fit$sampler_diagnostics(format = "draws_df"))
  required <- c(".chain", "divergent__", "treedepth__", "energy__")
  missing <- setdiff(required, names(draws))
  if (length(missing)) stop("Sampler diagnostics omit: ", paste(missing, collapse = ", "))
  chains <- split(draws, draws$.chain)
  rows <- lapply(names(chains), function(chain) {
    x <- chains[[chain]]
    energy <- x$energy__
    ebfmi <- if (length(energy) > 1L && stats::var(energy) > 0) {
      mean(diff(energy)^2) / stats::var(energy)
    } else NA_real_
    data.frame(
      chain = as.integer(chain),
      divergences = sum(x$divergent__),
      treedepth_hits = sum(x$treedepth__ >= max_treedepth),
      ebfmi = ebfmi
    )
  })
  do.call(rbind, rows)
}

evaluate_fit_gate <- function(parameter_diagnostics, sampler_diagnostics,
                              thresholds = validation_thresholds,
                              scientific = TRUE) {
  failures <- character()
  if (any(!is.finite(parameter_diagnostics$rhat)) ||
      max(parameter_diagnostics$rhat, na.rm = TRUE) > thresholds$rhat_max) {
    failures <- c(failures, "rhat")
  }
  if (min(parameter_diagnostics$ess_bulk, na.rm = TRUE) < thresholds$ess_bulk_min) {
    failures <- c(failures, "bulk_ess")
  }
  if (min(parameter_diagnostics$ess_tail, na.rm = TRUE) < thresholds$ess_tail_min) {
    failures <- c(failures, "tail_ess")
  }
  if (max(parameter_diagnostics$mcse_fraction, na.rm = TRUE) > thresholds$mcse_fraction_max) {
    failures <- c(failures, "mcse")
  }
  if (sum(sampler_diagnostics$divergences) > thresholds$divergences_max) {
    failures <- c(failures, "divergences")
  }
  if (sum(sampler_diagnostics$treedepth_hits) > thresholds$treedepth_hits_max) {
    failures <- c(failures, "treedepth")
  }
  if (any(!is.finite(sampler_diagnostics$ebfmi)) ||
      min(sampler_diagnostics$ebfmi, na.rm = TRUE) < thresholds$ebfmi_min) {
    failures <- c(failures, "ebfmi")
  }
  if (!isTRUE(scientific)) {
    failures <- setdiff(failures, c("bulk_ess", "tail_ess", "mcse"))
  }
  list(pass = !length(failures), failures = unique(failures))
}

write_fit_diagnostics <- function(fit, model, settings, output_dir,
                                  scientific = TRUE) {
  parameter <- fit_diagnostic_table(fit, model)
  sampler <- sampler_diagnostic_table(fit, settings$max_treedepth)
  gate <- evaluate_fit_gate(parameter, sampler, scientific = scientific)
  atomic_write_csv(parameter, file.path(output_dir, "parameter_diagnostics.csv"))
  atomic_write_csv(sampler, file.path(output_dir, "sampler_diagnostics.csv"))
  atomic_write_csv(
    data.frame(
      pass = gate$pass,
      failures = paste(gate$failures, collapse = ";"),
      max_rhat = max(parameter$rhat, na.rm = TRUE),
      min_bulk_ess = min(parameter$ess_bulk, na.rm = TRUE),
      min_tail_ess = min(parameter$ess_tail, na.rm = TRUE),
      max_mcse_fraction = max(parameter$mcse_fraction, na.rm = TRUE),
      divergences = sum(sampler$divergences),
      treedepth_hits = sum(sampler$treedepth_hits),
      min_ebfmi = min(sampler$ebfmi, na.rm = TRUE)
    ),
    file.path(output_dir, "fit_gate.csv")
  )
  gate
}
