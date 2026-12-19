# Manuscript-output pipeline

## Purpose

`scripts/08_run_manuscript_pipeline.R` is the single entry point for rebuilding
the numerical outputs of the recovered manuscript. It regenerates figures from
data and posterior output; it does not copy the abandoned PNG files.

Two profiles are deliberately separated:

- `smoke` checks every stage quickly and watermarks every artifact as
  provisional. Its estimates must not be quoted.
- `full` uses the intended simulation scale, fits four real-data chains per
  model, and produces candidate publication outputs. Convergence diagnostics
  and scientific review remain mandatory.

The settings are explicit in `config/manuscript.R`. Both profiles use fixed,
recorded seeds. Intermediate sensitivity cells and simulation replicates are
cached so interrupted work can be resumed safely.

## Figure map

| Figure | Generated content | Main source |
|---|---|---|
| 1 | Real-data trajectories, transformed within-profile variation, random intercepts, lag-1 residual correlations | Recovered Cleveland CSV and an ordinary random-intercept AR(1) diagnostic fit |
| 2 | Simulated trajectories, random intercept/time effects, realized serial dependence | Corrected trend-plus-AR data generator |
| 3 | MCMC trace diagnostics | Representative heterogeneous trend-model fit at alpha = 1 |
| 4 | Posterior marginal diagnostics | Same representative fit as Figure 3 |
| 5 | Ordered Dirichlet-share log spacings | Monte Carlo evaluation of the prior described in Section 4.1 |
| 6 | Ordered serial-covariance determinant-share log spacings | Monte Carlo evaluation of the prior described in Section 4.2 |
| 7 | Correlation and variance estimates across heterogeneity levels | Ordinary homogeneous model versus recovered heterogeneous C++ sampler |
| 8 | Fixed-effect estimates across heterogeneity levels | Same controlled sensitivity study as Figure 7 |
| 9 | Seven centered posterior-predictive discrepancies and Bayesian p-values | Representative heterogeneous posterior fit |

Every figure is written as a high-resolution PNG and a vector PDF. The
`figure_manifest.csv` file records paths, sizes, checksums, profile, and figure
numbers. `scripts/09_verify_manuscript_outputs.R` verifies this manifest and all
required table files.

## Tables

The M0-M3 accuracy stage computes four discrepancies for three targets:

- theta: subject/visit conditional means;
- nu: the unique elements of the average covariance matrix;
- beta: fixed-effect coefficients;
- ASD, ASRB, AAD, and ARD for every target;
- central 95% interval coverage for every target.

Replicate-level values, Q1/mean/Q3/SD summaries, scenario-specific CSV files,
and a combined PDF are written under `tables/`. This replaces the abandoned
workflow that mixed scenario labels and replicate files.

## Commands

From the project directory:

```sh
Rscript scripts/00_install_dependencies.R
Rscript scripts/01_prepare_data.R
Rscript tests/run_tests.R
Rscript scripts/07_cpp_smoke_test.R
Rscript scripts/08_run_manuscript_pipeline.R --profile=smoke --overwrite=true
Rscript scripts/09_verify_manuscript_outputs.R --profile=smoke
```

After smoke validation:

```sh
Rscript scripts/08_run_manuscript_pipeline.R --profile=full --overwrite=false
Rscript scripts/09_verify_manuscript_outputs.R --profile=full
```

Use `--overwrite=true` only when intentionally replacing cached cells.

## Interpretation safeguards

The raw cohort contains 577 subjects; complete-case and static-profile rules
produce the 537-subject analysis object. Figure 1 states what it analyzes via
the saved preprocessing table.

The corrected workflow does not attempt to reproduce the historical table
numbers exactly. The abandoned files had inconsistent replicate counts,
disabled seeding, and a truth leak in an old M3 branch. Corrected results may
therefore differ, which is expected. Publication use requires checking the
full-run trace plots, interval coverage, model assumptions, and any remaining
manuscript notation with the statistical authors.
