# Run a Markov cohort model

Simulates a cohort through a discrete-time Markov model for `n_cycles`
cycles and returns state occupancy together with discounted costs, QALYs
and life-years.

## Usage

``` r
run_markov(
  P,
  init,
  costs,
  utilities,
  n_cycles = 30L,
  discount_rate = 0.03,
  cycle_length = 1,
  half_cycle_correction = TRUE,
  state_names = NULL,
  dead_state = NULL,
  include_ly = TRUE
)
```

## Arguments

- P:

  Transition matrix (K x K, row-stochastic: `P[i, j]` is the probability
  of moving from state `i` to state `j`), or a list of `n_cycles`
  matrices, or a K x K x `n_cycles` array for a time-varying
  (cycle-dependent) Markov model.

- init:

  Numeric vector of length K: the initial state distribution (sums to
  1).

- costs:

  Numeric vector of length K: cost accrued per cycle spent in each
  state.

- utilities:

  Numeric vector of length K: health utility per cycle spent in each
  state (1 = full health, 0 = death).

- n_cycles:

  Number of cycles to run (positive integer).

- discount_rate:

  Annual discount rate applied to costs and QALYs (default 0.03).

- cycle_length:

  Length of one cycle in years (default 1).

- half_cycle_correction:

  Logical; if `TRUE` (default), each cycle's rewards are accrued on the
  average of start-of-cycle and end-of-cycle occupancy,
  `0.5 * (s_t + s_{t+1})`. If `FALSE`, the start-of-cycle occupancy
  `s_t` is used.

- state_names:

  Optional character vector of length K used to label states.

- dead_state:

  Optional index (or name) of the absorbing dead state. Occupancy in
  this state is excluded from life-years. If `NULL` (default), every
  state counts towards life-years (so a closed cohort accumulates
  `n_cycles * cycle_length` life-years). Ignored when
  `include_ly = FALSE`.

- include_ly:

  Logical; if `TRUE` (default), life-years (undiscounted total occupancy
  times cycle length) are also returned.

## Value

An object of class `"markov_cea"`, a list with elements `trace` (data
frame of state occupancy at cycles 0..`n_cycles`), `rewards` (data frame
with per-cycle cost, QALY, life-years and discount factors),
`total_cost`, `total_qaly`, `total_ly`, `total_ly_discounted`, and the
inputs used.

## Details

Discounting follows the convention that the first cycle is undiscounted:
cycle `t` (1-based) is multiplied by
`(1 + discount_rate)^(-(t - 1) * cycle_length)`.

## Examples

``` r
# Two-state alive/dead model, 10% annual mortality
P <- matrix(c(0.9, 0.1,
              0,   1), nrow = 2, byrow = TRUE)
res <- run_markov(P, init = c(1, 0), costs = c(1000, 0),
                  utilities = c(0.8, 0), n_cycles = 30,
                  state_names = c("Alive", "Dead"))
res
#> Markov cohort model (markov_cea)
#>   states:      Alive, Dead
#>   cycles:      30 x 1 year(s)
#>   discount:    3% per year (first cycle undiscounted)
#>   half-cycle:  yes (average occupancy)
#>   total cost:  7395.47
#>   total QALYs: 5.9164
#>   life-years:  30.0000 (undiscounted)
```
