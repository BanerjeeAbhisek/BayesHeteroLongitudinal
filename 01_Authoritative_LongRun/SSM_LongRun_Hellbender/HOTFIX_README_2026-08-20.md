# Hellbender sampler hotfix (2026-08-20)

This hotfix replaces unbounded rejection loops in M0-M3 with bounded draws that
target the same truncated conditional distributions. It also adds a meaningful
publication-scale benchmark and offset-aware accuracy retries.

## Current stalled run

The following current jobs cannot finish within their time limits at their
observed rates. Cancel only these remaining jobs; completed atomic result files
are preserved:

```sh
scancel 16656314 16656316_14 16656317
```

## Install from the project root

Before extracting, make a recoverable backup of the replaced files:

```sh
cd ~/data/ssm_recovery/Recovered_code
tar -czf sampler_pre_hotfix_2026-08-20.tar.gz \
  R/core_utils.R R/models/m0.R R/models/m1.R R/models/m2.R R/models/m3.R \
  hpc/hellbender/resubmit_stage.sh
```

Upload the hotfix archive and its SHA256 file into this directory, then run:

```sh
sha256sum -c Hellbender_SSM_sampler_hotfix_2026-08-20.sha256
tar -xzf Hellbender_SSM_sampler_hotfix_2026-08-20.tar.gz
bash -n hpc/hellbender/resubmit_stage.sh
```

## Validate on a compute node

```sh
bash hpc/hellbender/submit_hotfix_benchmark.sh
```

After that job completes with exit code 0, inspect:

```sh
cat results/manuscript/full/benchmark_sampler_hotfix.csv
```

The benchmark covers 500 iterations for representative M0-M3 D2 simulations
and 1,000 iterations of the exact M3 real-data seed that stalled.

## Resume without discarding completed results

Retry the whole second scheduler chunk. Existing result files are detected and
skipped, while missing manifest tasks 801-1600 are mapped with offset 800:

```sh
bash hpc/hellbender/resubmit_stage.sh accuracy '1-800' 800
bash hpc/hellbender/resubmit_stage.sh real '14'
```

After both retries finish, generate the missing-task report:

```sh
bash hpc/hellbender/submit_missing_report.sh
```

Wait for that report job, then inspect:

```sh
cat results/manuscript/full/missing_accuracy_task_ids.txt
cat results/manuscript/full/missing_sensitivity_task_ids.txt
cat results/manuscript/full/missing_real_task_ids.txt
```

When all three files are empty, submit final assembly and verification:

```sh
bash hpc/hellbender/submit_assemble.sh
```
