# Hellbender upload and execution guide

This directory runs the recovered manuscript pipeline as restartable Slurm job
arrays on the University of Missouri Hellbender cluster. It uses CPUs only.

## 1. Upload two archives with OnDemand

Upload the code archive to your Hellbender `data` directory and extract it:

```sh
mkdir -p ~/data/ssm_recovery
cd ~/data/ssm_recovery
tar -xzf Hellbender_SSM_code_2026-08-19_v2.tar.gz
```

The prepared real dataset is deliberately supplied as a separate controlled
archive. Upload it only to storage approved for its data classification, then
extract it into the same directory:

```sh
cd ~/data/ssm_recovery
tar -xzf Hellbender_SSM_controlled_data_2026-08-19_v2.tar.gz
```

After both extractions this file must exist:

```text
~/data/ssm_recovery/Recovered_code/data/derived/analysis_data.rds
```

The raw source CSV is not needed and is not included. The analysis RDS contains
subject-level research measurements and must be handled according to the
project's IRB/data-use requirements. Hellbender storage is not backed up.

## 2. Configure R

Do not run analysis or transfer large files on the login node. In an OnDemand
Shell Access window, request a short interactive allocation to inspect modules:

```sh
salloc --partition=interactive --time=00:30:00 --mem=4G --ntasks=1
module spider R
Rscript --version
exit
```

Edit `hpc/hellbender/config.env`. It is preconfigured with the
your Slurm account. If `Rscript` was
unavailable until a module was loaded, set `HB_R_MODULE` to that exact module
name. The recovered samplers are CPU-only, so the partition remains `general`;
do not copy the QNet jobs' `gpu` partition or CUDA module into this workflow.

## 3. Install packages and prove the pipeline

From the extracted project directory:

```sh
cd ~/data/ssm_recovery/Recovered_code
bash hpc/hellbender/submit_setup.sh
bash hpc/hellbender/status.sh
```

Wait for setup to finish successfully, then submit the smoke pipeline:

```sh
bash hpc/hellbender/submit_smoke.sh
```

It runs a preflight followed by the complete low-cost pipeline and checks that
all nine provisional figures and all expected tables were produced. Logs are
under `hpc/hellbender/logs/`; smoke products are under
`results/manuscript/smoke/`.

If package installation cannot reach CRAN, inspect the setup error log and ask
Research Support Solutions which R module or local package mirror to use.

## 4. Benchmark before the full run

```sh
bash hpc/hellbender/submit_benchmark.sh
```

Review `results/manuscript/full/benchmark_real_chains.csv`. The extrapolation is
only a screening estimate. Each real-data cell must finish inside the configured
47.5-hour request and the `general` partition's two-day limit. If a projection
is close to or above the limit, consult RSS/your PI about a priority partition,
or revise and validate the computation plan before submission.

When the benchmark is acceptable, change this line in `config.env`:

```sh
HB_ALLOW_FULL_SUBMIT="YES"
```

## 5. Submit the publication-scale pipeline

```sh
bash hpc/hellbender/submit_full.sh
```

The submission graph is:

```text
preflight
  |-- accuracy arrays: 2 x 800 cells (M0-M3 x D0-D3 x 100 replicates)
  |-- sensitivity array:   60 cells (6 alpha values x 10 replicates)
  `-- real-data array:      16 cells (M0-M3 x 4 chains)
                 |
                 `-- assemble, verify tables, and verify Figures 1-9
```

Up to `HB_MAX_CONCURRENT` cells run at once. Existing valid cell files are
skipped, so retries are safe with `overwrite=false`. The final results are in
`results/manuscript/full/`.

The submission helper changes to the project root before calling `sbatch`, and
each compute job anchors itself with `SLURM_SUBMIT_DIR`. This follows the same
directory convention as the successful QNet jobs and avoids depending on the
temporary Slurm spool location of the copied batch script.

Hellbender limits the numeric index of a Slurm array. Both accuracy chunks
therefore use scheduler IDs 1-800; the second passes an offset of 800 so its
workers read manifest tasks 801-1600.

## 6. Recover failed cells

Create a small batch report after arrays stop:

```sh
bash hpc/hellbender/submit_missing_report.sh
```

The three `results/manuscript/full/missing_*_task_ids.txt` files contain Slurm
array IDs. An empty file means the stage is complete. Retry only listed IDs:

```sh
bash hpc/hellbender/resubmit_stage.sh accuracy '14,28,103-107'
bash hpc/hellbender/resubmit_stage.sh accuracy '1-800' 800
bash hpc/hellbender/resubmit_stage.sh sensitivity '5,9'
bash hpc/hellbender/resubmit_stage.sh real '3'
```

Accuracy manifest tasks 801-1600 must be converted to scheduler IDs 1-800 and
submitted with the third-argument offset `800`. It is safe to retry the whole
second chunk as shown: cells with existing result files exit immediately.

After all reports are empty, submit assembly again:

```sh
bash hpc/hellbender/submit_assemble.sh
```

Do not treat completion alone as scientific validation. Review R-hat files,
trace plots, sensitivity behavior, and manuscript assumptions before reporting
results.

Current Hellbender documentation:
https://itrss-wiki.rnet.missouri.edu/pub/hpc/hellbender
