root <- normalizePath(file.path(dirname(sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "config", "validation.R"))
output <- file.path(root, "hpc", "hellbender", "manifests")
dir.create(output, recursive = TRUE, showWarnings = FALSE)
master_seed <- 20260821L

pilot_settings <- validation_profile("pilot")
pilot <- expand.grid(
  replicate = seq_len(pilot_settings$replicates),
  scenario = pilot_settings$scenarios,
  model = validation_models,
  KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
)
pilot$task_id <- seq_len(nrow(pilot))
pilot$seed <- master_seed + 100000L + pilot$task_id * 10L
pilot <- pilot[, c("task_id", "model", "scenario", "replicate", "seed")]

sbc_settings <- validation_profile("sbc")
sbc <- expand.grid(
  replicate = seq_len(sbc_settings$replicates),
  model = validation_models,
  KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
)
sbc$task_id <- seq_len(nrow(sbc))
sbc$seed <- master_seed + 300000L + sbc$task_id * 10L
sbc <- sbc[, c("task_id", "model", "replicate", "seed")]

real <- expand.grid(
  prior_profile = real_prior_profiles,
  model = validation_models,
  KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
)
real$task_id <- seq_len(nrow(real))
real$seed <- master_seed + 500000L + real$task_id * 10L
real <- real[, c("task_id", "model", "prior_profile", "seed")]

utils::write.csv(pilot, file.path(output, "pilot_tasks.csv"), row.names = FALSE)
utils::write.csv(sbc, file.path(output, "sbc_tasks.csv"), row.names = FALSE)
utils::write.csv(real, file.path(output, "real_tasks.csv"), row.names = FALSE)
message("Wrote ", nrow(pilot), " pilot, ", nrow(sbc), " SBC, and ",
        nrow(real), " real-data/prior tasks")
