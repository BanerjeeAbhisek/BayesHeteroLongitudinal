# Simulation Study Recovery Status

**Project:** Heterogeneous longitudinal Bayesian modeling  
**Audit date:** 2026-08-21  
**Scope:** Original M0-M3 simulation study only  
**Status vocabulary:**

- **Recovered:** source and outputs are present, internally traceable, and rerunnable.
- **Partially recovered:** substantial material exists, but it does not uniquely reproduce the manuscript specification.
- **Not recovered/validated:** missing, ambiguous, historically corrupted, or not supported by adequate diagnostics.

**Boundary of this report:** The later `SSM_Validated_Hellbender` Gaussian/Student-t experiment is not part of the recovered M0-M3 simulation. Its pilot failure is retained as a separate methodological experiment and is not used to judge whether the original simulation files were recovered.

## 1. Executive conclusion

The simulation project was recovered **operationally but not as an exact scientific reproduction of the manuscript**.

What is available now:

- executable M0-M3 model code;
- executable D0-D3 data generators;
- all 16 model-by-scenario simulation cells;
- deterministic seeds and resumable Hellbender jobs;
- 100 completed replicates in every corrected M0-M3/D0-D3 cell;
- corrected discrepancy and interval-coverage calculations;
- a separate heterogeneity-sensitivity simulation over six values of alpha;
- complete regenerated CSV and PDF tables.

What is not established:

- that the D0-D3 generator is identical to the design described in the paper;
- that the paper's original numerical tables can be reproduced exactly;
- that the simulation chains converged;
- that M0-M3 recover all parameters reliably;
- that the manuscript's missing tables and placeholders have unique intended contents;
- that the active M3 is mathematically identical to the manuscript's M3;
- that the original prior parameterization can be reconstructed without author decisions.

The regenerated outputs are therefore best described as **corrected candidate simulation results from the recovered implementation**, not as exact recovery of the original paper's published evidence.

## 2. Simulation design described in the manuscript

Section 5 of the manuscript states that 100 datasets are generated in each setting with 100 subjects. It specifies:

- one binary predictor;
- one continuous predictor described as normal with mean 20 and variance 1;
- fixed-effect truth

\[
\beta=(20,2,1)^T;
\]

- random-effect correlation \(\rho_r=-0.25\);
- serial correlation \(\rho_e=0.25\);
- baseline random-effect variance \(\sigma_0^2=1\);
- four data-generating settings, called DI-DIV in the manuscript.

The intended four settings can be summarized as follows.

| Manuscript setting | Intended structure |
|---|---|
| DI | Homogeneous random effects and homogeneous serial covariance |
| DII | Heterogeneous random effects and homogeneous serial covariance |
| DIII | Homogeneous random effects and heterogeneous serial covariance |
| DIV | Heterogeneous random effects and heterogeneous serial covariance |

For heterogeneous settings, the manuscript describes variance mixtures involving \(\operatorname{Gamma}(\alpha,\alpha)\), a half-Cauchy component, and

\[
\alpha\in\{0.5,0.75,1,1.5,2,5\}.
\]

The manuscript says M0-M3 are compared using discrepancy measures for:

- \(\theta\): subject/visit conditional means;
- \(\nu\): unique elements of a covariance summary;
- \(\beta\): fixed-effect coefficients.

It describes squared, absolute, squared-relative, and absolute-relative discrepancies, plus 95% interval coverage.

### Manuscript ambiguities that remain

The simulation prose is not a complete executable specification:

1. The symbol \(m\) is used for both the number of subjects and the number of time points.
2. The response is described as having mean zero even though fixed effects and \(\beta\) are specified immediately before it.
3. The exact number and spacing of visits are not stated unambiguously in Section 5.
4. Some scale symbols alternate between variances and standard deviations.
5. The exact Gamma-times-half-Cauchy construction is not stated with enough detail to reconstruct every sampling step uniquely.
6. The prose refers to a missing `Table ??` and missing coverage table.
7. The mapping between the prose, Table 1, Table 2, and DI-DIV is internally incomplete.
8. Figure 8 contains the placeholder filename `comp_betas.jpeg` in the manuscript source/output.
9. Figure 9 is described but its intended numerical source is not fully documented.

## 3. What was found in the abandoned folders

### 3.1 Model/scenario driver scripts - recovered

All 16 expected driver scripts were found:

\[
4\text{ models}\times4\text{ scenarios}=16\text{ scripts}.
\]

They cover M0, M1, M2, and M3 under D0, D1, D2, and D3. The scripts generally request 500 sampler iterations and evaluate results after discarding the first 100 iterations.

### 3.2 Historical text result files - partially recovered

Two collections of `results.m*.D*.txt` files were found. They provide valuable provenance but are not a clean final dataset.

- One collection has 100 rows in 15 cells and 99 rows for M2/D0.
- A second collection contains cells with 94, 95, 99, 100, and even 200 rows.
- Some abandoned scripts appended to existing files.
- One historical D1/M0 script could write into a D0 result path.
- Seeds were absent or disabled in parts of the old workflow.

These historical text files were **not used as the authoritative regenerated results**.

### 3.3 Historical M3 simulation code - found but scientifically unusable

An older M3 simulation branch overwrote sampled quantities with known simulation truth. It replaced sampled beta, random effects, serial effects, and accepted correlations with their true values. This is a direct truth leak.

That branch is preserved only as historical evidence and is never sourced by the corrected pipeline. Historical M3 simulation tables cannot be treated as valid scientific results merely because the files exist.

## 4. Corrected recovered simulation systems

Two distinct simulation systems are present in the recovered pipeline. They must not be conflated.

## 4.1 Alpha-sensitivity simulation

This generator is the closer match to the manuscript's heterogeneity narrative. It uses:

- 100 subjects;
- 10 visits;
- a continuous predictor generated from \(N(20,1)\);
- a binary predictor generated from Bernoulli(0.5);
- \(\beta=(20,2,1)\);
- \(\rho_r=-0.25\) and \(\rho_e=0.25\);
- random intercept and random slope effects;
- subject-specific slope and serial variances generated using Gamma heterogeneity;
- alpha values 0.5, 0.75, 1, 1.5, 2, and 5.

The full recovered run used:

- 10 replicates per alpha;
- a homogeneous comparator fit;
- a heterogeneous recovered C++ fit;
- 10,000 iterations with 5,000 burn-in iterations for the heterogeneous fit.

This produced 120 estimate rows:

\[
6\text{ alpha values}\times10\text{ replicates}\times2\text{ methods}=120.
\]

All recorded numeric results are finite. These results feed the corrected versions of Figures 7 and 8.

### Qualification

This generator uses a Gamma-scaled variance construction but does not reproduce every Gamma-times-half-Cauchy statement in the paper literally. It also uses 10 rather than 100 replicates per alpha in the recovered sensitivity configuration. It is therefore a controlled sensitivity reconstruction, not an exact restoration of every manuscript simulation setting.

## 4.2 D0-D3 accuracy simulation

The second system reconstructs the 4-by-4 accuracy experiment used to make the new simulation tables. Its common settings are:

- 100 subjects;
- 10 visits;
- \(\beta=(20,2,1)\);
- a binary predictor generated from Bernoulli(0.5);
- a continuous predictor generated from \(N(10,2)\), not the \(N(20,1)\) stated in the manuscript;
- 500 iterations per fit;
- 100 burn-in iterations;
- at most 200 retained draws used for interval coverage;
- 100 replicates for every model/scenario cell.

The corrected D0-D3 generator is:

| Scenario | Random-effect SD | Serial SD | Serial correlation |
|---|---|---|---|
| D0 | 2.5 | 2.5 | 0 |
| D1 | sampled from 1, 1.5, ..., 5 | 2.5 | 0.25 |
| D2 | 2.5 | sampled from 1, 1.5, ..., 5 | sampled from 0, 0.25, 0.5, 0.75, 0.95 |
| D3 | sampled from 1, 1.5, ..., 5 | sampled from 1, 1.5, ..., 5 | sampled from 0, 0.25, 0.5, 0.75, 0.95 |

In every scenario, an additional subject-specific error SD is sampled from 0.5, 1.0, ..., 5.0.

### Qualification

This is a clear, reproducible heterogeneous simulation, but it is **not the literal DI-DIV Gamma/half-Cauchy generator described in the paper**. It is the most coherent common design recoverable from the abandoned D0-D3 utility functions.

## 5. Corrections made during recovery

The corrected pipeline made the following simulation-specific repairs:

1. Every model/scenario/replicate receives a deterministic seed.
2. Every result has a unique model/scenario/replicate output path.
3. D1/M0 can no longer overwrite D0 output.
4. The singular correlation endpoint 1.0 was replaced by 0.95.
5. Burn-in is applied consistently.
6. Relative squared discrepancy is calculated as

\[
\operatorname{mean}\left\{\left((\widehat\psi-\psi)/|\psi|\right)^2\right\},
\]

with a small stability floor near zero, rather than dividing squared error by an unsquared truth.
7. The active M3 code does not use the historical truth-leaking branch.
8. Simulation-only beta truth is no longer used as an error target in real-data analysis.
9. Interrupted Hellbender arrays can resume from cached replicate files.
10. Replicate-level output and aggregated summaries are kept separately.

## 6. What successfully ran on Hellbender

The corrected full accuracy grid completed:

| Item | Completed |
|---|---:|
| Models | 4 |
| Scenarios | 4 |
| Replicates per cell | 100 |
| Total model fits | 1,600 |
| Missing corrected cells | 0 |
| Non-finite corrected metric rows | 0 |

The final replicate file contains exactly 1,600 unique model/scenario/replicate rows, with 100 rows in every cell.

The corrected summary contains:

- 4 scenarios;
- 4 models;
- 3 targets (`theta`, `nu`, `beta`);
- 4 discrepancy metrics;
- quartile 1, mean, quartile 3, standard deviation, and coverage;
- 192 summary rows in total.

The following outputs were regenerated:

- `simulation_accuracy_replicates.csv`;
- `simulation_accuracy_summary.csv`;
- `table_accuracy_D0.csv`;
- `table_accuracy_D1.csv`;
- `table_accuracy_D2.csv`;
- `table_accuracy_D3.csv`;
- `manuscript_simulation_tables.pdf`;
- `sensitivity_estimates.csv`;
- Figures 2, 3, 4, 7, 8, and 9 as applicable to simulation/diagnostic stages.

## 7. What the corrected numerical results currently show

The pipeline is complete computationally, but the results do not demonstrate uniformly good recovery.

Across the 48 unique model/scenario/target coverage summaries:

- minimum coverage is 0.338;
- maximum coverage is approximately 0.971;
- M0 covariance-summary coverage is particularly low, ranging from about 0.338 to 0.436 across D0-D3;
- several subject-level `theta` coverage values are below 0.75;
- beta coverage is generally stronger, but it is not uniformly near the nominal 0.95 level.

Coverage ranges by fitted model are:

| Model | Minimum | Mean across scenario/target cells | Maximum |
|---|---:|---:|---:|
| M0 | 0.338 | 0.663 | 0.960 |
| M1 | 0.754 | 0.841 | 0.900 |
| M2 | 0.724 | 0.801 | 0.913 |
| M3 | 0.627 | 0.823 | 0.971 |

These are descriptive summaries of the corrected recovered run. They should not be interpreted as final proof of one model's superiority because convergence was not established for each simulation fit.

## 8. Precisely what is recovered

### Recovered with high confidence

- The existence and broad purpose of M0-M3.
- The broad four-setting homogeneous/heterogeneous comparison.
- The three principal targets: `theta`, covariance summary `nu`, and `beta`.
- The discrepancy metric family and interval-coverage objective.
- All 16 M0-M3/D0-D3 driver combinations.
- A coherent corrected D0-D3 generator.
- A coherent alpha-sensitivity generator.
- Deterministic full-scale execution on Hellbender.
- All 1,600 corrected accuracy cells.
- All required regenerated simulation CSV/PDF table files.
- The parameter truth used by the corrected generators.
- A non-truth-leaking active M3 route.

### Partially recovered

- The exact DI-DIV data-generating distributions.
- The intended relationship between the alpha-sensitivity study and the D0-D3 accuracy study.
- The exact role of the half-Cauchy component during data generation.
- The intended visit count in the paper.
- The intended continuous-covariate distribution, because the paper, sensitivity generator, and abandoned D0-D3 utilities disagree.
- The exact table numbering and scenario mapping.
- The exact original M0 truncation/concentration settings.
- The exact active M3 formulation intended by the authors.
- Historical numerical tables, because multiple versions and inconsistent row counts exist.

### Not recovered or not scientifically validated

- An author-approved executable specification that uniquely matches every equation in Section 5.
- Exact reproducibility of the manuscript's displayed numbers.
- The missing manuscript `Table ??` and missing coverage table as originally intended.
- Valid historical M3 simulation evidence from the truth-leaking branch.
- Per-replicate multi-chain convergence diagnostics for the 1,600 corrected accuracy fits.
- R-hat for the simulation fits, because each accuracy cell stored a single custom-sampler fit rather than four auditable chains.
- Reliable ESS/MCSE diagnostics for every simulation parameter.
- Saved posterior draws for every corrected cell; the cache primarily stores replicate-level metrics.
- A paired comparison in which every model is necessarily fitted to the identical simulated dataset. The corrected accuracy seed includes the model index, so cross-model comparisons are unpaired across cells.
- Evidence that 500 iterations with 100 burn-in iterations is sufficient for M0-M3.
- Evidence that the reported low-coverage cells are caused by model misspecification rather than insufficient MCMC mixing.

## 9. What may be claimed now

The following statement is supported:

> We recovered and corrected an executable M0-M3 simulation pipeline covering four homogeneous/heterogeneous data scenarios. The corrected pipeline completed 1,600 seeded model fits and regenerated all scenario tables. However, differences between the manuscript and abandoned generators, missing historical specification, limited single-chain simulation runs, and uneven interval coverage prevent treating these outputs as a definitive reproduction or validation of the original simulation study.

The following statements are **not** currently supported:

- "The original simulation study was reproduced exactly."
- "All parameters were successfully recovered."
- "M3 is validated."
- "The original manuscript table values are confirmed."
- "The model with the smallest discrepancy is necessarily scientifically best."
- "Completed Hellbender jobs prove posterior convergence."

## 10. Recommended next simulation, aligned with the original paper

The next project should retain M0-M3 rather than replace them with unrelated reference models. It should be a new isolated validation directory and should proceed in stages:

1. Freeze an author-reviewed mathematical specification for M0 and M1.
2. Resolve the continuous-predictor distribution, visit count, variance/SD notation, and Gamma/half-Cauchy generator.
3. Generate one shared dataset for every scenario/replicate and fit all candidate models to that same dataset.
4. Start with 5-10 replicates, four independent chains, and saved posterior/audit files.
5. Require acceptable R-hat, ESS, MCSE, and trace behavior before expanding to 100 replicates.
6. Evaluate parameter-specific bias and coverage, not only aggregated `theta` and covariance summaries.
7. Add M2 and M3 only after M0 and M1 pass the small recovery stage.
8. Version every scientific model change; never overwrite the completed recovered pipeline.

## 11. Bottom line

The simulation code and outputs were recovered far enough to reconstruct and execute a complete corrected experiment. The scientific simulation specification was **not** recovered far enough to claim exact reproduction, and the completed simulation fits were **not** diagnosed rigorously enough to claim full parameter recovery. The recovered results are valuable evidence and a strong starting point, but a faithful M0-M3 validation run is still required before the simulation section can be treated as publication-ready.
