# Cost-effectiveness acceptability curve (CEAC)

For each willingness-to-pay threshold, computes the proportion of Monte
Carlo draws (probabilistic sensitivity analysis) in which each strategy
has the highest net monetary benefit. Ties are split equally between the
tied strategies.

## Usage

``` r
ceac(cost, effect, wtp, strategy = NULL)
```

## Arguments

- cost:

  Matrix of simulated total costs (`n_sim` rows x `n_strategy` columns),
  or a vector for a single strategy.

- effect:

  Matrix of simulated total effects (QALYs/QALYs gained), same
  dimensions as `cost`.

- wtp:

  Numeric vector of willingness-to-pay thresholds.

- strategy:

  Optional strategy names (length = number of columns).

## Value

A data frame with columns `wtp`, `strategy` (factor, levels in strategy
order) and `probability`, one row per threshold and strategy.

## Examples

``` r
cost <- matrix(c(1000, 1200, 10000, 9000), ncol = 2)
effect <- matrix(c(0.5, 0.6, 0.8, 0.85), ncol = 2)
ceac(cost, effect, wtp = seq(0, 100000, by = 25000), strategy = c("Standard", "New"))
#>       wtp strategy probability
#> 1       0 Standard           1
#> 2       0      New           0
#> 3   25000 Standard           1
#> 4   25000      New           0
#> 5   50000 Standard           0
#> 6   50000      New           1
#> 7   75000 Standard           0
#> 8   75000      New           1
#> 9  100000 Standard           0
#> 10 100000      New           1
```
