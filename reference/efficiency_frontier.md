# Efficiency frontier (cost-effectiveness acceptability frontier)

Identifies the non-dominated strategies on the cost-effectiveness plane
after removing strictly dominated strategies and strategies subject to
extended dominance, and computes the ICER between consecutive frontier
points.

## Usage

``` r
efficiency_frontier(cost, effect, strategy = NULL)
```

## Arguments

- cost:

  Numeric vector of total costs, one per strategy.

- effect:

  Numeric vector of total effects (QALYs), one per strategy.

- strategy:

  Optional character vector of strategy names.

## Value

A data frame with one row per strategy (in the input order) and columns
`strategy`, `cost`, `effect`, `on_frontier` (logical), `icer_vs_prev`
(incremental cost-effectiveness ratio relative to the previous strategy
on the frontier; `NA` for the first frontier point and for strategies
not on the frontier).

## Details

A strategy is strictly dominated if another strategy is at least as
effective at no greater cost (and better on at least one dimension); it
is subject to extended dominance if a linear combination of two other
strategies achieves the same effect at lower cost, which shows up as a
non-increasing sequence of ICERs along the frontier.

## Examples

``` r
# B is extended-dominated by a mix of A and C
efficiency_frontier(cost = c(0, 3000, 5000), effect = c(0, 0.1, 0.4),
                    strategy = c("A", "B", "C"))
#>   strategy cost effect on_frontier icer_vs_prev
#> 1        A    0    0.0        TRUE           NA
#> 2        B 3000    0.1       FALSE           NA
#> 3        C 5000    0.4        TRUE        12500
```
