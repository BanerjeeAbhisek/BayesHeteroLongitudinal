# Numerical and reference audit of uploaded manuscript TeX

The simulation, sensitivity, real-data, runtime, MCMC-setting, and convergence values in the uploaded main and supporting-information TeX files were cross-checked against the recovered Hellbender outputs.

## Confirmed

- 160 long-run simulation fits and 16 real-data chains;
- 10,000 iterations, 2,000 burn-in, and 8,000 retained draws;
- reported M0–M3 coverage, absolute-error, coefficient, fit-metric, sensitivity, posterior-predictive, and R-hat values after stated rounding;
- all internal LaTeX labels and references in the two pasted TeX files were defined and non-duplicated.

## Corrections still required in the manuscript

1. The phrase “nearly 1,000 observed scores” at the lower boundary is not supported. The analyzed data contain 633 scores equal to 50 among 2,685 observations (23.6%).
2. The statement that the available dataset included 1,097 children is not supported by the recovered CSV or Hellbender outputs. The available extract has 577 children and 2,885 observations. Retain 1,097 only if it is explicitly attributed to a documented external cohort source.
3. The data/code availability paragraph should be reconciled with the actual submission package. The local archive contains recovered fitting programs, replicate-level outputs, and controlled individual records; the individual records must not be made public.

