# markovcea 1.1.0

* Add a "Getting started with markovcea" vignette covering the three-state cohort
  model, time-varying transitions, incremental analysis, the efficiency frontier,
  CEAC and EVPI.
* Add a pkgdown documentation site: <https://renguangxi202-glitch.github.io/markovcea/>.

# markovcea 1.0.0

* First release.
* `run_markov()`: Markov cohort simulation with half-cycle correction, discounting,
  cycle-dependent transition matrices, optional dead-state exclusion from life-years.
* `discount_factor()`, `rate_to_prob()`, `nmb()`: small helpers.
* `cea_table()`: incremental cost, effect, ICER, NMB versus a comparator, with
  dominant/dominated classification.
* `efficiency_frontier()`: strict dominance and extended dominance, ICERs along the frontier.
* `ceac()`, `evpi()`: cost-effectiveness acceptability curves and expected value of
  perfect information from probabilistic sensitivity analysis draws.
* `psa_demo`: 1,000 illustrative PSA draws for three strategies from a three-state model.