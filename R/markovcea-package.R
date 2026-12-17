#' markovcea: Markov Cohort Models for Cost-Effectiveness Analysis
#'
#' A lightweight toolkit for Markov cohort models in cost-effectiveness analysis,
#' depending only on base R and 'stats'.
#'
#' Main functions:
#' * [run_markov()] — simulate a Markov cohort model with half-cycle correction and discounting.
#' * [discount_factor()] — discount factors for a sequence of cycles.
#' * [rate_to_prob()] — convert rates to cycle probabilities.
#' * [nmb()] — net monetary benefit.
#' * [cea_table()] — incremental cost-effectiveness table against a comparator.
#' * [efficiency_frontier()] — efficiency frontier with dominance and extended dominance.
#' * [ceac()] — cost-effectiveness acceptability curves from PSA draws.
#' * [evpi()] — expected value of perfect information from PSA draws.
#'
#' @keywords internal
"_PACKAGE"