#!/usr/bin/env Rscript

options(
  stringsAsFactors = FALSE,
  # Prevent grid/ggplot sizing operations from leaving an incidental Rplots.pdf.
  device = function(...) grDevices::pdf(NULL)
)

args <- commandArgs(trailingOnly = TRUE)
script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
script_file <- if (length(script_arg)) sub("^--file=", "", script_arg[1]) else "make_journal_figures.R"
bundle_dir <- normalizePath(dirname(script_file), mustWork = TRUE)

archive_root <- if (length(args) >= 1L) {
  normalizePath(args[1], mustWork = TRUE)
} else {
  normalizePath(file.path(bundle_dir, "..", ".."), mustWork = TRUE)
}

out_dir <- if (length(args) >= 2L) args[2] else file.path(bundle_dir, "generated")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
out_dir <- normalizePath(out_dir, mustWork = TRUE)

needed <- c("ggplot2", "gridExtra", "gtable")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Missing R package(s): ", paste(missing, collapse = ", "))

raw_csv <- file.path(
  archive_root, "04_Controlled_Data", "Raw_and_Documentation", "data", "raw",
  "anish.ced.cohort.0.csv"
)
summary_csv <- file.path(
  archive_root, "02_Outputs", "LongRun_2026-08-25", "tables",
  "longrun_accuracy_summary.csv"
)
report_figures <- file.path(
  archive_root, "00_Manuscripts_and_Reports", "SSM_Comprehensive_LongRun_Report", "figures"
)

sources <- c(
  raw_csv,
  summary_csv,
  file.path(report_figures, "Figure_07_heterogeneity_sensitivity.pdf"),
  file.path(report_figures, "Figure_08_beta_sensitivity.pdf"),
  file.path(report_figures, "Figure_15_real_trace_montage.pdf")
)
if (any(!file.exists(sources))) {
  stop("Missing source file(s):\n", paste(sources[!file.exists(sources)], collapse = "\n"))
}

theme_journal <- function() {
  ggplot2::theme_bw(base_size = 10) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.border = ggplot2::element_blank(),
      axis.line = ggplot2::element_line(colour = "black", linewidth = 0.5),
      plot.title = ggplot2::element_text(face = "bold", size = 12, hjust = 0),
      legend.title = ggplot2::element_blank(),
      legend.position = "bottom",
      plot.margin = ggplot2::margin(5, 8, 5, 5)
    )
}

save_grid_pdf <- function(path, grob, width, height) {
  grDevices::pdf(path, width = width, height = height, onefile = FALSE,
                 family = "Helvetica", useDingbats = FALSE)
  on.exit(grDevices::dev.off(), add = TRUE)
  grid::grid.newpage()
  grid::grid.draw(grob)
}

extract_legend <- function(plot) {
  g <- ggplot2::ggplotGrob(plot)
  idx <- which(vapply(g$grobs, function(x) x$name, character(1)) == "guide-box")
  if (!length(idx)) return(NULL)
  g$grobs[[idx[1]]]
}

# -----------------------------------------------------------------------------
# Main article Figure 1: empirical score distributions.
# The analysis cohort follows the recovered preprocessing rule: retain children
# complete on ATTT, BSTOTR, and H3EDGRD, then exclude constant ATTT profiles.
# -----------------------------------------------------------------------------
raw <- utils::read.csv(raw_csv, check.names = FALSE)
required <- c("IDM", "ATTT", "BSTOTR", "H3EDGRD")
stopifnot(all(required %in% names(raw)))

by_child <- split(raw, raw$IDM)
complete_child <- vapply(
  by_child,
  function(d) all(stats::complete.cases(d[, c("ATTT", "BSTOTR", "H3EDGRD")])),
  logical(1)
)
analysis <- do.call(rbind, by_child[complete_child])
constant_child <- tapply(analysis$ATTT, analysis$IDM, function(z) length(unique(z)) == 1L)
analysis <- analysis[!analysis$IDM %in% names(constant_child)[constant_child], ]
rownames(analysis) <- NULL

child_sd <- data.frame(
  IDM = names(tapply(analysis$ATTT, analysis$IDM, stats::sd)),
  sd = as.numeric(tapply(analysis$ATTT, analysis$IDM, stats::sd))
)
mean_score <- mean(analysis$ATTT)
median_sd <- stats::median(child_sd$sd)

stopifnot(
  nrow(analysis) == 2685L,
  length(unique(analysis$IDM)) == 537L,
  sum(analysis$ATTT == 50) == 633L,
  round(mean_score, 1) == 57.3,
  round(median_sd, 1) == 4.4
)

p1a <- ggplot2::ggplot(analysis, ggplot2::aes(x = ATTT)) +
  ggplot2::geom_histogram(
    binwidth = 2, boundary = 49.5,
    fill = "#BFD8E8", colour = "white", linewidth = 0.25
  ) +
  ggplot2::geom_vline(xintercept = mean_score, colour = "#D7191C", linewidth = 0.6) +
  ggplot2::annotate(
    "segment", x = 84.5, xend = 88, y = 1440, yend = 1440,
    colour = "#D7191C", linewidth = 0.6
  ) +
  ggplot2::annotate("text", x = 88.7, y = 1440, label = "Mean = 57.3", hjust = 0, size = 3.0) +
  ggplot2::scale_x_continuous(breaks = seq(50, 100, 10)) +
  ggplot2::scale_y_continuous(breaks = seq(0, 1500, 300), expand = c(0, 0)) +
  ggplot2::coord_cartesian(xlim = c(48, 102), ylim = c(0, 1500)) +
  ggplot2::labs(
    title = "A   Distribution of attention scores",
    x = "ATT T-scores", y = "Observations"
  ) +
  theme_journal() +
  ggplot2::theme(legend.position = "none")

p1b <- ggplot2::ggplot(child_sd, ggplot2::aes(x = sd)) +
  ggplot2::geom_histogram(
    bins = 28, fill = "#B9DED8", colour = "white", linewidth = 0.25
  ) +
  ggplot2::geom_vline(xintercept = median_sd, colour = "#E66101", linewidth = 0.6) +
  ggplot2::annotate(
    "segment", x = 12.2, xend = 13.4, y = 62, yend = 62,
    colour = "#E66101", linewidth = 0.6
  ) +
  ggplot2::annotate("text", x = 13.6, y = 62, label = "Median = 4.4", hjust = 0, size = 3.0) +
  ggplot2::scale_x_continuous(breaks = seq(0, 17.5, 2.5)) +
  ggplot2::scale_y_continuous(breaks = seq(0, 60, 10), expand = c(0, 0)) +
  ggplot2::coord_cartesian(xlim = c(0, 18), ylim = c(0, 66)) +
  ggplot2::labs(
    title = "B   Variation within children",
    x = "Subject-specific SD", y = "Subjects"
  ) +
  theme_journal() +
  ggplot2::theme(legend.position = "none")

figure1 <- gridExtra::arrangeGrob(p1a, p1b, ncol = 2, widths = c(1, 1))
save_grid_pdf(file.path(out_dir, "Dey_Figure1.pdf"), figure1, 9.0, 3.45)

# -----------------------------------------------------------------------------
# Main article Figure 2: population-average covariance recovery.
# Each point is the recovered long-run summary over 10 replicates and the 55
# lower-triangular covariance entries for one fitted-model / scenario cell.
# -----------------------------------------------------------------------------
acc <- utils::read.csv(summary_csv, check.names = FALSE)
coverage <- subset(acc, target == "nu" & metric == "ASD",
                   select = c("scenario", "model", "coverage", "replicates"))
error <- subset(acc, target == "nu" & metric == "AAD",
                select = c("scenario", "model", "mean", "replicates"))
names(error)[names(error) == "mean"] <- "aad"

coverage$scenario <- factor(coverage$scenario, levels = paste0("D", 0:3))
error$scenario <- factor(error$scenario, levels = paste0("D", 0:3))
coverage$model <- factor(coverage$model, levels = paste0("M", 0:3))
error$model <- factor(error$model, levels = paste0("M", 0:3))
stopifnot(nrow(coverage) == 16L, nrow(error) == 16L,
          all(coverage$replicates == 10L), all(error$replicates == 10L))

model_colours <- c(M0 = "#37474F", M1 = "#A33D1E", M2 = "#2B7A78", M3 = "#76508E")
model_shapes <- c(M0 = 16, M1 = 15, M2 = 17, M3 = 18)
pd <- ggplot2::position_dodge(width = 0.42)

base_scatter <- list(
  ggplot2::geom_point(
    ggplot2::aes(colour = model, shape = model),
    position = pd, size = 2.8, stroke = 0.35
  ),
  ggplot2::scale_colour_manual(values = model_colours),
  ggplot2::scale_shape_manual(values = model_shapes),
  ggplot2::labs(x = "Generating scenario", colour = NULL, shape = NULL),
  theme_journal()
)

p2a <- ggplot2::ggplot(coverage, ggplot2::aes(x = scenario, y = coverage)) +
  base_scatter +
  ggplot2::geom_hline(yintercept = 0.95, linetype = 2, linewidth = 0.55) +
  ggplot2::scale_y_continuous(
    breaks = c(0.40, 0.60, 0.80, 0.95), limits = c(0.35, 1.02)
  ) +
  ggplot2::labs(title = "A   Interval coverage", y = "Coverage of 95% intervals")

p2b <- ggplot2::ggplot(error, ggplot2::aes(x = scenario, y = aad)) +
  base_scatter +
  ggplot2::scale_y_continuous(breaks = seq(0, 30, 10), limits = c(-1, 34)) +
  ggplot2::labs(title = "B   Absolute estimation error", y = "Mean absolute error")

legend <- extract_legend(p2a)
p2a <- p2a + ggplot2::theme(legend.position = "none")
p2b <- p2b + ggplot2::theme(legend.position = "none")
figure2 <- gridExtra::arrangeGrob(
  gridExtra::arrangeGrob(p2a, p2b, ncol = 2), legend,
  ncol = 1, heights = c(9.2, 1.0)
)
save_grid_pdf(file.path(out_dir, "Dey_Figure2.pdf"), figure2, 7.9, 4.65)

# -----------------------------------------------------------------------------
# Supporting-information components. These are preserved byte-for-byte from
# the archived authoritative output because the journal files use these same
# panels under different filenames.
# -----------------------------------------------------------------------------
copy_map <- c(
  sensitivity_covariance.pdf = file.path(report_figures, "Figure_07_heterogeneity_sensitivity.pdf"),
  sensitivity_coefficients.pdf = file.path(report_figures, "Figure_08_beta_sensitivity.pdf"),
  clinical_traces.pdf = file.path(report_figures, "Figure_15_real_trace_montage.pdf")
)
for (dest in names(copy_map)) {
  ok <- file.copy(copy_map[[dest]], file.path(out_dir, dest), overwrite = TRUE, copy.mode = TRUE)
  if (!ok) stop("Could not copy ", copy_map[[dest]])
}

manifest <- data.frame(
  journal_filename = c("Dey_Figure1.pdf", "Dey_Figure2.pdf", names(copy_map)),
  role = c(
    "Main Figure 1", "Main Figure 2",
    "Supplement S1 covariance panels", "Supplement S1 coefficient panels",
    "Supplement S2 clinical trace panels"
  ),
  provenance = c(
    raw_csv, summary_csv, unname(copy_map)
  ),
  sha256 = NA_character_
)

sha_tool <- Sys.which("shasum")
if (nzchar(sha_tool)) {
  manifest$sha256 <- vapply(manifest$journal_filename, function(f) {
    line <- system2(sha_tool, c("-a", "256", shQuote(file.path(out_dir, f))), stdout = TRUE)
    strsplit(line[1], "[[:space:]]+")[[1]][1]
  }, character(1))
}
utils::write.csv(manifest, file.path(out_dir, "figure_provenance_manifest.csv"), row.names = FALSE)

cat("Generated and verified five journal figure assets in:\n", out_dir, "\n", sep = "")
cat("Main Figure 1 cohort: ", length(unique(analysis$IDM)), " children, ", nrow(analysis), " observations\n", sep = "")
cat("Main Figure 1 summaries: mean=", round(mean_score, 1), ", median within-child SD=", round(median_sd, 1), "\n", sep = "")
cat("Main Figure 2: 16 model/scenario cells, 10 replicates per cell\n")

