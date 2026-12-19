parse_cli <- function(defaults, args = commandArgs(trailingOnly = TRUE)) {
  values <- defaults
  if (!length(args)) {
    return(values)
  }
  for (arg in args) {
    if (!startsWith(arg, "--") || !grepl("=", arg, fixed = TRUE)) {
      stop("Arguments must use --name=value syntax; received: ", arg)
    }
    pair <- strsplit(sub("^--", "", arg), "=", fixed = TRUE)[[1]]
    key <- pair[1]
    raw <- paste(pair[-1], collapse = "=")
    if (!key %in% names(defaults)) {
      stop("Unknown argument --", key)
    }
    template <- defaults[[key]]
    values[[key]] <- if (is.logical(template)) {
      normalized <- tolower(raw)
      if (!normalized %in% c("true", "false", "1", "0", "yes", "no")) {
        stop("--", key, " must be true or false")
      }
      normalized %in% c("true", "1", "yes")
    } else if (is.integer(template)) {
      as.integer(raw)
    } else if (is.numeric(template)) {
      as.numeric(raw)
    } else {
      raw
    }
  }
  values
}

csv_values <- function(x) {
  trimws(strsplit(x, ",", fixed = TRUE)[[1]])
}

script_project_root <- function() {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (!length(file_arg)) {
    return(normalizePath(getwd(), mustWork = TRUE))
  }
  script <- normalizePath(sub("^--file=", "", file_arg[1]), mustWork = TRUE)
  normalizePath(file.path(dirname(script), ".."), mustWork = TRUE)
}
