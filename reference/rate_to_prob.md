# Convert rates to cycle probabilities

Converts a constant hazard (rate per unit time) into the probability of
the event occurring within one cycle under the exponential survival
assumption.

## Usage

``` r
rate_to_prob(rate, cycle_length = 1)
```

## Arguments

- rate:

  Non-negative rate(s) per unit time (e.g. per year).

- cycle_length:

  Length of the model cycle in the same time units (default 1).

## Value

`1 - exp(-rate * cycle_length)`, vectorised over `rate`.

## Examples

``` r
rate_to_prob(0.1, cycle_length = 1)   # ~0.0952
#> [1] 0.09516258
rate_to_prob(c(0.05, 0.2), cycle_length = 0.5)
#> [1] 0.02469009 0.09516258
```
