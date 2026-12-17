# Changelog

## markovcea 1.1.0

- Add a “Getting started with markovcea” vignette covering the
  three-state cohort model, time-varying transitions, incremental
  analysis, the efficiency frontier, CEAC and EVPI.
- Add a pkgdown documentation site:
  <https://renguangxi202-glitch.github.io/markovcea/>.

## markovcea 1.0.0

- First release.
- [`run_markov()`](https://renguangxi202-glitch.github.io/markovcea/reference/run_markov.md):
  Markov cohort simulation with half-cycle correction, discounting,
  cycle-dependent transition matrices, optional dead-state exclusion
  from life-years.
- [`discount_factor()`](https://renguangxi202-glitch.github.io/markovcea/reference/discount_factor.md),
  [`rate_to_prob()`](https://renguangxi202-glitch.github.io/markovcea/reference/rate_to_prob.md),
  [`nmb()`](https://renguangxi202-glitch.github.io/markovcea/reference/nmb.md):
  small helpers.
- [`cea_table()`](https://renguangxi202-glitch.github.io/markovcea/reference/cea_table.md):
  incremental cost, effect, ICER, NMB versus a comparator, with
  dominant/dominated classification.
- [`efficiency_frontier()`](https://renguangxi202-glitch.github.io/markovcea/reference/efficiency_frontier.md):
  strict dominance and extended dominance, ICERs along the frontier.
- [`ceac()`](https://renguangxi202-glitch.github.io/markovcea/reference/ceac.md),
  [`evpi()`](https://renguangxi202-glitch.github.io/markovcea/reference/evpi.md):
  cost-effectiveness acceptability curves and expected value of perfect
  information from probabilistic sensitivity analysis draws.
- `psa_demo`: 1,000 illustrative PSA draws for three strategies from a
  three-state model.
