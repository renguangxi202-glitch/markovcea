# ============================================================================
# psa.R — probabilistic sensitivity analysis: CEAC and EVPI
# ============================================================================

# Coerce cost/effect inputs to n_sim x n_strategy matrices and validate
as_psa_matrices <- function(cost, effect, strategy) {
  if (is.vector(cost) && is.null(dim(cost))) cost <- matrix(cost, ncol = 1L)
  if (is.vector(effect) && is.null(dim(effect))) effect <- matrix(effect, ncol = 1L)
  cost <- as.matrix(cost); effect <- as.matrix(effect)
  if (!is.numeric(cost) || !is.numeric(effect)) stop("`cost` and `effect` must be numeric.", call. = FALSE)
  if (!identical(dim(cost), dim(effect)))
    stop("`cost` and `effect` must have the same dimensions (n_sim x n_strategy).", call. = FALSE)
  if (nrow(cost) < 1L || ncol(cost) < 1L) stop("`cost` and `effect` must be non-empty matrices.", call. = FALSE)
  if (anyNA(cost) || anyNA(effect)) stop("`cost` and `effect` must not contain missing values.", call. = FALSE)
  if (is.null(strategy)) {
    strategy <- colnames(cost)
    if (is.null(strategy)) strategy <- paste0("Strategy ", seq_len(ncol(cost)))
  }
  if (length(strategy) != ncol(cost)) stop("`strategy` must have one name per column.", call. = FALSE)
  list(cost = cost, effect = effect, strategy = strategy)
}

check_wtp <- function(wtp) {
  if (!is.numeric(wtp) || length(wtp) < 1L || anyNA(wtp) || any(wtp < 0))
    stop("`wtp` must be a non-negative numeric vector.", call. = FALSE)
}

#' Cost-effectiveness acceptability curve (CEAC)
#'
#' For each willingness-to-pay threshold, computes the proportion of Monte Carlo
#' draws (probabilistic sensitivity analysis) in which each strategy has the highest
#' net monetary benefit. Ties are split equally between the tied strategies.
#'
#' @param cost Matrix of simulated total costs (`n_sim` rows x `n_strategy` columns),
#'   or a vector for a single strategy.
#' @param effect Matrix of simulated total effects (QALYs/QALYs gained), same dimensions as `cost`.
#' @param wtp Numeric vector of willingness-to-pay thresholds.
#' @param strategy Optional strategy names (length = number of columns).
#' @return A data frame with columns `wtp`, `strategy` (factor, levels in strategy order)
#'   and `probability`, one row per threshold and strategy.
#' @export
#' @examples
#' cost <- matrix(c(1000, 1200, 10000, 9000), ncol = 2)
#' effect <- matrix(c(0.5, 0.6, 0.8, 0.85), ncol = 2)
#' ceac(cost, effect, wtp = seq(0, 100000, by = 25000), strategy = c("Standard", "New"))
ceac <- function(cost, effect, wtp, strategy = NULL) {
  m <- as_psa_matrices(cost, effect, strategy)
  check_wtp(wtp)
  cost <- m$cost; effect <- m$effect; nm <- m$strategy
  K <- ncol(cost)

  rows <- vector("list", length(wtp))
  for (k in seq_along(wtp)) {
    nb <- nmb(cost, effect, wtp[k])           # n_sim x K
    best <- apply(nb, 1L, max)
    winners <- nb >= best                     # logical matrix, at least one TRUE per row
    n_win <- rowSums(winners)
    prob <- colSums(winners / n_win) / nrow(cost)
    rows[[k]] <- data.frame(wtp = wtp[k], strategy = nm, probability = as.numeric(prob),
                            stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, rows)
  out$strategy <- factor(out$strategy, levels = nm)
  out
}

#' Expected value of perfect information (EVPI)
#'
#' Computes, for each willingness-to-pay threshold, the expected value of perfect
#' information from probabilistic sensitivity analysis draws: the difference between
#' the expected net monetary benefit with perfect information (the mean over draws of
#' the maximum NMB) and the expected NMB of the optimal strategy given current
#' information (the maximum over strategies of the mean NMB).
#'
#' @param cost Matrix of simulated costs (`n_sim` x `n_strategy`), or a vector.
#' @param effect Matrix of simulated effects, same dimensions as `cost`.
#' @param wtp Numeric vector of willingness-to-pay thresholds.
#' @param population Size of the population affected by the decision (default 1);
#'   multiplied by the per-person EVPI to give total EVPI.
#' @param strategy Optional strategy names.
#' @return A data frame with columns `wtp`, `expected_nmb_current`,
#'   `expected_nmb_perfect`, `evpi_per_person`, `evpi_population` and `current_best`
#'   (the strategy with the highest expected NMB at that threshold).
#' @export
#' @examples
#' cost <- matrix(c(0, 5000, 0, 15000), ncol = 2)
#' effect <- matrix(c(0.2, 0.22, 0.2, 0.45), ncol = 2)
#' evpi(cost, effect, wtp = 100000, population = 1000,
#'      strategy = c("Standard", "New"))
evpi <- function(cost, effect, wtp, population = 1, strategy = NULL) {
  m <- as_psa_matrices(cost, effect, strategy)
  check_wtp(wtp)
  if (!is.numeric(population) || length(population) != 1L || is.na(population) || population < 0)
    stop("`population` must be a single non-negative number.", call. = FALSE)
  cost <- m$cost; effect <- m$effect; nm <- m$strategy

  rows <- vector("list", length(wtp))
  for (k in seq_along(wtp)) {
    nb <- nmb(cost, effect, wtp[k])
    exp_nmb <- colMeans(nb)                       # expected NMB per strategy
    perfect <- mean(apply(nb, 1L, max))           # E[max_j NMB_j]
    current <- max(exp_nmb)                       # max_j E[NMB_j]
    rows[[k]] <- data.frame(
      wtp = wtp[k],
      expected_nmb_current = current,
      expected_nmb_perfect = perfect,
      evpi_per_person = max(0, perfect - current),
      evpi_population = max(0, perfect - current) * population,
      current_best = nm[which.max(exp_nmb)],
      stringsAsFactors = FALSE
    )
  }
  do.call(rbind, rows)
}