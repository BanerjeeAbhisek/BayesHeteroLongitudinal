# Model and interpretation notes

## Canonical model map

- M0: homogeneous random intercept plus finite approximation to the
  Quintana-style mixture over serial covariance parameters.
- M1: global-local subject-specific random-intercept scales plus homogeneous
  AR serial covariance.
- M2: homogeneous random intercept plus subject-specific global-local serial
  scale and correlation.
- M3: global-local subject-specific random-intercept scales plus direct
  subject-specific residual scale and correlation.

M3 is the later direct residual-covariance implementation. It intentionally does
not return a latent serial effect `w`; fitted conditional means therefore use
`X beta + b`, while serial behavior is represented in the residual covariance.

## Time scale

The samplers use visit indices `1, ..., ni` in the AR kernel. The real visits are
ages 5, 7, 9, 11, and 13, so this represents correlation per two-year visit
interval. Using raw ages would square the per-visit correlation and is not
equivalent.

## Diagnostics

`outcome_msd` and the covariance discrepancies are descriptive in-sample fit
checks. They are not out-of-sample prediction errors. For models with latent
`w`, fitted values condition on posterior latent effects estimated from the same
outcomes.

The supplied samplers store one chain internally. The recovered chain API runs
the sampler independently for each requested seed and combines diagnostics.
R-hat near 1 is necessary but not sufficient; trace behavior and effective
sample size should also be examined before inference.

## Outstanding scientific decisions

The manuscript and implementation still require author-level decisions about:

- the exact global-local prior parameterization;
- whether M3 should use a latent serial process or direct residual covariance;
- whether correlations are scientifically allowed to be negative;
- the intended M0 truncation level and concentration prior;
- prior sensitivity and numerical bounds;
- an external predictive-validation design;
- covariate definitions and the rationale for the 577-to-537 subject reduction.

The recovered code makes these ambiguities explicit; it does not claim that a
single inferred choice is the final scientific specification.
