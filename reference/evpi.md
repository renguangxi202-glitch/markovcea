# Expected value of perfect information (EVPI)

Computes, for each willingness-to-pay threshold, the expected value of
perfect information from probabilistic sensitivity analysis draws: the
difference between the expected net monetary benefit with perfect
information (the mean over draws of the maximum NMB) and the expected
NMB of the optimal strategy given current information (the maximum over
strategies of the mean NMB).

## Usage

``` r
evpi(cost, effect, wtp, population = 1, strategy = NULL)
```

## Arguments

- cost:

  Matrix of simulated costs (`n_sim` x `n_strategy`), or a vector.

- effect:

  Matrix of simulated effects, same dimensions as `cost`.

- wtp:

  Numeric vector of willingness-to-pay thresholds.

- population:

  Size of the population affected by the decision (default 1);
  multiplied by the per-person EVPI to give total EVPI.

- strategy:

  Optional strategy names.

## Value

A data frame with columns `wtp`, `expected_nmb_current`,
`expected_nmb_perfect`, `evpi_per_person`, `evpi_population` and
`current_best` (the strategy with the highest expected NMB at that
threshold).

## Examples

``` r
cost <- matrix(c(0, 5000, 0, 15000), ncol = 2)
effect <- matrix(c(0.2, 0.22, 0.2, 0.45), ncol = 2)
evpi(cost, effect, wtp = 100000, population = 1000,
     strategy = c("Standard", "New"))
#>     wtp expected_nmb_current expected_nmb_perfect evpi_per_person
#> 1 1e+05                25000                25000               0
#>   evpi_population current_best
#> 1               0          New
```
