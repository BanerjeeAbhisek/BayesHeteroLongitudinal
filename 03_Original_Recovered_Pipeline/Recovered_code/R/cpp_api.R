load_cpp_samplers <- function(project_root, rebuild = FALSE, verbose = FALSE) {
  cpp_file <- file.path(project_root, "src", "utilities.cpp")
  if (!file.exists(cpp_file)) {
    stop("C++ sampler source is missing: ", cpp_file)
  }
  required <- c("Rcpp", "RcppArmadillo", "BH", "RcppProgress")
  missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) {
    stop("Missing C++ dependencies: ", paste(missing, collapse = ", "))
  }
  Rcpp::sourceCpp(cpp_file, rebuild = rebuild, verbose = verbose)
  invisible(TRUE)
}
