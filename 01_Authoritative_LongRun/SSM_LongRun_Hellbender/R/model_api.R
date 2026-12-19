available_models <- function() c("m0", "m1", "m2", "m3")

fit_ssm_model <- function(model, data, n_iter, seed = NULL) {
  model <- tolower(model)
  if (!model %in% available_models()) {
    stop("Unknown model: ", model)
  }
  assert_model_data(data)
  n_iter <- as.integer(n_iter)
  if (!is.finite(n_iter) || n_iter < 2L) {
    stop("n_iter must be at least 2")
  }
  if (!is.null(seed)) {
    set.seed(as.integer(seed))
  }
  sampler <- get(model, mode = "function", inherits = TRUE)
  started <- proc.time()[["elapsed"]]
  fit <- sampler(data, n_iter)
  attr(fit, "model") <- model
  attr(fit, "n_iter") <- n_iter
  attr(fit, "seed") <- seed
  attr(fit, "elapsed_seconds") <- proc.time()[["elapsed"]] - started
  fit
}

fit_ssm_chains <- function(model, data, n_iter, chains = 4L, seed = 20250101L) {
  chains <- as.integer(chains)
  if (chains < 1L) {
    stop("chains must be positive")
  }
  seeds <- as.integer(seed) + seq_len(chains) - 1L
  fits <- lapply(seeds, function(chain_seed) {
    fit_ssm_model(model, data, n_iter, seed = chain_seed)
  })
  names(fits) <- paste0("chain_", seq_along(fits))
  structure(
    fits,
    class = c("ssm_chain_bundle", "list"),
    model = tolower(model),
    seeds = seeds,
    n_iter = as.integer(n_iter)
  )
}
