root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), ".."), mustWork = TRUE)

cran <- "https://cloud.r-project.org"
required_cran <- c("MASS", "posterior", "loo", "jsonlite")
missing <- required_cran[!vapply(required_cran, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing, repos = cran)

if (!requireNamespace("cmdstanr", quietly = TRUE)) {
  install.packages(
    "cmdstanr",
    repos = c("https://stan-dev.r-universe.dev", CRAN = cran)
  )
}

cmdstan_parent <- Sys.getenv("HB_CMDSTAN_PARENT", file.path(Sys.getenv("HOME"), "data", "cmdstan"))
dir.create(cmdstan_parent, recursive = TRUE, showWarnings = FALSE)
installations <- list.dirs(cmdstan_parent, recursive = FALSE, full.names = TRUE)
valid <- installations[file.exists(file.path(installations, "bin", "stanc"))]
if (!length(valid)) {
  cmdstanr::install_cmdstan(
    dir = cmdstan_parent,
    cores = as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", "4")),
    quiet = FALSE
  )
  installations <- list.dirs(cmdstan_parent, recursive = FALSE, full.names = TRUE)
  valid <- installations[file.exists(file.path(installations, "bin", "stanc"))]
}
if (!length(valid)) stop("CmdStan installation did not produce bin/stanc")
cmdstan_path <- valid[which.max(file.info(valid)$mtime)]
cmdstanr::set_cmdstan_path(cmdstan_path)
writeLines(normalizePath(cmdstan_path), file.path(root, "hpc", "hellbender", "cmdstan_path.txt"))

source(file.path(root, "R", "load_project.R"))
load_validation_project(root)
compile_validation_models(root)

message("R version: ", R.version.string)
message("CmdStan path: ", cmdstanr::cmdstan_path())
message("Compiled models: ", paste(validation_models, collapse = ", "))
