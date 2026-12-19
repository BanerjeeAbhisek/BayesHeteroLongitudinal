`%||%` <- function(x, y) if (is.null(x)) y else x

atomic_write_csv <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  temporary <- tempfile(pattern = paste0(".", basename(file)), tmpdir = dirname(file))
  on.exit(unlink(temporary), add = TRUE)
  utils::write.csv(x, temporary, row.names = FALSE)
  if (!file.rename(temporary, file)) stop("Could not install ", file)
  invisible(file)
}

atomic_write_lines <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  temporary <- tempfile(pattern = paste0(".", basename(file)), tmpdir = dirname(file))
  on.exit(unlink(temporary), add = TRUE)
  writeLines(x, temporary)
  if (!file.rename(temporary, file)) stop("Could not install ", file)
  invisible(file)
}

script_project_root <- function(levels = 1L) {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (!length(file_arg)) stop("Cannot determine project root outside Rscript")
  path <- dirname(normalizePath(sub("^--file=", "", file_arg[1]), mustWork = TRUE))
  for (i in seq_len(as.integer(levels))) path <- dirname(path)
  normalizePath(path, mustWork = TRUE)
}

parse_named_args <- function(args = commandArgs(trailingOnly = TRUE)) {
  output <- list()
  for (arg in args) {
    if (!grepl("^--[^=]+=", arg)) next
    pieces <- strsplit(sub("^--", "", arg), "=", fixed = TRUE)[[1]]
    output[[pieces[1]]] <- paste(pieces[-1], collapse = "=")
  }
  output
}

task_row <- function(manifest, task_id) {
  tasks <- utils::read.csv(manifest, stringsAsFactors = FALSE)
  task_id <- as.integer(task_id)
  if (!is.finite(task_id) || task_id < 1L || task_id > nrow(tasks)) {
    stop("Invalid task id ", task_id, " for ", manifest)
  }
  row <- tasks[task_id, , drop = FALSE]
  if (as.integer(row$task_id) != task_id) stop("Manifest task IDs are misaligned")
  row
}

validation_result_root <- function(project_root) {
  file.path(project_root, "results", "validation_v2")
}
