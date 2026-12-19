functions {
  matrix ar1_cholesky(int T, real rho) {
    matrix[T, T] L = rep_matrix(0, T, T);
    real innovation_scale = sqrt(1 - square(rho));
    L[1, 1] = 1;
    if (T > 1) {
      for (i in 2:T) {
        L[i, 1] = pow(rho, i - 1);
        for (j in 2:i) L[i, j] = pow(rho, i - j) * innovation_scale;
      }
    }
    return L;
  }
}
data {
  int<lower=3> N;
  int<lower=2> T;
  int<lower=1> P;
  matrix[N, P] X;
  array[N] vector[T] y;
  real<lower=0> prior_beta_sd;
  real<lower=0> prior_scale_sd;
  real<lower=0> prior_rho_raw_sd;
  real<lower=0> prior_nu_rate;
}
parameters {
  vector[P] beta;
  real<lower=0> tau_b;
  vector[N] z_b;
  real<lower=0> sigma_ar;
  real rho_raw;
  real<lower=0> nu_minus_two;
}
transformed parameters {
  real<lower=-0.98, upper=0.98> rho = 0.98 * tanh(rho_raw);
  real<lower=2> nu = 2 + nu_minus_two;
  vector[N] b = tau_b * z_b;
}
model {
  matrix[T, T] L_R = ar1_cholesky(T, rho);

  beta ~ normal(0, prior_beta_sd);
  tau_b ~ normal(0, prior_scale_sd);
  z_b ~ student_t(nu, 0, 1);
  sigma_ar ~ normal(0, prior_scale_sd);
  rho_raw ~ normal(0, prior_rho_raw_sd);
  nu_minus_two ~ exponential(prior_nu_rate);

  for (i in 1:N) {
    real mu_i = X[i] * beta + b[i];
    y[i] ~ multi_normal_cholesky(rep_vector(mu_i, T), sigma_ar * L_R);
  }
}
generated quantities {
  vector[N] log_lik;
  matrix[T, T] L_R = ar1_cholesky(T, rho);
  for (i in 1:N) {
    real mu_i = X[i] * beta + b[i];
    log_lik[i] = multi_normal_cholesky_lpdf(
      y[i] | rep_vector(mu_i, T), sigma_ar * L_R
    );
  }
}
