# Validation and real-data workflow

## 1. Setup and smoke

The setup job installs `posterior`, `loo`, `cmdstanr`, CmdStan, and compiles both
models. The smoke job executes two deliberately short fits. Smoke output proves
that software and file paths work; it is never a scientific result.

## 2. Prior-predictive checks

Before recovery fitting, 1,000 draws from each model/prior combination are
projected through the real design matrix. The resulting tables compare observed
longitudinal statistics with their prior-predictive 95% ranges. These tables
require human review; a broad range alone is not evidence of a good prior.

## 3. Pilot parameter recovery

For each model, 20 datasets are generated under each of three conditions:

- easy interior parameters;
- high AR(1) correlation (`rho = 0.85`);
- weak random-intercept variation.

Every fit uses four chains, 1,000 warm-up and 1,000 retained iterations. The
pipeline saves bias, interval coverage, interval width, modern parameter
diagnostics and HMC diagnostics.

The pilot gate requires:

- at least 95% of fits to pass diagnostics in each model/scenario;
- at least 80% empirical 95% coverage for every reported parameter during this
  small pilot.

Failure stops the dependency chain before SBC starts.

## 4. Simulation-based calibration (SBC)

One hundred prior draws per model are used. For each draw the pipeline simulates
data, refits the same model and records posterior ranks. SBC does not apply
empirical standardization because the generating and fitted priors must be
exactly identical.

The validation gate requires:

- at least 95% diagnostic pass rate for each model;
- at least 88% empirical 95% coverage for every global parameter;
- no strong rank-uniformity rejection (`p < 0.01`) in the automated screen.

The automated rank test is a screen, not a substitute for inspecting rank
histograms. If the gate fails, diagnose and create a new version; do not weaken a
threshold merely to obtain a pass.

## 5. Fit-level diagnostic gate

Scientific fits require all monitored global and subject random-intercept
parameters to satisfy:

- rank-normalized split R-hat no greater than 1.01;
- bulk and tail ESS at least 400;
- MCSE no greater than 5% of posterior SD;
- zero divergent transitions;
- zero maximum-treedepth hits;
- E-BFMI at least 0.30 in every chain.

## 6. Real-data analysis

`submit_real.sh` checks for the physical `VALIDATION_PASS` marker before it calls
SLURM. Both models are fitted under primary and weak prior profiles, using four
chains, 2,000 warm-up and 4,000 retained iterations.
The output contains:

- raw-scale posterior summaries;
- complete parameter and sampler diagnostic tables;
- subject-level PSIS-LOO summaries;
- posterior-predictive checks for marginal distribution, between-subject
  variation, within-subject variation and lag-one correlation;
- original CmdStan CSV files for auditing.

Model preference must combine diagnostics, prior sensitivity, posterior
predictive checks, subject-level predictive performance and scientific
interpretability. LOO alone does not determine the paper's model.

## 7. What happens after a failure?

Do not resubmit all tasks blindly. Inspect failed task directories and their
CmdStan audit CSVs. Typical responses are:

- divergences: inspect posterior geometry; consider stronger priors or a better
  parameterization before increasing `adapt_delta`;
- low ESS/high R-hat: inspect rank and trace plots and determine which component
  is weakly identified;
- poor recovery with good MCMC diagnostics: the statistical model, prior or
  design is not identifying the parameter;
- SBC rank failure: suspect implementation or inference bias.

Any model change requires a new versioned project and a fresh validation run.

## Recovering from failed array cells

Create a missing-task report:

```bash
bash hpc/hellbender/submit_missing_report.sh
```

After it completes, inspect `results/validation_v2/missing_*_task_ids.txt`. Retry
only the listed IDs, for example:

```bash
bash hpc/hellbender/resubmit_stage.sh pilot '3,8,41-44'
bash hpc/hellbender/submit_report.sh pilot
```

The same commands accept `sbc` or `real`. A report/gate must be regenerated
after retries.
