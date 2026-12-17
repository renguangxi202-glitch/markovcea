# Incremental cost-effectiveness table

Compares each strategy with a chosen comparator: incremental cost,
incremental effect, ICER and net monetary benefit at a given willingness
to pay.

## Usage

``` r
cea_table(cost, effect, strategy = NULL, comparator = 1L, wtp = 50000)
```

## Arguments

- cost:

  Numeric vector of total costs, one per strategy.

- effect:

  Numeric vector of total effects (QALYs), one per strategy.

- strategy:

  Optional character vector of strategy names.

- comparator:

  Index (or name) of the comparator strategy.

- wtp:

  Willingness to pay per QALY (used for `nmb` and `favorable`).

## Value

A data frame with columns `strategy`, `cost`, `effect`, `inc_cost`,
`inc_effect`, `icer`, `interpretation`, `nmb` and `favorable`. `icer` is
`NA` for the comparator and when `inc_effect` is 0. `interpretation` is
one of "reference", "dominant" (less costly, more effective),
"dominated" (more costly, less effective) or "trade-off". `favorable` is
`TRUE` when the strategy's NMB exceeds the comparator's.

## Examples

``` r
cea_table(cost = c(1000, 5000, 3000), effect = c(1, 1.5, 0.9),
          strategy = c("Standard", "New", "Cheap"), comparator = 1, wtp = 50000)
#>   strategy cost effect inc_cost inc_effect   icer interpretation   nmb
#> 1 Standard 1000    1.0        0        0.0     NA      reference 49000
#> 2      New 5000    1.5     4000        0.5   8000      trade-off 70000
#> 3    Cheap 3000    0.9     2000       -0.1 -20000      dominated 42000
#>   favorable
#> 1     FALSE
#> 2      TRUE
#> 3     FALSE
```
