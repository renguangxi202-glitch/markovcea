# ============================================================================
# cea.R — rates to probabilities, net monetary benefit, incremental analysis
# and the efficiency frontier
# ============================================================================

#' Convert rates to cycle probabilities
#'
#' Converts a constant hazard (rate per unit time) into the probability of the
#' event occurring within one cycle under the exponential survival assumption.
#'
#' @param rate Non-negative rate(s) per unit time (e.g. per year).
#' @param cycle_length Length of the model cycle in the same time units (default 1).
#' @return `1 - exp(-rate * cycle_length)`, vectorised over `rate`.
#' @export
#' @examples
#' rate_to_prob(0.1, cycle_length = 1)   # ~0.0952
#' rate_to_prob(c(0.05, 0.2), cycle_length = 0.5)
rate_to_prob <- function(rate, cycle_length = 1) {
  if (!is.numeric(rate)) stop("`rate` must be numeric.", call. = FALSE)
  if (anyNA(rate) || any(rate < 0)) stop("`rate` must be non-negative and non-missing.", call. = FALSE)
  if (length(cycle_length) != 1L || is.na(cycle_length) || cycle_length <= 0)
    stop("`cycle_length` must be a single positive number.", call. = FALSE)
  1 - exp(-rate * cycle_length)
}

#' Net monetary benefit
#'
#' @param cost Cost(s).
#' @param effect Health effect(s) (e.g. QALYs).
#' @param wtp Willingness to pay per unit of effect.
#' @return `effect * wtp - cost`, recycled in the usual R way.
#' @export
#' @examples
#' nmb(cost = 10000, effect = 0.5, wtp = 50000)
nmb <- function(cost, effect, wtp) {
  if (!is.numeric(cost) || !is.numeric(effect) || !is.numeric(wtp))
    stop("`cost`, `effect` and `wtp` must be numeric.", call. = FALSE)
  effect * wtp - cost
}

#' Incremental cost-effectiveness table
#'
#' Compares each strategy with a chosen comparator: incremental cost,
#' incremental effect, ICER and net monetary benefit at a given willingness to pay.
#'
#' @param cost Numeric vector of total costs, one per strategy.
#' @param effect Numeric vector of total effects (QALYs), one per strategy.
#' @param strategy Optional character vector of strategy names.
#' @param comparator Index (or name) of the comparator strategy.
#' @param wtp Willingness to pay per QALY (used for `nmb` and `favorable`).
#' @return A data frame with columns `strategy`, `cost`, `effect`, `inc_cost`,
#'   `inc_effect`, `icer`, `interpretation`, `nmb` and `favorable`.
#'   `icer` is `NA` for the comparator and when `inc_effect` is 0.
#'   `interpretation` is one of "reference", "dominant" (less costly, more effective),
#'   "dominated" (more costly, less effective) or "trade-off".
#'   `favorable` is `TRUE` when the strategy's NMB exceeds the comparator's.
#' @export
#' @examples
#' cea_table(cost = c(1000, 5000, 3000), effect = c(1, 1.5, 0.9),
#'           strategy = c("Standard", "New", "Cheap"), comparator = 1, wtp = 50000)
cea_table <- function(cost, effect, strategy = NULL, comparator = 1L, wtp = 50000) {
  cost <- as.numeric(cost); effect <- as.numeric(effect)
  if (length(cost) != length(effect)) stop("`cost` and `effect` must have the same length.", call. = FALSE)
  if (length(cost) < 1L) stop("At least one strategy is required.", call. = FALSE)
  if (anyNA(cost) || anyNA(effect)) stop("`cost` and `effect` must not contain missing values.", call. = FALSE)
  if (is.null(strategy)) strategy <- paste0("Strategy ", seq_along(cost))
  if (length(strategy) != length(cost)) stop("`strategy` must have the same length as `cost`.", call. = FALSE)
  if (is.character(comparator)) {
    comparator <- match(comparator, strategy)
    if (is.na(comparator)) stop("`comparator` not found in `strategy`.", call. = FALSE)
  }
  if (length(comparator) != 1L || is.na(comparator) || comparator < 1L || comparator > length(cost))
    stop("`comparator` must be a single valid strategy index or name.", call. = FALSE)

  inc_cost <- cost - cost[comparator]
  inc_effect <- effect - effect[comparator]
  icer <- ifelse(inc_effect == 0, NA_real_, inc_cost / inc_effect)
  interpretation <- ifelse(seq_along(cost) == comparator, "reference",
                           ifelse(inc_cost < 0 & inc_effect > 0, "dominant",
                                  ifelse(inc_cost > 0 & inc_effect <= 0, "dominated", "trade-off")))
  # zero incremental effect with zero incremental cost is not a meaningful trade-off
  interpretation[seq_along(cost) != comparator & inc_effect == 0 & inc_cost == 0] <- "equal"
  nmb_val <- nmb(cost, effect, wtp)
  favorable <- nmb_val > nmb_val[comparator]
  favorable[comparator] <- FALSE

  data.frame(strategy = strategy, cost = cost, effect = effect,
             inc_cost = inc_cost, inc_effect = inc_effect, icer = icer,
             interpretation = interpretation, nmb = nmb_val, favorable = favorable,
             stringsAsFactors = FALSE)
}

#' Efficiency frontier (cost-effectiveness acceptability frontier)
#'
#' Identifies the non-dominated strategies on the cost-effectiveness plane after
#' removing strictly dominated strategies and strategies subject to extended
#' dominance, and computes the ICER between consecutive frontier points.
#'
#' @param cost Numeric vector of total costs, one per strategy.
#' @param effect Numeric vector of total effects (QALYs), one per strategy.
#' @param strategy Optional character vector of strategy names.
#' @return A data frame with one row per strategy (in the input order) and columns
#'   `strategy`, `cost`, `effect`, `on_frontier` (logical), `icer_vs_prev`
#'   (incremental cost-effectiveness ratio relative to the previous strategy on the
#'   frontier; `NA` for the first frontier point and for strategies not on the frontier).
#'
#' @details
#' A strategy is strictly dominated if another strategy is at least as effective at
#' no greater cost (and better on at least one dimension); it is subject to extended
#' dominance if a linear combination of two other strategies achieves the same effect
#' at lower cost, which shows up as a non-increasing sequence of ICERs along the frontier.
#'
#' @export
#' @examples
#' # B is extended-dominated by a mix of A and C
#' efficiency_frontier(cost = c(0, 3000, 5000), effect = c(0, 0.1, 0.4),
#'                     strategy = c("A", "B", "C"))
efficiency_frontier <- function(cost, effect, strategy = NULL) {
  cost <- as.numeric(cost); effect <- as.numeric(effect)
  n <- length(cost)
  if (length(effect) != n) stop("`cost` and `effect` must have the same length.", call. = FALSE)
  if (n < 1L) stop("At least one strategy is required.", call. = FALSE)
  if (anyNA(cost) || anyNA(effect)) stop("`cost` and `effect` must not contain missing values.", call. = FALSE)
  if (is.null(strategy)) strategy <- paste0("Strategy ", seq_len(n))
  if (length(strategy) != n) stop("`strategy` must have the same length as `cost`.", call. = FALSE)

  tol <- 1e-12
  ord <- order(effect, cost)
  c_s <- cost[ord]; e_s <- effect[ord]

  # 1. collapse ties in effect: keep only the cheapest strategy at each effect level
  keep_dup <- !duplicated(e_s)               # first occurrence = lowest cost (sorted by cost)
  # 2. strict dominance: walk from highest effect down, keep if cost strictly below all higher-effect points
  on <- rep(FALSE, n)
  best_cost <- Inf
  for (i in rev(seq_len(n))) {
    if (!keep_dup[i]) next
    if (c_s[i] < best_cost - tol) { on[i] <- TRUE; best_cost <- c_s[i] }
  }
  front <- which(on)                          # ascending effect and strictly increasing cost

  # 3. extended dominance: ICERs along the frontier must be strictly increasing
  stack <- integer(0)
  for (i in front) {
    while (length(stack) >= 2L) {
      prev <- stack[length(stack) - 1L]; last <- stack[length(stack)]
      icer_last <- (c_s[last] - c_s[prev]) / (e_s[last] - e_s[prev])
      icer_new  <- (c_s[i] - c_s[last]) / (e_s[i] - e_s[last])
      if (icer_new <= icer_last + tol) stack <- stack[-length(stack)] else break
    }
    stack <- c(stack, i)
  }

  on_front <- rep(FALSE, n)
  on_front[ord[stack]] <- TRUE

  icer_prev <- rep(NA_real_, n)
  if (length(stack) >= 2L) {
    for (j in 2:length(stack)) {
      a <- stack[j - 1L]; b <- stack[j]
      icer_prev[ord[b]] <- (c_s[b] - c_s[a]) / (e_s[b] - e_s[a])
    }
  }

  data.frame(strategy = strategy, cost = cost, effect = effect,
             on_frontier = on_front, icer_vs_prev = icer_prev,
             stringsAsFactors = FALSE)
}