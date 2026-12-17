# ============================================================================
# run_markov.R — Markov cohort simulation with half-cycle correction and
# discounting
# ============================================================================

#' Discount factors for a sequence of cycles
#'
#' @param discount_rate Annual discount rate (e.g. 0.03); 0 for no discounting.
#' @param cycle_length Length of one model cycle in years (default 1).
#' @param n_cycles Number of cycles.
#' @return Numeric vector of length `n_cycles` with `(1 + discount_rate)^(-(t - 1) * cycle_length)`.
#'   The first cycle is not discounted.
#' @export
#' @examples
#' discount_factor(0.03, 1, 3)
discount_factor <- function(discount_rate, cycle_length = 1, n_cycles) {
  if (!is.numeric(discount_rate) || length(discount_rate) != 1L || is.na(discount_rate) || discount_rate < 0)
    stop("`discount_rate` must be a single non-negative number.", call. = FALSE)
  if (!is.numeric(cycle_length) || length(cycle_length) != 1L || is.na(cycle_length) || cycle_length <= 0)
    stop("`cycle_length` must be a single positive number.", call. = FALSE)
  (1 + discount_rate)^(-(seq_len(n_cycles) - 1L) * cycle_length)
}

# Validate and expand transition input to a list of n_cycles row-stochastic matrices
as_transition_list <- function(P, n_cycles, K) {
  check_matrix <- function(m, label) {
    if (!is.matrix(m) || !is.numeric(m)) stop(label, " must be a numeric matrix.", call. = FALSE)
    if (nrow(m) != K || ncol(m) != K)
      stop(label, " must be ", K, " x ", K, " (one row and column per state).", call. = FALSE)
    if (anyNA(m) || any(!is.finite(m))) stop(label, " contains missing or non-finite values.", call. = FALSE)
    if (any(m < 0)) stop(label, " contains negative transition probabilities.", call. = FALSE)
    rs <- rowSums(m)
    if (any(abs(rs - 1) > 1e-6))
      stop(label, ": every row must sum to 1 (found row sums ",
           paste(signif(rs, 6), collapse = ", "), ").", call. = FALSE)
    m / rs  # re-normalise tiny floating-point drift
  }

  if (is.matrix(P)) {
    m <- check_matrix(P, "`P`")
    return(rep(list(m), n_cycles))
  }
  if (is.array(P) && length(dim(P)) == 3L) {
    if (dim(P)[3] != n_cycles)
      stop("`P` array has ", dim(P)[3], " slices but `n_cycles` is ", n_cycles, ".", call. = FALSE)
    return(lapply(seq_len(n_cycles), function(t) {
      check_matrix(P[, , t], paste0("`P`[, , ", t, "]"))
    }))
  }
  if (is.list(P)) {
    if (length(P) != n_cycles)
      stop("`P` is a list of ", length(P), " matrices but `n_cycles` is ", n_cycles, ".", call. = FALSE)
    return(lapply(seq_along(P), function(t) check_matrix(P[[t]], paste0("`P[[", t, "]]`"))))
  }
  stop("`P` must be a matrix, a list of matrices, or a 3-dimensional array.", call. = FALSE)
}

#' Run a Markov cohort model
#'
#' Simulates a cohort through a discrete-time Markov model for `n_cycles` cycles
#' and returns state occupancy together with discounted costs, QALYs and life-years.
#'
#' @param P Transition matrix (K x K, row-stochastic: `P[i, j]` is the probability
#'   of moving from state `i` to state `j`), or a list of `n_cycles` matrices, or a
#'   K x K x `n_cycles` array for a time-varying (cycle-dependent) Markov model.
#' @param init Numeric vector of length K: the initial state distribution (sums to 1).
#' @param costs Numeric vector of length K: cost accrued per cycle spent in each state.
#' @param utilities Numeric vector of length K: health utility per cycle spent in each state
#'   (1 = full health, 0 = death).
#' @param n_cycles Number of cycles to run (positive integer).
#' @param discount_rate Annual discount rate applied to costs and QALYs (default 0.03).
#' @param cycle_length Length of one cycle in years (default 1).
#' @param half_cycle_correction Logical; if `TRUE` (default), each cycle's rewards are
#'   accrued on the average of start-of-cycle and end-of-cycle occupancy,
#'   `0.5 * (s_t + s_{t+1})`. If `FALSE`, the start-of-cycle occupancy `s_t` is used.
#' @param state_names Optional character vector of length K used to label states.
#' @param dead_state Optional index (or name) of the absorbing dead state. Occupancy in
#'   this state is excluded from life-years. If `NULL` (default), every state counts
#'   towards life-years (so a closed cohort accumulates `n_cycles * cycle_length`
#'   life-years). Ignored when `include_ly = FALSE`.
#' @param include_ly Logical; if `TRUE` (default), life-years (undiscounted total
#'   occupancy times cycle length) are also returned.
#'
#' @return An object of class `"markov_cea"`, a list with elements
#'   `trace` (data frame of state occupancy at cycles 0..`n_cycles`),
#'   `rewards` (data frame with per-cycle cost, QALY, life-years and discount factors),
#'   `total_cost`, `total_qaly`, `total_ly`, `total_ly_discounted`,
#'   and the inputs used.
#'
#' @details
#' Discounting follows the convention that the first cycle is undiscounted:
#' cycle `t` (1-based) is multiplied by `(1 + discount_rate)^(-(t - 1) * cycle_length)`.
#'
#' @export
#' @examples
#' # Two-state alive/dead model, 10% annual mortality
#' P <- matrix(c(0.9, 0.1,
#'               0,   1), nrow = 2, byrow = TRUE)
#' res <- run_markov(P, init = c(1, 0), costs = c(1000, 0),
#'                   utilities = c(0.8, 0), n_cycles = 30,
#'                   state_names = c("Alive", "Dead"))
#' res
run_markov <- function(P, init, costs, utilities, n_cycles = 30L, discount_rate = 0.03,
                       cycle_length = 1, half_cycle_correction = TRUE,
                       state_names = NULL, dead_state = NULL, include_ly = TRUE) {
  if (length(n_cycles) != 1L || is.na(n_cycles) || n_cycles < 1 || n_cycles != as.integer(n_cycles))
    stop("`n_cycles` must be a positive integer.", call. = FALSE)
  n_cycles <- as.integer(n_cycles)
  if (!is.logical(half_cycle_correction) || length(half_cycle_correction) != 1L || is.na(half_cycle_correction))
    stop("`half_cycle_correction` must be TRUE or FALSE.", call. = FALSE)
  if (!is.logical(include_ly) || length(include_ly) != 1L || is.na(include_ly))
    stop("`include_ly` must be TRUE or FALSE.", call. = FALSE)
  # validate discount_rate / cycle_length through discount_factor()
  disc <- discount_factor(discount_rate, cycle_length, n_cycles)

  init <- as.numeric(init)
  K <- length(init)
  if (K < 1L) stop("`init` must have at least one state.", call. = FALSE)
  if (anyNA(init) || any(init < 0)) stop("`init` must contain non-negative probabilities.", call. = FALSE)
  if (abs(sum(init) - 1) > 1e-6) stop("`init` must sum to 1 (found ", signif(sum(init), 6), ").", call. = FALSE)
  init <- init / sum(init)

  mats <- as_transition_list(P, n_cycles, K)

  costs <- as.numeric(costs); utilities <- as.numeric(utilities)
  if (length(costs) != K) stop("`costs` must have length ", K, " (one value per state).", call. = FALSE)
  if (length(utilities) != K) stop("`utilities` must have length ", K, " (one value per state).", call. = FALSE)
  if (anyNA(costs) || anyNA(utilities) || any(!is.finite(costs)) || any(!is.finite(utilities)))
    stop("`costs` and `utilities` must be finite and non-missing.", call. = FALSE)
  if (any(utilities < 0)) stop("`utilities` must be non-negative.", call. = FALSE)

  if (is.null(state_names)) state_names <- paste0("S", seq_len(K))
  if (length(state_names) != K) stop("`state_names` must have length ", K, ".", call. = FALSE)

  # which states count towards life-years
  ly_mask <- rep(1, K)
  if (!is.null(dead_state)) {
    if (is.character(dead_state)) {
      idx <- match(dead_state, state_names)
      if (is.na(idx)) stop("`dead_state` ('", dead_state, "') is not one of the state names.", call. = FALSE)
    } else {
      idx <- suppressWarnings(as.integer(dead_state))
      if (length(idx) != 1L || is.na(idx) || idx < 1L || idx > K)
        stop("`dead_state` must be a single state index between 1 and ", K, " or a state name.", call. = FALSE)
    }
    ly_mask[idx] <- 0
  }

  # State occupancy at the start of each cycle: rows 1..n_cycles+1 correspond to cycles 0..n_cycles
  trace <- matrix(NA_real_, nrow = n_cycles + 1L, ncol = K)
  trace[1L, ] <- init
  for (t in seq_len(n_cycles)) {
    trace[t + 1L, ] <- as.numeric(trace[t, ] %*% mats[[t]])
  }
  colnames(trace) <- state_names

  start <- trace[seq_len(n_cycles), , drop = FALSE]
  end   <- trace[seq_len(n_cycles) + 1L, , drop = FALSE]
  occ   <- if (half_cycle_correction) 0.5 * (start + end) else start

  cycle_cost <- as.numeric(occ %*% costs)
  cycle_qaly <- as.numeric(occ %*% utilities)
  cycle_ly   <- as.numeric(occ %*% ly_mask) * cycle_length

  trace_df <- data.frame(cycle = 0:n_cycles, trace, check.names = FALSE)
  rewards <- data.frame(
    cycle = seq_len(n_cycles),
    cost = cycle_cost,
    qaly = cycle_qaly,
    ly = cycle_ly,
    discount_factor = disc,
    discounted_cost = cycle_cost * disc,
    discounted_qaly = cycle_qaly * disc
  )

  out <- list(
    trace = trace_df,
    rewards = rewards,
    total_cost = sum(cycle_cost * disc),
    total_qaly = sum(cycle_qaly * disc),
    total_ly = if (include_ly) sum(cycle_ly) else NA_real_,
    total_ly_discounted = if (include_ly) sum(cycle_ly * disc) else NA_real_,
    state_names = state_names,
    dead_state = dead_state,
    n_cycles = n_cycles,
    cycle_length = cycle_length,
    discount_rate = discount_rate,
    half_cycle_correction = half_cycle_correction,
    init = init,
    costs = costs,
    utilities = utilities
  )
  class(out) <- "markov_cea"
  out
}

#' @export
print.markov_cea <- function(x, ...) {
  cat("Markov cohort model (markov_cea)\n")
  cat("  states:      ", paste(x$state_names, collapse = ", "), "\n", sep = "")
  cat("  cycles:      ", x$n_cycles, " x ", x$cycle_length, " year(s)\n", sep = "")
  cat("  discount:    ", 100 * x$discount_rate, "% per year (first cycle undiscounted)\n", sep = "")
  cat("  half-cycle:  ", if (x$half_cycle_correction) "yes (average occupancy)" else "no (start of cycle)", "\n", sep = "")
  cat(sprintf("  total cost:  %.2f\n", x$total_cost))
  cat(sprintf("  total QALYs: %.4f\n", x$total_qaly))
  if (!is.na(x$total_ly)) cat(sprintf("  life-years:  %.4f (undiscounted)\n", x$total_ly))
  invisible(x)
}

#' @export
summary.markov_cea <- function(object, ...) {
  data.frame(
    n_cycles = object$n_cycles,
    cycle_length = object$cycle_length,
    discount_rate = object$discount_rate,
    half_cycle_correction = object$half_cycle_correction,
    total_cost = object$total_cost,
    total_qaly = object$total_qaly,
    total_ly = object$total_ly,
    total_ly_discounted = object$total_ly_discounted
  )
}