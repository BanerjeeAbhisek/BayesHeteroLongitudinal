file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- normalizePath(file.path(dirname(sub("^--file=", "", file_arg[1])), "..", ".."), mustWork = TRUE)
source(file.path(root, "config", "manuscript.R"))

args <- commandArgs(trailingOnly = TRUE)
profile_arg <- sub("^--profile=", "", grep("^--profile=", args, value = TRUE))
seed_arg <- sub("^--seed=", "", grep("^--seed=", args, value = TRUE))
output_arg <- sub("^--output=", "", grep("^--output=", args, value = TRUE))
profile <- if (length(profile_arg)) profile_arg[1] else "full"
master_seed <- if (length(seed_arg)) as.integer(seed_arg[1]) else 20250101L
output <- if (length(output_arg)) output_arg[1] else
  file.path(root, "hpc", "hellbender", "manifests")
settings <- manuscript_profile(profile)
dir.create(output, recursive = TRUE, showWarnings = FALSE)

accuracy <- expand.grid(
  replicate = seq_len(settings$accuracy$replicates),
  model_index = seq_along(paste0("m", 0:3)),
  scenario_index = seq_along(paste0("D", 0:3)),
  KEEP.OUT.ATTRS = FALSE
)
accuracy$model <- paste0("m", accuracy$model_index - 1L)
accuracy$scenario <- paste0("D", accuracy$scenario_index - 1L)
accuracy$seed <- master_seed + 1000L + accuracy$scenario_index * 100000L +
  accuracy$model_index * 10000L + accuracy$replicate
accuracy$task_id <- seq_len(nrow(accuracy))
accuracy <- accuracy[, c("task_id", "model", "scenario", "replicate", "seed")]

sensitivity <- expand.grid(
  replicate = seq_len(settings$sensitivity$replicates),
  alpha_index = seq_along(settings$sensitivity$alpha),
  KEEP.OUT.ATTRS = FALSE
)
sensitivity$alpha <- settings$sensitivity$alpha[sensitivity$alpha_index]
sensitivity$seed <- master_seed + 700L + sensitivity$alpha_index * 10000L +
  sensitivity$replicate
sensitivity$task_id <- seq_len(nrow(sensitivity))
sensitivity <- sensitivity[, c("task_id", "alpha", "replicate", "seed")]

models <- settings$real_data$models
real <- expand.grid(
  chain = seq_len(settings$real_data$chains),
  model_index = seq_along(models),
  KEEP.OUT.ATTRS = FALSE
)
real$model <- models[real$model_index]
real$seed <- master_seed + 2000L + real$model_index * 10000L + real$chain - 1L
real$task_id <- seq_len(nrow(real))
real <- real[, c("task_id", "model", "chain", "seed")]

utils::write.csv(accuracy, file.path(output, "accuracy_tasks.csv"), row.names = FALSE)
utils::write.csv(sensitivity, file.path(output, "sensitivity_tasks.csv"), row.names = FALSE)
utils::write.csv(real, file.path(output, "real_chain_tasks.csv"), row.names = FALSE)
message("Wrote ", nrow(accuracy), " accuracy, ", nrow(sensitivity),
        " sensitivity, and ", nrow(real), " real-chain tasks to ", output)
