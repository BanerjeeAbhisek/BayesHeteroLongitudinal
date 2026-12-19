# SSM validated Hellbender fork

This is a **separate validation project**. It never reads from or writes to the
old `Recovered_code/results` directory. Its SLURM jobs use the `ssmv2_` prefix,
and all outputs are written below `results/validation_v2`.

The original M0--M3 runs are historical evidence, not inputs to this project.
This fork starts with two estimable models:

1. `gaussian_ar1`: Gaussian random intercept plus common AR(1) within-subject
   covariance.
2. `robust_ar1`: an M1-style robust/heterogeneous random-intercept distribution
   (Student-t scale mixture) plus the same common AR(1) covariance.

The robust model is deliberately introduced one component at a time. More
heterogeneous residual/correlation models must not be added until this pair
passes recovery and simulation-based calibration.

## Enforced workflow

```text
setup -> smoke -> prior predictive -> pilot recovery -> pilot gate -> SBC -> validation gate
                                                        |
                                                        v
                                                real-data fits -> final report
```

The real-data submission script fits both primary and weak-prior profiles and
refuses to run unless
`results/validation_v2/gates/VALIDATION_PASS` exists.

## Hellbender quick start

From the extracted project root:

```bash
sed -i 's|^HB_R_MODULE=.*|HB_R_MODULE="r/4.4.0"|' hpc/hellbender/config.env
bash hpc/hellbender/submit_setup.sh
```

After setup completes successfully:

```bash
bash hpc/hellbender/submit_smoke.sh
```

Inspect the smoke log. If it succeeds, set
`HB_ALLOW_VALIDATION="YES"` in `hpc/hellbender/config.env` and run:

```bash
bash hpc/hellbender/submit_validation.sh
```

Only if the validation gate passes, set `HB_ALLOW_REAL="YES"` and run:

```bash
bash hpc/hellbender/submit_real.sh
```

At any time:

```bash
bash hpc/hellbender/status.sh
```

See [docs/WORKFLOW.md](docs/WORKFLOW.md) for interpretation and stopping rules,
and [docs/MODELS.md](docs/MODELS.md) for the mathematical specification.

## Controlled data

`data/derived/analysis_data.rds` contains controlled real analysis data. The
upload package therefore separates code and data into different archives.
Do not publish or email the controlled-data archive.
