# Recovery corrections

This log distinguishes corrected active code from quarantined historical code.

## Active model selection

- M0, M1, and M2 are based on the latest `Abhisek_Real_Data_Analysis_UPDATED`
  copies.
- Active M3 is based on `m3_new_abhisek.R`, the latest direct
  residual-covariance formulation used for the saved April 2025 real-data fit.
- The older M3 is retained only as `legacy/m3_truth_leak_reference.R` and is
  never sourced.

## Corrections applied

1. M0 now computes the AR inverse covariance separately for every subject's
   current mixture class. The abandoned code computed it once using a stale
   loop index.
2. M0 class probabilities use log-sum-exp-style stabilization.
3. M0 joint scale/correlation proposals are accepted or rejected jointly.
4. Correlation random walks use symmetric reflection on `[-0.995, 0.995]`.
   This supports negative correlation without invalid `runif()` bounds and
   avoids asymmetric truncated proposals at the boundary.
5. M1 no longer restricts correlation to `[0,1]`.
6. M2 is loaded with its undeclared `mvtnorm` dependency.
7. M2 and M3 receive safe finite initial correlation estimates for constant or
   nearly constant profiles.
8. M2 and M3 correlation updates now include their normal prior contribution;
   the active abandoned likelihood-only updates ignored `mu.rho`/`sigma.rho`.
9. M3 diagnostics were rewritten around the fields M3 actually returns:
   `lambda.e`, `alpha.e`, `gamma.e`, and `tau.e`. The copied diagnostic that
   referenced nonexistent `w`, `lambda.s`, `tau.s`, and `sigma` was removed.
10. The historical M3 simulation sampler is not active because it overwrote
   sampled beta, random effects, serial effects, and accepted correlations with
   known simulation truth. This was a direct truth leak.
11. Simulation D1/M0 can no longer write into D0. Every model/scenario/replicate
    has a deterministic output path.
12. Simulations no longer contain trailing real-data experiments.
13. The serial-correlation simulation grid uses 0.95 instead of the singular
    endpoint 1.0.
14. Relative squared deviation is computed as the square of relative error,
    not squared error divided by the unsquared truth.
15. Burn-in is applied consistently to all posterior summaries.
16. Real-data analysis no longer reports error against the simulation-only beta
    vector `c(20,2,1)`.
17. New real-data runs support independent chains, deterministic seeds, R-hat,
    standardized summaries, and model-independent diagnostic PDFs.

## Historical outputs

The old result tables and posterior objects are valuable provenance but are not
copied into this clean code directory. They remain in the abandoned source
folder. In particular, historical M3 simulation comparisons should not be used
as scientific evidence because of the truth leak described above.
