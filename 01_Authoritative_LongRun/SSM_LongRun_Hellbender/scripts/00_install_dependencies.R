required <- c("MASS", "GIGrvg", "invgamma", "mvtnorm", "nlme")
optional <- c("Rcpp", "RcppArmadillo", "BH", "RcppProgress", "gridExtra")
requested <- unique(c(required, optional))
missing <- requested[!vapply(requested, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
  install.packages(missing, repos = "https://cloud.r-project.org")
} else {
  message("All required and optional packages are already installed.")
}
