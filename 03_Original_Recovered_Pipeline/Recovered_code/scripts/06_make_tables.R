file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_recovered_project(root)

options <- parse_cli(list(
  input = file.path(root, "results", "simulations", "simulation_results.csv"),
  output = file.path(root, "results", "simulations", "tables")
))
if (!file.exists(options$input)) stop("Simulation results not found: ", options$input)
results <- utils::read.csv(options$input, stringsAsFactors = FALSE)
required <- c("model", "scenario", "beta_msd", "beta_msrd", "covariance_msd", "covariance_msrd")
if (length(setdiff(required, names(results)))) stop("Simulation results have an unexpected schema")
dir.create(options$output, recursive = TRUE, showWarnings = FALSE)

metrics <- required[-(1:2)]
groups <- split(results, interaction(results$model, results$scenario, drop = TRUE))
tables <- lapply(groups, function(x) {
  row <- data.frame(model = x$model[1], scenario = x$scenario[1], replicates = nrow(x))
  for (metric in metrics) {
    row[[paste0(metric, "_mean")]] <- mean(x[[metric]])
    row[[paste0(metric, "_sd")]] <- stats::sd(x[[metric]])
  }
  row
})
table <- do.call(rbind, tables)
table <- table[order(table$scenario, table$model), ]
utils::write.csv(table, file.path(options$output, "simulation_table.csv"), row.names = FALSE)

pdf_file <- file.path(options$output, "simulation_tables.pdf")
grDevices::pdf(pdf_file, width = 15, height = 8.5)
for (scenario in unique(table$scenario)) {
  page <- table[table$scenario == scenario, ]
  if (requireNamespace("gridExtra", quietly = TRUE)) {
    grid::grid.newpage()
    grid::grid.draw(gridExtra::tableGrob(page, rows = NULL))
    grid::grid.text(paste("Recovered simulation results:", scenario), y = 0.96,
                    gp = grid::gpar(fontsize = 16, fontface = "bold"))
  } else {
    graphics::plot.new()
    graphics::title(main = paste("Recovered simulation results:", scenario))
    lines <- capture.output(print(page, row.names = FALSE, digits = 4))
    graphics::text(0.01, 0.9, paste(lines, collapse = "\n"), adj = c(0, 1), family = "mono")
  }
}
grDevices::dev.off()
message("Wrote ", pdf_file)
