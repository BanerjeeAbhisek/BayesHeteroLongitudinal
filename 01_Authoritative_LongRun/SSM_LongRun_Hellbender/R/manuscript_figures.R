# Figure generators for Figures 1-9 in the recovered manuscript.
# All figures use base R graphics so the publication pipeline has few runtime
# dependencies. Each plotting function draws on the active graphics device.

manuscript_palette <- c(
  blue = "#1F5A94",
  orange = "#D97904",
  green = "#27864A",
  red = "#B33A3A",
  purple = "#684C9C",
  grey = "#777777",
  light = "#D9E6F2"
)

provisional_label <- function(profile) {
  if (identical(tolower(profile), "smoke")) "PROVISIONAL SMOKE OUTPUT" else NULL
}

add_provisional_stamp <- function(profile) {
  label <- provisional_label(profile)
  if (!is.null(label)) {
    graphics::mtext(label, outer = TRUE, side = 3, line = 1,
                    col = manuscript_palette[["red"]], font = 2, cex = 0.8)
  }
}

write_figure_pair <- function(stem, plotter, width = 10, height = 7,
                              dpi = 180, profile = "smoke") {
  dir.create(dirname(stem), recursive = TRUE, showWarnings = FALSE)
  png_file <- paste0(stem, ".png")
  pdf_file <- paste0(stem, ".pdf")

  # PDF is natively headless. On clusters whose R build lacks Cairo, render
  # the matching PNG from that PDF with Ghostscript rather than requiring X11.
  grDevices::pdf(pdf_file, width = width, height = height, onefile = FALSE)
  tryCatch({
    plotter(profile)
    grDevices::dev.off()
  }, error = function(error) {
    grDevices::dev.off()
    stop(error)
  })

  ghostscript <- Sys.which("gs")
  if (nzchar(ghostscript)) {
    status <- system2(
      ghostscript,
      c(
        "-q", "-dSAFER", "-dBATCH", "-dNOPAUSE", "-sDEVICE=png16m",
        "-dTextAlphaBits=4", "-dGraphicsAlphaBits=4", paste0("-r", dpi),
        shQuote(paste0("-sOutputFile=", png_file)), shQuote(pdf_file)
      )
    )
    if (!identical(status, 0L) || !file.exists(png_file)) {
      stop("Ghostscript failed to render PNG for ", pdf_file)
    }
  } else {
    grDevices::png(png_file, width = width, height = height, units = "in",
                   res = dpi, bg = "white")
    tryCatch({
      plotter(profile)
      grDevices::dev.off()
    }, error = function(error) {
      grDevices::dev.off()
      stop(error)
    })
  }
  c(png = png_file, pdf = pdf_file)
}

longitudinal_frame <- function(data) {
  n <- nrow(data$data)
  ni <- ncol(data$data)
  data.frame(
    id = factor(rep(data$subject_id %||% seq_len(n), each = ni)),
    visit = rep(data$time_index %||% seq_len(ni), times = n),
    age = rep(data$time %||% seq_len(ni), times = n),
    outcome = as.numeric(t(data$data)),
    covariate_1 = rep(data$fixed.eff[, 2], each = ni),
    covariate_2 = rep(data$fixed.eff[, 3], each = ni)
  )
}

fit_motivating_diagnostics <- function(data) {
  frame <- longitudinal_frame(data)
  fit <- NULL
  if (requireNamespace("nlme", quietly = TRUE)) {
    fit <- try(
      nlme::lme(
        outcome ~ covariate_1 + covariate_2,
        random = ~1 | id,
        correlation = nlme::corAR1(form = ~visit | id),
        data = frame,
        control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
      ),
      silent = TRUE
    )
  }

  if (!inherits(fit, "try-error") && !is.null(fit)) {
    residual <- stats::residuals(fit, type = "normalized")
    random_intercept <- as.numeric(nlme::ranef(fit)[, 1])
    method <- "random-intercept AR(1) model"
  } else {
    ordinary <- stats::lm(outcome ~ covariate_1 + covariate_2, data = frame)
    residual <- stats::residuals(ordinary)
    residual_matrix <- matrix(residual, nrow = nrow(data$data), byrow = TRUE)
    random_intercept <- rowMeans(residual_matrix)
    residual <- as.numeric(t(residual_matrix - rowMeans(residual_matrix)))
    method <- "fixed-effect fallback"
  }

  residual_matrix <- matrix(residual, nrow = nrow(data$data), byrow = TRUE)
  centered <- residual_matrix - rowMeans(residual_matrix)
  profile_energy <- rowSums(centered^2)
  lag_correlation <- apply(centered, 1, function(x) {
    if (stats::sd(x[-length(x)]) == 0 || stats::sd(x[-1]) == 0) return(0)
    stats::cor(x[-length(x)], x[-1])
  })
  list(
    fit = fit,
    method = method,
    profile_energy = profile_energy,
    random_intercept = random_intercept,
    lag_correlation = lag_correlation
  )
}

plot_figure_01 <- function(data, diagnostics, seed = 20250101L) {
  function(profile) {
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(2, 2), mar = c(4.2, 4.2, 3, 1), oma = c(0, 0, 2, 0))
    time <- data$time
    graphics::matplot(time, t(data$data), type = "l", lty = 1,
                      col = grDevices::adjustcolor("grey55", alpha.f = 0.20),
                      xlab = "Age", ylab = "Attention-problem score",
                      main = "(a) Individual trajectories")
    set.seed(seed)
    selected <- sample(seq_len(nrow(data$data)), 4L)
    for (j in seq_along(selected)) {
      graphics::lines(time, data$data[selected[j], ], lwd = 2.2,
                      col = manuscript_palette[c("blue", "orange", "green", "red")][j])
    }
    graphics::lines(time, colMeans(data$data), lwd = 3, col = "black", lty = 2)

    energy <- diagnostics$profile_energy
    scale <- stats::median(energy) / stats::qchisq(0.5, df = ncol(data$data) - 1L)
    standardized <- energy / max(scale, .Machine$double.eps)
    graphics::hist(standardized, breaks = "FD", probability = TRUE,
                   col = manuscript_palette[["light"]], border = "white",
                   xlab = "Standardized within-profile variation",
                   main = "(b) Within-profile variation")
    grid <- seq(0, max(standardized, stats::qchisq(0.995, ncol(data$data) - 1L)), length.out = 300)
    graphics::lines(grid, stats::dchisq(grid, df = ncol(data$data) - 1L),
                    col = manuscript_palette[["red"]], lwd = 2)
    graphics::legend("topright", legend = paste0("Chi-square(", ncol(data$data) - 1L, ")"),
                     col = manuscript_palette[["red"]], lwd = 2, bty = "n", cex = 0.8)

    graphics::hist(diagnostics$random_intercept, breaks = "FD",
                   col = manuscript_palette[["light"]], border = "white",
                   xlab = "Estimated random intercept",
                   main = "(c) Random-intercept distribution")
    graphics::abline(v = 0, col = manuscript_palette[["red"]], lty = 2)

    graphics::hist(diagnostics$lag_correlation, breaks = seq(-1, 1, length.out = 21),
                   col = manuscript_palette[["light"]], border = "white",
                   xlim = c(-1, 1), xlab = "Subject lag-1 residual correlation",
                   main = "(d) Serial-correlation heterogeneity")
    graphics::abline(v = stats::median(diagnostics$lag_correlation),
                     col = manuscript_palette[["red"]], lwd = 2)
    add_provisional_stamp(profile)
  }
}

simulate_trend_data <- function(alpha = 1, n_subjects = 100L, n_visits = 10L,
                                beta = c(20, 2, 1), rho_r = -0.25,
                                rho_e = 0.25, sigma_0_sq = 1,
                                tau_r_sq = 6.25, tau_e_sq = 6.25,
                                noise_sq = 1, seed = NULL) {
  if (!is.null(seed)) set.seed(seed)
  n_subjects <- as.integer(n_subjects)
  n_visits <- as.integer(n_visits)
  time <- seq_len(n_visits)
  x <- cbind(
    intercept = 1,
    continuous = stats::rnorm(n_subjects, 20, 1),
    binary = stats::rbinom(n_subjects, 1, 0.5)
  )
  slope_variance <- tau_r_sq * stats::rgamma(n_subjects, shape = alpha, rate = alpha)
  serial_variance <- tau_e_sq * stats::rgamma(n_subjects, shape = alpha, rate = alpha)
  random_effect <- matrix(NA_real_, n_subjects, 2L)
  serial_effect <- matrix(NA_real_, n_subjects, n_visits)
  response <- matrix(NA_real_, n_subjects, n_visits)
  covariance <- vector("list", n_subjects)
  design_random <- cbind(1, time)

  for (i in seq_len(n_subjects)) {
    random_cov <- matrix(c(
      sigma_0_sq,
      rho_r * sqrt(sigma_0_sq * slope_variance[i]),
      rho_r * sqrt(sigma_0_sq * slope_variance[i]),
      slope_variance[i]
    ), 2, 2)
    random_effect[i, ] <- MASS::mvrnorm(1, c(0, 0), random_cov)
    serial_cov <- serial_variance[i] * h.mat(n_visits, time, rho_e)
    serial_effect[i, ] <- MASS::mvrnorm(1, rep(0, n_visits), serial_cov)
    mean <- as.numeric(x[i, ] %*% beta) + as.numeric(design_random %*% random_effect[i, ])
    response[i, ] <- mean + serial_effect[i, ] + stats::rnorm(n_visits, sd = sqrt(noise_sq))
    covariance[[i]] <- design_random %*% random_cov %*% t(design_random) +
      serial_cov + diag(noise_sq, n_visits)
  }

  result <- list(
    data = response,
    fixed.eff = x,
    time = time,
    scenario = "sensitivity",
    truth = list(
      beta = beta,
      alpha = alpha,
      rho_r = rho_r,
      rho_e = rho_e,
      sigma_0_sq = sigma_0_sq,
      tau_r_sq = tau_r_sq,
      tau_e_sq = tau_e_sq,
      noise_sq = noise_sq,
      random_effect = random_effect,
      serial_effect = serial_effect,
      slope_variance = slope_variance,
      serial_variance = serial_variance,
      covariance = covariance
    )
  )
  assert_model_data(result)
  result
}

plot_figure_02 <- function(data, subjects = 20L) {
  function(profile) {
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(1, 3), mar = c(4.2, 4.2, 3, 1), oma = c(0, 0, 2, 0))
    count <- min(as.integer(subjects), nrow(data$data))
    graphics::matplot(data$time, t(data$data[seq_len(count), , drop = FALSE]),
                      type = "l", lty = 1,
                      col = grDevices::adjustcolor(manuscript_palette[["blue"]], 0.35),
                      xlab = "Time", ylab = "Simulated response",
                      main = "(a) Simulated trajectories")
    graphics::plot(data$truth$random_effect[, 1], data$truth$random_effect[, 2],
                   pch = 19, col = grDevices::adjustcolor(manuscript_palette[["orange"]], 0.65),
                   xlab = "Random intercept", ylab = "Random time effect",
                   main = "(b) Random effects")
    graphics::abline(h = 0, v = 0, lty = 3, col = "grey50")
    subject_rho <- apply(data$truth$serial_effect, 1, function(x) {
      stats::cor(x[-length(x)], x[-1])
    })
    graphics::hist(subject_rho, breaks = seq(-1, 1, length.out = 16), xlim = c(-1, 1),
                   col = manuscript_palette[["light"]], border = "white",
                   xlab = "Realized lag-1 correlation",
                   main = "(c) Serial dependence")
    graphics::abline(v = data$truth$rho_e, col = manuscript_palette[["red"]], lwd = 2)
    add_provisional_stamp(profile)
  }
}

dirichlet_spacing_summary <- function(n, alpha, draws = 2000L, seed = NULL) {
  if (!is.null(seed)) set.seed(seed)
  gamma_draws <- matrix(stats::rgamma(as.integer(draws) * n, shape = alpha, rate = 1),
                        nrow = as.integer(draws), ncol = n)
  ordered <- t(apply(gamma_draws, 1, sort, decreasing = TRUE))
  spacing <- log(pmax(ordered[, -n, drop = FALSE], .Machine$double.xmin)) -
    log(pmax(ordered[, -1, drop = FALSE], .Machine$double.xmin))
  data.frame(
    index = seq_len(n - 1L),
    lower = apply(spacing, 2, stats::quantile, 0.025),
    median = apply(spacing, 2, stats::quantile, 0.5),
    upper = apply(spacing, 2, stats::quantile, 0.975)
  )
}

serial_spacing_summary <- function(n, visits, alpha, draws = 2000L, seed = NULL) {
  if (!is.null(seed)) set.seed(seed)
  local_variance <- matrix(
    stats::rgamma(as.integer(draws) * n, shape = alpha, rate = alpha),
    nrow = as.integer(draws), ncol = n
  )
  rho <- matrix(stats::runif(as.integer(draws) * n, -0.95, 0.95),
                nrow = as.integer(draws), ncol = n)
  log_weight <- visits * log(pmax(local_variance, .Machine$double.xmin)) +
    (visits - 1) * log1p(-rho^2)
  ordered <- t(apply(log_weight, 1, sort, decreasing = TRUE))
  spacing <- ordered[, -n, drop = FALSE] - ordered[, -1, drop = FALSE]
  data.frame(
    index = seq_len(n - 1L),
    lower = apply(spacing, 2, stats::quantile, 0.025),
    median = apply(spacing, 2, stats::quantile, 0.5),
    upper = apply(spacing, 2, stats::quantile, 0.975)
  )
}

plot_spacing_panel <- function(summary, title, color = manuscript_palette[["blue"]],
                               xlab = "Ordered index i", ylab = expression(r[i])) {
  limit <- range(c(0, summary$upper), finite = TRUE)
  graphics::plot(summary$index, summary$median, type = "n", ylim = limit,
                 xlab = xlab, ylab = ylab, main = title)
  graphics::polygon(c(summary$index, rev(summary$index)),
                    c(summary$lower, rev(summary$upper)),
                    col = grDevices::adjustcolor(color, 0.18), border = NA)
  graphics::lines(summary$index, summary$lower, col = color, lty = 3)
  graphics::lines(summary$index, summary$upper, col = color, lty = 3)
  graphics::lines(summary$index, summary$median, col = color, lwd = 2)
}

plot_figure_05 <- function(summaries) {
  function(profile) {
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(2, 3), mar = c(4, 4, 3, 1), oma = c(0, 0, 2, 0))
    for (n in c(500L, 100L)) {
      for (alpha in c(0.1, 0.33, 1)) {
        key <- paste(n, alpha, sep = "_")
        plot_spacing_panel(summaries[[key]], bquote(alpha == .(alpha) ~~ n == .(n)))
      }
    }
    add_provisional_stamp(profile)
  }
}

plot_figure_06 <- function(summaries) {
  function(profile) {
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(1, 4), mar = c(4, 4, 3, 1), oma = c(0, 0, 2, 0))
    colors <- manuscript_palette[c("red", "orange", "blue")]
    for (setting in c("100_5", "100_10", "500_5", "500_10")) {
      pieces <- strsplit(setting, "_", fixed = TRUE)[[1]]
      n <- as.integer(pieces[1])
      visits <- as.integer(pieces[2])
      panel <- lapply(c(0.1, 0.33, 1), function(alpha) summaries[[paste(n, visits, alpha, sep = "_")]])
      limit <- range(c(0, unlist(lapply(panel, `[[`, "upper"))), finite = TRUE)
      graphics::plot(panel[[1]]$index, panel[[1]]$median, type = "n", ylim = limit,
                     xlab = "Ordered index i", ylab = expression(r[i]),
                     main = bquote(n == .(n) ~~ n[i] == .(visits)))
      for (j in seq_along(panel)) {
        graphics::lines(panel[[j]]$index, panel[[j]]$median,
                        col = colors[j], lwd = 2)
      }
      if (setting == "100_5") {
        graphics::legend("topright", legend = expression(alpha == 0.1, alpha == 0.33, alpha == 1),
                         col = colors, lwd = 2, bty = "n", cex = 0.75)
      }
    }
    add_provisional_stamp(profile)
  }
}

representative_series <- function(posterior) {
  requested <- c("beta", "rho.r", "rho.e", "tau.r2", "tau.e2", "sigma2",
                 "alpha.r", "alpha.e")
  output <- list()
  for (parameter in intersect(requested, names(posterior))) {
    draws <- as.matrix(posterior[[parameter]])
    columns <- if (parameter == "beta") seq_len(min(3L, ncol(draws))) else 1L
    for (column in columns) {
      label <- if (parameter == "beta") paste0("beta[", column - 1L, "]") else parameter
      output[[label]] <- draws[, column]
    }
  }
  output
}

plot_figure_03 <- function(posterior, burn = 0L) {
  function(profile) {
    series <- representative_series(posterior)
    keep <- seq.int(as.integer(burn) + 1L, length(series[[1]]))
    count <- length(series)
    columns <- 3L
    rows <- ceiling(count / columns)
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(rows, columns), mar = c(2.2, 3.8, 2.5, 1), oma = c(3, 0, 3, 0))
    for (panel in seq_along(series)) {
      label <- names(series)[panel]
      graphics::plot(keep, series[[label]][keep], type = "l", lwd = 0.8,
                     col = manuscript_palette[["blue"]], xlab = "",
                     ylab = label, main = paste("Trace:", label))
    }
    if (count < rows * columns) {
      for (i in seq_len(rows * columns - count)) graphics::plot.new()
    }
    graphics::mtext("Iteration", side = 1, outer = TRUE, line = 1.2)
    add_provisional_stamp(profile)
  }
}

plot_figure_04 <- function(posterior, burn = 0L) {
  function(profile) {
    series <- representative_series(posterior)
    keep <- seq.int(as.integer(burn) + 1L, length(series[[1]]))
    count <- length(series)
    columns <- 3L
    rows <- ceiling(count / columns)
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(rows, columns), mar = c(2.2, 3.8, 2.5, 1), oma = c(3, 0, 3, 0))
    for (label in names(series)) {
      values <- series[[label]][keep]
      graphics::hist(values, breaks = "FD", probability = TRUE,
                     col = manuscript_palette[["light"]], border = "white",
                     xlab = "", main = paste("Posterior:", label))
      if (length(unique(values)) > 2L) {
        density <- stats::density(values)
        graphics::lines(density, col = manuscript_palette[["blue"]], lwd = 2)
      }
    }
    if (count < rows * columns) {
      for (i in seq_len(rows * columns - count)) graphics::plot.new()
    }
    graphics::mtext("Parameter value", side = 1, outer = TRUE, line = 1.2)
    add_provisional_stamp(profile)
  }
}

draw_grouped_sensitivity <- function(results, metric, truth, ylab) {
  alpha <- sort(unique(results$alpha))
  methods <- c("Homogeneous", "Heterogeneous")
  colors <- c(manuscript_palette[["blue"]], manuscript_palette[["orange"]])
  all_values <- results[[metric]]
  limit <- range(c(all_values, truth), finite = TRUE)
  padding <- max(diff(limit) * 0.08, 0.02)
  graphics::plot(NA, xlim = c(0.5, length(alpha) + 0.5),
                 ylim = limit + c(-padding, padding), xaxt = "n",
                 xlab = expression(alpha), ylab = ylab, main = ylab)
  graphics::axis(1, at = seq_along(alpha), labels = alpha)
  graphics::abline(h = truth, col = manuscript_palette[["red"]], lty = 2, lwd = 2)
  for (method_index in seq_along(methods)) {
    means <- numeric(length(alpha))
    for (alpha_index in seq_along(alpha)) {
      values <- results[results$alpha == alpha[alpha_index] &
                          results$method == methods[method_index], metric]
      values <- values[is.finite(values)]
      x <- alpha_index + c(-0.14, 0.14)[method_index]
      if (length(values)) {
        jitter <- if (length(values) > 1L) seq(-0.04, 0.04, length.out = length(values)) else 0
        graphics::points(x + jitter, values, pch = 16, cex = 0.65,
                         col = grDevices::adjustcolor(colors[method_index], 0.55))
        quartile <- stats::quantile(values, c(0.25, 0.5, 0.75))
        graphics::segments(x, quartile[1], x, quartile[3],
                           col = colors[method_index], lwd = 3)
        graphics::points(x, quartile[2], pch = 21, bg = "white",
                         col = colors[method_index], cex = 0.9)
        means[alpha_index] <- mean(values)
      } else {
        means[alpha_index] <- NA_real_
      }
    }
    graphics::lines(seq_along(alpha) + c(-0.14, 0.14)[method_index], means,
                    col = colors[method_index], lwd = 1.5)
  }
}

plot_figure_07 <- function(sensitivity) {
  function(profile) {
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(2, 2), mar = c(4, 4.5, 3, 1), oma = c(0, 0, 2, 0))
    draw_grouped_sensitivity(sensitivity, "rho_r", -0.25, expression(rho[r]))
    graphics::legend("topright",
                     legend = c("Homogeneous", "Heterogeneous", "Truth"),
                     col = c(manuscript_palette[["blue"]], manuscript_palette[["orange"]],
                             manuscript_palette[["red"]]),
                     lwd = c(2, 2, 2), lty = c(1, 1, 2), bty = "n", cex = 0.75)
    draw_grouped_sensitivity(sensitivity, "rho_e", 0.25, expression(rho[e]))
    draw_grouped_sensitivity(sensitivity, "tau_r_sq", 6.25, expression(tau[r]^2))
    draw_grouped_sensitivity(sensitivity, "tau_e_sq", 6.25, expression(tau[e]^2))
    add_provisional_stamp(profile)
  }
}

plot_figure_08 <- function(sensitivity, beta_truth = c(20, 2, 1)) {
  function(profile) {
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(1, 3), mar = c(4, 4.5, 3, 1), oma = c(0, 0, 2, 0))
    for (j in seq_along(beta_truth)) {
      draw_grouped_sensitivity(sensitivity, paste0("beta", j - 1L), beta_truth[j],
                               bquote(beta[.(j - 1L)]))
      if (j == 1L) {
        graphics::legend("topright",
                         legend = c("Homogeneous", "Heterogeneous", "Truth"),
                         col = c(manuscript_palette[["blue"]], manuscript_palette[["orange"]],
                                 manuscript_palette[["red"]]),
                         lwd = c(2, 2, 2), lty = c(1, 1, 2), bty = "n", cex = 0.75)
      }
    }
    add_provisional_stamp(profile)
  }
}

centered_profile_statistics <- function(matrix) {
  covariance <- rowSums(matrix[, -1, drop = FALSE] *
                          matrix[, -ncol(matrix), drop = FALSE]) / (ncol(matrix) - 1L)
  variance <- rowSums(matrix^2) / (ncol(matrix) - 1L)
  correlation <- covariance / pmax(variance, .Machine$double.eps)
  list(covariance = covariance, variance = variance, correlation = correlation)
}

posterior_predictive_differences <- function(data, posterior, burn = 0L,
                                             draws = 1000L, seed = 20250101L) {
  total <- nrow(as.matrix(posterior$beta))
  available <- seq.int(as.integer(burn) + 1L, total)
  if (length(available) > draws) {
    available <- unique(round(seq(min(available), max(available), length.out = draws)))
  }
  n <- nrow(data$data)
  ni <- ncol(data$data)
  time <- data$time %||% seq_len(ni)
  random_design <- cbind(1, time)
  result <- matrix(NA_real_, nrow = length(available), ncol = 7L)
  colnames(result) <- c("correlation", "sd_q05", "sd_median", "sd_q95",
                        "cov_q05", "cov_median", "cov_q95")
  set.seed(seed)

  for (row in seq_along(available)) {
    index <- available[row]
    beta <- as.numeric(posterior$beta[index, ])
    observed_centered <- data$data - matrix(
      rep(as.numeric(data$fixed.eff %*% beta), each = ni), nrow = n, byrow = TRUE
    )
    simulated <- matrix(NA_real_, n, ni)
    for (subject in seq_len(n)) {
      random_cov <- matrix(c(
        posterior$sigma.02[index],
        posterior$rho.r[index] * sqrt(posterior$sigma.02[index] * posterior$sigma.r2[index, subject]),
        posterior$rho.r[index] * sqrt(posterior$sigma.02[index] * posterior$sigma.r2[index, subject]),
        posterior$sigma.r2[index, subject]
      ), 2, 2)
      serial_cov <- posterior$sigma.e2[index, subject] *
        h.mat(ni, time, posterior$rho.e[index])
      covariance <- random_design %*% random_cov %*% t(random_design) +
        serial_cov + diag(posterior$sigma2[index], ni)
      simulated[subject, ] <- MASS::mvrnorm(1, rep(0, ni), covariance)
    }
    observed <- centered_profile_statistics(observed_centered)
    generated <- centered_profile_statistics(simulated)
    result[row, ] <- c(
      mean(generated$correlation) - mean(observed$correlation),
      stats::quantile(sqrt(generated$variance), 0.05) - stats::quantile(sqrt(observed$variance), 0.05),
      stats::median(sqrt(generated$variance)) - stats::median(sqrt(observed$variance)),
      stats::quantile(sqrt(generated$variance), 0.95) - stats::quantile(sqrt(observed$variance), 0.95),
      stats::quantile(generated$covariance, 0.05) - stats::quantile(observed$covariance, 0.05),
      stats::median(generated$covariance) - stats::median(observed$covariance),
      stats::quantile(generated$covariance, 0.95) - stats::quantile(observed$covariance, 0.95)
    )
  }
  as.data.frame(result)
}

posterior_predictive_pvalues <- function(differences) {
  data.frame(
    statistic = names(differences),
    p_value = vapply(differences, function(x) 2 * min(mean(x <= 0), mean(x >= 0)), numeric(1)),
    mean_difference = vapply(differences, mean, numeric(1)),
    row.names = NULL
  )
}

plot_figure_09 <- function(differences) {
  function(profile) {
    labels <- c(
      correlation = "Lag-1 correlation",
      sd_q05 = "SD: 5% quantile",
      sd_median = "SD: median",
      sd_q95 = "SD: 95% quantile",
      cov_q05 = "Covariance: 5% quantile",
      cov_median = "Covariance: median",
      cov_q95 = "Covariance: 95% quantile"
    )
    old <- graphics::par(no.readonly = TRUE)
    on.exit(graphics::par(old), add = TRUE)
    graphics::par(mfrow = c(3, 3), mar = c(2.2, 3.6, 3, 1), oma = c(3, 0, 3, 0))
    for (name in names(labels)) {
      values <- differences[[name]]
      p_value <- 2 * min(mean(values <= 0), mean(values >= 0))
      graphics::hist(values, breaks = "FD", col = "white", border = "black",
                     xlab = "", main = sprintf("%s\ntwo-sided p = %.2f", labels[[name]], p_value),
                     cex.main = 0.85)
      graphics::abline(v = 0, col = manuscript_palette[["red"]], lwd = 2)
    }
    graphics::plot.new()
    graphics::plot.new()
    graphics::mtext("Generated - observed", side = 1, outer = TRUE, line = 1.2)
    add_provisional_stamp(profile)
  }
}
