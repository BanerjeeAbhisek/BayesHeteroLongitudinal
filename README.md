# Bayesian scale mixtures for heterogeneous longitudinal covariance

This repository contains the public reproducibility materials recovered and
assembled for the M0--M3 longitudinal covariance project. It includes the R
implementations, simulation generators, Hellbender/SLURM workflows, aggregate
simulation and real-data summaries, manuscript-supporting figures and tables,
and documentation of the recovery process.

## Authoritative analysis

The paper-producing workflow is in
`01_Authoritative_LongRun/SSM_LongRun_Hellbender/`. The completed design was:

- 4 fitted models (M0--M3) by 4 scenarios (D0--D3) by 10 replicates;
- 160 simulated datasets, with 100 subjects and 10 visits per dataset;
- 10,000 MCMC iterations, 2,000 burn-in iterations, and 8,000 retained draws;
- 4 real-data chains per model (16 chains total), using the same schedule.

The final aggregate outputs are in `02_Outputs/LongRun_2026-08-25/`.

## Repository map

- `00_Manuscripts_and_Reports/`: manuscript sources, audited PDFs, figure
  reproduction code, and the comprehensive technical report.
- `01_Authoritative_LongRun/`: the authoritative M0--M3 analysis and all
  Hellbender/SLURM scripts.
- `02_Outputs/`: aggregate long-run and earlier recovery outputs.
- `03_Original_Recovered_Pipeline/`: the earlier recovered pipeline retained
  for provenance and comparison.
- `05_Experimental_Validation_Fork/`: a separate Stan validation experiment;
  it did not generate the reported M0--M3 results.
- `07_Provenance_and_Checksums/`: non-sensitive recovery-status documentation.

## Controlled data are not included

The Maternal Lifestyle Study participant-level CSV, derived analysis RDS,
controlled-data archives, and historical saved model objects are intentionally
excluded. They are not public data. See [DATA_ACCESS.md](DATA_ACCESS.md) for the
expected local file locations and access requirements.

The simulation workflow can be run without the controlled clinical data. The
real-data workflow requires an authorized local copy of the derived analysis
dataset.

## Running on Hellbender

Start with
`01_Authoritative_LongRun/SSM_LongRun_Hellbender/HELLBENDER_STEP_BY_STEP.md`.
Before submitting jobs, edit `hpc/hellbender/config.env` and supply your own
Slurm account, partition, R module, and optional notification address.

The long-run assembly verified all 160 simulation fits and all 16 real-data
chains. The saved convergence summaries also show that the real-data chains did
not all converge; pooled clinical posterior summaries should therefore be
interpreted together with the diagnostic tables.

## Public-archive scope

This public repository excludes controlled participant data, `.rds`/`.RData`
objects, controlled upload archives, personal RStudio state, build logs,
machine-specific compiler files, third-party article PDFs, and the large
historical abandoned-materials folder. The untouched internal archive remains
the provenance master.

