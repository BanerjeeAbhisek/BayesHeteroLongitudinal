root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
result_root <- validation_result_root(root)
manifest_root <- file.path(root, "hpc", "hellbender", "manifests")

definitions <- list(
  pilot = list(manifest = "pilot_tasks.csv", file = function(x) {
    file.path(result_root, "pilot", x$model, x$scenario,
              sprintf("replicate_%03d", as.integer(x$replicate)), "fit_status.csv")
  }),
  sbc = list(manifest = "sbc_tasks.csv", file = function(x) {
    file.path(result_root, "sbc", x$model,
              sprintf("replicate_%03d", as.integer(x$replicate)), "fit_status.csv")
  }),
  real = list(manifest = "real_tasks.csv", file = function(x) {
    file.path(result_root, "real", x$model, x$prior_profile,
              "posterior_summary_raw_scale.csv")
  })
)

for (stage in names(definitions)) {
  definition <- definitions[[stage]]
  tasks <- utils::read.csv(file.path(manifest_root, definition$manifest),
                           stringsAsFactors = FALSE)
  complete <- vapply(seq_len(nrow(tasks)), function(i) {
    file <- definition$file(tasks[i, , drop = FALSE])
    if (!file.exists(file) || file.info(file)$size <= 0) return(FALSE)
    tryCatch(nrow(utils::read.csv(file)) >= 1L, error = function(e) FALSE)
  }, logical(1))
  missing <- tasks$task_id[!complete]
  atomic_write_lines(
    if (length(missing)) as.character(missing) else character(),
    file.path(result_root, paste0("missing_", stage, "_task_ids.txt"))
  )
  message(stage, ": ", length(missing), " missing task(s)")
}
