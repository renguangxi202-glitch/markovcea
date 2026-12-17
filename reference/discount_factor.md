# Discount factors for a sequence of cycles

Discount factors for a sequence of cycles

## Usage

``` r
discount_factor(discount_rate, cycle_length = 1, n_cycles)
```

## Arguments

- discount_rate:

  Annual discount rate (e.g. 0.03); 0 for no discounting.

- cycle_length:

  Length of one model cycle in years (default 1).

- n_cycles:

  Number of cycles.

## Value

Numeric vector of length `n_cycles` with
`(1 + discount_rate)^(-(t - 1) * cycle_length)`. The first cycle is not
discounted.

## Examples

``` r
discount_factor(0.03, 1, 3)
#> [1] 1.0000000 0.9708738 0.9425959
```
