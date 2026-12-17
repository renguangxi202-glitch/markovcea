# Net monetary benefit

Net monetary benefit

## Usage

``` r
nmb(cost, effect, wtp)
```

## Arguments

- cost:

  Cost(s).

- effect:

  Health effect(s) (e.g. QALYs).

- wtp:

  Willingness to pay per unit of effect.

## Value

`effect * wtp - cost`, recycled in the usual R way.

## Examples

``` r
nmb(cost = 10000, effect = 0.5, wtp = 50000)
#> [1] 15000
```
