# Getting started with markovcea

`markovcea` is a small, base-R-only toolkit for Markov cohort
cost-effectiveness analysis. This vignette walks through a three-state
model, incremental analysis, the efficiency frontier, and probabilistic
sensitivity analysis (PSA) with cost-effectiveness acceptability curves
(CEAC) and expected value of perfect information (EVPI).

## A three-state cohort model

Consider an illustrative disease with three health states: `Stable`,
`Progressed` and `Dead`. Each row of the transition matrix gives the
probabilities of moving from one state to the others in one annual
cycle.

``` r

P <- matrix(c(0.84, 0.11, 0.05,
              0.00, 0.80, 0.20,
              0.00, 0.00, 1.00), nrow = 3, byrow = TRUE)
P
#>      [,1] [,2] [,3]
#> [1,] 0.84 0.11 0.05
#> [2,] 0.00 0.80 0.20
#> [3,] 0.00 0.00 1.00

res <- run_markov(P,
                  init = c(1, 0, 0),
                  costs = c(2000, 8000, 0),
                  utilities = c(0.85, 0.65, 0),
                  n_cycles = 30,
                  discount_rate = 0.03,
                  state_names = c("Stable", "Progressed", "Dead"),
                  dead_state = "Dead")
res
#> Markov cohort model (markov_cea)
#>   states:      Stable, Progressed, Dead
#>   cycles:      30 x 1 year(s)
#>   discount:    3% per year (first cycle undiscounted)
#>   half-cycle:  yes (average occupancy)
#>   total cost:  30808.66
#>   total QALYs: 5.9245
#>   life-years:  9.0875 (undiscounted)
```

[`run_markov()`](https://renguangxi202-glitch.github.io/markovcea/reference/run_markov.md)
returns the state occupancy trace (cycles 0 to `n_cycles`), the
per-cycle rewards and the discounted totals. Rewards are computed with a
half-cycle correction by default: each cycle’s occupancy is averaged
between the start and the end of the cycle, `0.5 * (s_t + s_{t+1})`.

``` r

head(res$trace, 4)
#>   cycle   Stable Progressed    Dead
#> 1     0 1.000000   0.000000 0.00000
#> 2     1 0.840000   0.110000 0.05000
#> 3     2 0.705600   0.180400 0.11400
#> 4     3 0.592704   0.221936 0.18536
head(res$rewards, 3)
#>   cycle     cost      qaly      ly discount_factor discounted_cost
#> 1     1 2280.000 0.8177500 0.97500       1.0000000        2280.000
#> 2     2 2707.200 0.7512600 0.91800       0.9708738        2628.350
#> 3     3 2907.648 0.6825384 0.85032       0.9425959        2740.737
#>   discounted_qaly
#> 1       0.8177500
#> 2       0.7293786
#> 3       0.6433579
summary(res)
#>   n_cycles cycle_length discount_rate half_cycle_correction total_cost
#> 1       30            1          0.03                  TRUE   30808.66
#>   total_qaly total_ly total_ly_discounted
#> 1   5.924461 9.087454            7.583363
```

`dead_state` tells the model which state does not accrue life-years; the
cohort only loses life-years by occupying `Dead`. With a 3% annual
discount rate the model gives 30808.66 in total costs and 5.9245 QALYs.

### Time-varying transitions

For cycle-dependent models, supply either a list of `n_cycles` matrices
or a `K x K x n_cycles` array. Here, for illustration, the probability
of dying from `Progressed` doubles after cycle 20:

``` r

P_late <- P
P_late[2, ] <- c(0, 0.6, 0.4)
P_list <- c(rep(list(P), 20), rep(list(P_late), 10))  # 30 cycles total
res_tv <- run_markov(P_list, init = c(1, 0, 0), costs = c(2000, 8000, 0),
                     utilities = c(0.85, 0.65, 0),
                     state_names = c("Stable", "Progressed", "Dead"),
                     dead_state = "Dead")
res_tv
#> Markov cohort model (markov_cea)
#>   states:      Stable, Progressed, Dead
#>   cycles:      30 x 1 year(s)
#>   discount:    3% per year (first cycle undiscounted)
#>   half-cycle:  yes (average occupancy)
#>   total cost:  30306.80
#>   total QALYs: 5.8837
#>   life-years:  8.9585 (undiscounted)
```

Rates can be converted to per-cycle probabilities with
[`rate_to_prob()`](https://renguangxi202-glitch.github.io/markovcea/reference/rate_to_prob.md):

``` r

rate_to_prob(0.1)                # 10% annual rate -> 1 - exp(-0.1)
#> [1] 0.09516258
rate_to_prob(0.1, cycle_length = 0.5)
#> [1] 0.04877058
```

## Incremental analysis and the efficiency frontier

[`cea_table()`](https://renguangxi202-glitch.github.io/markovcea/reference/cea_table.md)
compares every strategy with a chosen comparator and reports incremental
costs, incremental effects, ICERs and net monetary benefit (NMB).

``` r

cea_table(cost = c(1000, 5000, 3000),
          effect = c(1, 1.5, 0.9),
          strategy = c("Standard", "New", "Cheap"),
          comparator = 1, wtp = 50000)
#>   strategy cost effect inc_cost inc_effect   icer interpretation   nmb
#> 1 Standard 1000    1.0        0        0.0     NA      reference 49000
#> 2      New 5000    1.5     4000        0.5   8000      trade-off 70000
#> 3    Cheap 3000    0.9     2000       -0.1 -20000      dominated 42000
#>   favorable
#> 1     FALSE
#> 2      TRUE
#> 3     FALSE
```

A strategy is *strictly dominated* if another strategy is at least as
effective and no more costly. A strategy can also be
*extended-dominated*: a linear mix of two other strategies achieves the
same effect at a lower cost. Both are removed by
[`efficiency_frontier()`](https://renguangxi202-glitch.github.io/markovcea/reference/efficiency_frontier.md):

``` r

efficiency_frontier(cost = c(0, 3000, 5000),
                    effect = c(0, 0.1, 0.4),
                    strategy = c("A", "B", "C"))
#>   strategy cost effect on_frontier icer_vs_prev
#> 1        A    0    0.0        TRUE           NA
#> 2        B 3000    0.1       FALSE           NA
#> 3        C 5000    0.4        TRUE        12500
```

## Probabilistic sensitivity analysis: CEAC and EVPI

The package ships `psa_demo`, 1,000 illustrative PSA draws of total cost
and QALYs for three strategies (standard care, a new drug, and the new
drug plus monitoring). The parameters are simulated
(`data-raw/psa_demo.R`) and are not real data.

``` r

head(psa_demo, 2)
#>   sim cost_standard qaly_standard cost_newdrug qaly_newdrug cost_combo
#> 1   1      27712.75      7.097109     74949.83     8.543430   132181.1
#> 2   2      25433.48      8.098412     88738.81     9.884389   184179.4
#>   qaly_combo
#> 1   8.130383
#> 2  10.696557
cost <- as.matrix(psa_demo[, c("cost_standard", "cost_newdrug", "cost_combo")])
effect <- as.matrix(psa_demo[, c("qaly_standard", "qaly_newdrug", "qaly_combo")])
strategies <- c("Standard", "New drug", "New drug + monitoring")
round(colMeans(cost), 2)
#> cost_standard  cost_newdrug    cost_combo 
#>      27097.13      97150.25     134627.31
round(colMeans(effect), 3)
#> qaly_standard  qaly_newdrug    qaly_combo 
#>         7.490         9.400         9.806
```

### Cost-effectiveness acceptability curves

At each willingness-to-pay (WTP) threshold,
[`ceac()`](https://renguangxi202-glitch.github.io/markovcea/reference/ceac.md)
reports the proportion of PSA draws in which each strategy has the
highest NMB.

``` r

wtp_grid <- seq(0, 100000, by = 5000)
cea_curves <- ceac(cost, effect, wtp = wtp_grid, strategy = strategies)
subset(cea_curves, wtp %in% c(20000, 50000, 100000))
#>      wtp              strategy probability
#> 13 2e+04              Standard       0.962
#> 14 2e+04              New drug       0.038
#> 15 2e+04 New drug + monitoring       0.000
#> 31 5e+04              Standard       0.175
#> 32 5e+04              New drug       0.552
#> 33 5e+04 New drug + monitoring       0.273
#> 61 1e+05              Standard       0.024
#> 62 1e+05              New drug       0.477
#> 63 1e+05 New drug + monitoring       0.499

plot(wtp_grid, rep(NA_real_, length(wtp_grid)),
     xlim = range(wtp_grid), ylim = c(0, 1),
     xlab = "Willingness to pay per QALY",
     ylab = "Probability of being cost-effective",
     main = "Cost-effectiveness acceptability curves")
cols <- c("grey40", "#1b9e77", "#d95f02")
for (i in seq_along(strategies)) {
  s <- strategies[i]
  lines(wtp_grid, cea_curves$probability[cea_curves$strategy == s],
        col = cols[i], lwd = 2)
}
legend("topright", legend = strategies, col = cols, lwd = 2, bty = "n")
```

![](markovcea_files/figure-html/ceac-1.png)

### Expected value of perfect information

[`evpi()`](https://renguangxi202-glitch.github.io/markovcea/reference/evpi.md)
compares the expected NMB of the currently optimal strategy with the
expected NMB if the true strategy were known (the average over draws of
the maximum NMB).

``` r

ev <- evpi(cost, effect, wtp = c(20000, 50000, 100000),
           population = 1000, strategy = strategies)
ev
#>     wtp expected_nmb_current expected_nmb_perfect evpi_per_person
#> 1 2e+04             122694.0             123004.9        310.8181
#> 2 5e+04             372861.9             387159.5      14297.6139
#> 3 1e+05             845937.0             879801.6      33864.5314
#>   evpi_population          current_best
#> 1        310818.1              Standard
#> 2      14297613.9              New drug
#> 3      33864531.4 New drug + monitoring
```

`evpi_per_person` is the per-patient value of resolving uncertainty;
multiplying by the decision population gives `evpi_population`.

## Notes and conventions

- **Discounting**: cycle `t` is discounted by
  `(1 + discount_rate)^(-(t - 1) * cycle_length)`, so the first cycle is
  undiscounted (standard HTA convention).
- **Half-cycle correction**: `half_cycle_correction = TRUE` (default)
  averages start- and end-of-cycle occupancy; set it to `FALSE` for
  start-of-cycle accounting.
- **Life-years**: state occupancy is counted in every state except
  `dead_state` (when supplied).
- **Validation**: transition rows and the initial distribution must sum
  to 1, and all inputs are checked for length, sign and missing values.
- `psa_demo` is **illustrative only** and should not be cited as real
  data.
