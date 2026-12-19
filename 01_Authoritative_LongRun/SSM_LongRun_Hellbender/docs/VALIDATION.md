# Validation record

Validation date: 2026-08-18

## Environment used

- R 4.6.0
- MASS 7.3.65
- GIGrvg 0.8
- invgamma 1.2
- mvtnorm 1.4.1
- Rcpp 1.1.1.1.1
- RcppArmadillo 15.2.7.1
- BH 1.90.0.1
- RcppProgress 0.4.2
- gridExtra 2.3

## Checks completed

1. All 22 R files parsed successfully at the time of validation.
2. Reflected correlation proposals stayed strictly inside their support and
   reached both negative and positive values.
3. AR covariance matrices were positive definite at correlations from -0.95 to
   0.95.
4. D0-D3 simulations produced finite response and design matrices with the
   expected dimensions.
5. The raw-data pipeline reproduced 537 subjects, 5 visits, 3 fixed-effect
   columns, and visit ages 5, 7, 9, 11, and 13.
6. Active M3 source passed a static check for the four historical truth leaks.
7. M0-M3 each completed short simulated-data chains with finite beta draws and
   finite standardized metrics.
8. The unified simulation runner completed all 16 model/scenario cells and the
   table generator produced CSV and PDF output.
9. The real-data workflow completed M0-M3 on the full 537-subject input with
   short validation chains, writing every documented output type.
10. The standalone real-data summarizer successfully reloaded and regenerated
    outputs for all four model bundles.
11. `src/utilities.cpp` compiled successfully, and `homogeneous_sampler1` plus
    `m3_trend_gl_ar_sampler_I` passed representative smoke tests.

These checks establish executable integration, not posterior convergence or
scientific validity. Long seeded multi-chain runs are still required.
