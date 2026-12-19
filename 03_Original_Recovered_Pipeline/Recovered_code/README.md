# Recovered SSM longitudinal Bayesian project

This directory is a clean, runnable reconstruction of the abandoned
`SSM Project`. It contains corrected M0-M3 samplers, the original C++ sampler
core, deterministic simulation scenarios, real-data preparation and fitting,
model-independent diagnostics, and table generation.

The source recovery was performed on 2026-08-18. The abandoned directory was
treated as read-only. See `docs/RECOVERY_CHANGES.md` for the exact corrections
and `docs/MODEL_NOTES.md` for statistical caveats.

## Project status

- M0-M3 R files parse and can be loaded from a fresh R session.
- M0, M1, M2, and the latest M3 formulation have small executable smoke tests.
- The C++ core compiles and has a separate smoke test.
- The analysis dataset is rebuilt deterministically from the recovered CSV.
- Long historical fits are not accepted as convergence evidence. New real-data
  runs default to four independent chains and emit R-hat and trace diagnostics.

The pure-R samplers are research code and can be slow. Always run the smoke
tests before launching the default 100-replicate simulations or 10,000-iteration
real-data fits.

For the University of Missouri Hellbender cluster, use the Slurm array workflow
in `hpc/hellbender/README.md`. It separates the uploadable code from the
controlled prepared dataset, benchmarks the real-data samplers, resumes failed
cells, and assembles the complete nine-figure manuscript output.

## Quick start

From this directory:

```sh
Rscript scripts/00_install_dependencies.R
Rscript scripts/01_prepare_data.R
Rscript tests/run_tests.R
Rscript scripts/02_smoke_test.R
```

Compile and test the recovered high-performance core:

```sh
Rscript scripts/07_cpp_smoke_test.R
```

## Complete manuscript pipeline

The manuscript pipeline regenerates Figures 1-9 in both PNG and PDF formats,
performs posterior predictive checks, runs the M0-M3 simulation-accuracy study,
and writes machine-readable and PDF tables.

First run the verified smoke profile:

```sh
Rscript scripts/08_run_manuscript_pipeline.R \
  --profile=smoke --seed=20250101 --overwrite=true
Rscript scripts/09_verify_manuscript_outputs.R --profile=smoke
```

Smoke outputs are written to `results/manuscript/smoke/`. Every figure and
table is visibly marked `PROVISIONAL SMOKE OUTPUT`; these runs validate code
and layout but are not scientific estimates.

Run the publication-scale configuration with:

```sh
Rscript scripts/08_run_manuscript_pipeline.R \
  --profile=full --seed=20250101 --overwrite=false
Rscript scripts/09_verify_manuscript_outputs.R --profile=full
```

The full profile restores the manuscript-scale sensitivity experiment,
100-replicate M0-M3 accuracy study, and four-chain real-data fits. It is
computationally expensive. Cell-level caches make the simulations resumable;
leave `--overwrite=false` when resuming an interrupted run. Full results still
require convergence and scientific review before they are inserted into a
paper. See `docs/MANUSCRIPT_PIPELINE.md` for the figure mapping and caveats.

## Simulation analysis

A small validation run:

```sh
Rscript scripts/03_run_simulations.R \
  --models=m0,m1,m2,m3 \
  --scenarios=D0,D1,D2,D3 \
  --replicates=2 \
  --subjects=20 \
  --visits=5 \
  --iterations=50 \
  --burn=10 \
  --seed=20250101
Rscript scripts/06_make_tables.R
```

The intended full historical-scale run is:

```sh
Rscript scripts/03_run_simulations.R \
  --replicates=100 --subjects=100 --visits=10 \
  --iterations=500 --burn=100 --seed=20250101
Rscript scripts/06_make_tables.R
```

Each replicate writes to its own file under
`results/simulations/<model>/<scenario>/`. This prevents the abandoned
workflow's cross-regime append error and makes interrupted runs resumable.
Existing replicates are skipped unless `--overwrite=true` is supplied.

Scenarios are:

| Scenario | Random-intercept scale | Serial scale/correlation |
|---|---|---|
| D0 | Homogeneous | Homogeneous |
| D1 | Heterogeneous | Homogeneous |
| D2 | Homogeneous | Heterogeneous |
| D3 | Heterogeneous | Heterogeneous |

The old serial-correlation grid ended at exactly 1, which creates a singular
AR covariance. The recovered scenarios cap it at 0.95.

## Real-data analysis

Prepare the recovered Cleveland longitudinal data:

```sh
Rscript scripts/01_prepare_data.R
```

This produces a 537-subject by 5-visit analysis object after subject-level
missingness and static-profile exclusions. The raw cohort has 577 subjects.

Start with a short run:

```sh
Rscript scripts/04_fit_real_data.R \
  --models=m0 \
  --iterations=100 --burn=20 --chains=2 \
  --seed=20250411
```

The full configured run is:

```sh
Rscript scripts/04_fit_real_data.R \
  --models=m0,m1,m2,m3 \
  --iterations=10000 --burn=2000 --chains=4 \
  --seed=20250411
```

Per model, the workflow writes:

- `chains.rds` — all independent chain objects;
- `coefficients.csv` and `hyperparameters.csv` — posterior summaries;
- `fit_metrics.csv` — descriptive in-sample checks;
- `rhat.csv` — between-chain convergence diagnostic;
- `diagnostics.pdf` — trace and marginal plots;
- `fitted_mean.csv` and `run_metadata.csv`.

Recompute diagnostics without refitting:

```sh
Rscript scripts/05_summarize_real_data.R --burn=2000
```

Do not interpret observational beta estimates against the simulation vector
`c(20,2,1)`. The recovered workflow deliberately omits that invalid comparison.

## Layout

```text
R/                    canonical data, model, API, and diagnostic functions
R/models/             corrected M0-M3 pure-R samplers
src/                  recovered Rcpp sampler core and sitmo header
scripts/              executable workflows
tests/                static, data, numerical, and model smoke tests
data/raw/              recovered source CSV (access-controlled research data)
data/derived/          deterministic prepared analysis object
results/               generated simulation and real-data outputs
legacy/                quarantined historical source retained for provenance
docs/                  correction log and model notes
```

## Reproducibility rules

1. Run scripts from any directory; paths resolve from the script location.
2. Supply and record a seed. Replicate and chain seeds are deterministically
   derived from the master seed.
3. Never append unrelated replicates to one anonymous text file.
4. Preserve per-replicate output and run metadata.
5. Use multiple chains for scientific real-data fits.
6. Treat R-hat, trace plots, and effective sampling—not iteration count alone—as
   evidence for or against convergence.
7. Do not commit or redistribute the raw CSV without confirming data rights.
