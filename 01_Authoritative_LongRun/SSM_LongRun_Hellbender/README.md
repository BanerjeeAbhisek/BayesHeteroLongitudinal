# SSM long-chain Hellbender validation fork

This is a separate, resumable Hellbender project derived from the corrected
SSM recovery. It does not read from or write to the earlier
`ssm_recovery/Recovered_code` results directory.

## Locked scientific design

### Simulation accuracy study

- models: M0, M1, M2, M3;
- generating scenarios: D0, D1, D2, D3;
- 10 independently generated data sets in every model/scenario cell;
- 160 fitted simulated data sets in total;
- 100 subjects and 10 visits per data set;
- 10,000 MCMC iterations per fit;
- 2,000 burn-in iterations;
- 8,000 post-burn-in draws used by the recovery/coverage calculations.

Each simulated data set receives one MCMC chain, matching the original
model-by-scenario accuracy workflow. The ten replicates are independent data
sets, not MCMC chains. Consequently, R-hat is not available for individual
simulation fits. This reduced run is a long-chain diagnostic study; ten
replicates per cell are not enough for highly precise coverage probabilities.

### Controlled real-data study

- 537 subjects and 5 visits;
- models M0, M1, M2, and M3;
- four independent chains per model (16 Slurm tasks);
- 10,000 iterations per chain;
- 2,000 burn-in iterations;
- 8,000 retained draws per chain.

The assembler combines the four chains for each model and writes posterior
summaries, fitted means, classical recovered R-hat values, and diagnostic PDFs.
Iteration count alone is not convergence evidence; inspect all diagnostics.

## Separation from the recovered run

Upload and extract this project under a new directory such as:

```text
~/data/ssm_longrun_10000_2000/SSM_LongRun_Hellbender
```

Do not extract it inside the old `ssm_recovery/Recovered_code` directory.

## Hellbender workflow

Follow `HELLBENDER_STEP_BY_STEP.md`. The safe order is:

1. verify archives and extract;
2. submit package setup;
3. submit smoke test;
4. submit benchmark;
5. unlock the long run;
6. submit `submit_longrun.sh` once;
7. monitor or reconnect safely;
8. inspect the automatically assembled results.

The long-run submitter launches one 160-cell simulation array, one 16-cell
real-data array, and an assembly job that starts only after both arrays finish
successfully. Existing completed cells are skipped, making targeted recovery
safe.

## Principal final outputs

```text
results/manuscript/full/
  LONGRUN_COMPLETE.txt
  LONGRUN_RUN_METADATA.txt
  LONGRUN_OUTPUT_MANIFEST.csv
  tables/
    longrun_accuracy_replicates.csv
    longrun_accuracy_summary.csv
    longrun_accuracy_cell_counts.csv
    longrun_real_convergence_summary.csv
  real_data/m0/ ... real_data/m3/
```

The real-data model directories also contain `chains.rds`; these files contain
controlled-data-derived posterior output and must be handled according to the
project's data-governance rules.

