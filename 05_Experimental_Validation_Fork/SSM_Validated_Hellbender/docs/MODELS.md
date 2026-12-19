# Canonical validation models

Let subject (i=1,\ldots,N) have (T) repeated outcomes collected in the vector
\(y_i\), and let (x_i\) contain an intercept and subject-level predictors. Both
initial models use

\[
y_i \mid b_i,\beta,\sigma,\rho
\sim N_T\{\mathbf 1_T(x_i^T\beta+b_i),\;\sigma^2 H_T(\rho)\},
\qquad H_{jk}(\rho)=\rho^{|j-k|}.
\]

The implementation samples `rho_raw` on the real line and defines
\(\rho=0.98\tanh(\rho_{raw})\). This guarantees (-0.98<\rho<0.98\) without
rejection and avoids numerical singularity at the boundary. The AR(1) matrix
uses its analytic Cholesky factor rather than a generic matrix decomposition.

## Gaussian reference (`gaussian_ar1`)

\[
b_i=\tau_b z_i,\qquad z_i\sim N(0,1).
\]

This is the required homogeneous reference. If it cannot recover known truth,
no heterogeneous extension is acceptable.

## Robust M1-style model (`robust_ar1`)

\[
b_i=\tau_b z_i,\qquad z_i\sim t_\nu(0,1),\qquad \nu=2+\nu_{+}.
\]

The Student-t distribution is a continuous scale mixture of Gaussians. It lets
the random-intercept population contain heavier tails/heterogeneous effective
scales without estimating an essentially free variance for every subject.

## Priors on the standardized scale

The outcome and non-intercept predictors are centred and scaled before the real
fit. Reported coefficients and scales are transformed back to their original
units.

\[
\beta_j\sim N(0,1^2),\quad
\tau_b\sim N^+(0,1),\quad
\sigma\sim N^+(0,1),\quad
\rho_{raw}\sim N(0,0.8^2).
\]

For the robust model,

\[
\nu_{+}\sim \operatorname{Exponential}(0.1).
\]

These priors are explicit and regularizing. They must be assessed with prior
predictive simulations and sensitivity analyses before publication.

The weak-prior sensitivity profile uses standard deviations 2.5 for regression
coefficients and scale parameters and 1.5 for `rho_raw`; it is not the primary
analysis prior.

## Deliberate exclusions

This first validation fork does not fit subject-specific AR(1) correlations or
both a serial process and an additional independent residual nugget. Five visits
per subject provide limited information for those simultaneous components.
They can be introduced later, one component at a time, only after the current
models pass the validation gates.
