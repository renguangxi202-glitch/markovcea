# ============================================================================
# data-raw/psa_demo.R — generate data/psa_demo.rda
# Illustrative probabilistic sensitivity analysis draws for three strategies
# from a 3-state Markov model. All parameters are illustrative, not real data.
#
# Run from the package root:   Rscript data-raw/psa_demo.R
# ============================================================================

for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f)

set.seed(2026)
n_sim <- 1000L
n_cycles <- 20L

beta_ab <- function(m, prec) c(shape1 = m * prec, shape2 = (1 - m) * prec)

strategies <- list(
  standard = list(
    p_prog = c(0.10, 300), p_ds = c(0.010, 600), p_dp = c(0.20, 300),
    cost_stable = 1500, cost_prog = 6000, u_stable = c(0.85, 0.03), u_prog = c(0.65, 0.03)
  ),
  newdrug = list(
    p_prog = c(0.06, 300), p_ds = c(0.008, 600), p_dp = c(0.16, 300),
    cost_stable = 7500, cost_prog = 12000, u_stable = c(0.87, 0.03), u_prog = c(0.67, 0.03)
  ),
  combo = list(
    p_prog = c(0.055, 300), p_ds = c(0.007, 600), p_dp = c(0.15, 300),
    cost_stable = 10500, cost_prog = 15000, u_stable = c(0.88, 0.03), u_prog = c(0.68, 0.03)
  )
)

simulate_strategy <- function(sp) {
  cost <- numeric(n_sim); qaly <- numeric(n_sim)
  ab_prog <- beta_ab(sp$p_prog[1], sp$p_prog[2])
  ab_ds   <- beta_ab(sp$p_ds[1],   sp$p_ds[2])
  ab_dp   <- beta_ab(sp$p_dp[1],   sp$p_dp[2])
  ab_us   <- beta_ab(sp$u_stable[1], sp$u_stable[1] * (1 - sp$u_stable[1]) / sp$u_stable[2]^2 - 1)
  ab_up   <- beta_ab(sp$u_prog[1],   sp$u_prog[1] * (1 - sp$u_prog[1]) / sp$u_prog[2]^2 - 1)
  cv <- 0.15
  for (i in seq_len(n_sim)) {
    p_prog <- rbeta(1, ab_prog[1], ab_prog[2])
    p_ds   <- rbeta(1, ab_ds[1],   ab_ds[2])
    p_dp   <- rbeta(1, ab_dp[1],   ab_dp[2])
    P <- matrix(c(1 - p_prog - p_ds, p_prog, p_ds,
                  0,                1 - p_dp, p_dp,
                  0,                0,       1), nrow = 3, byrow = TRUE)
    c_st <- sp$cost_stable * rgamma(1, shape = 1 / cv^2, scale = cv^2)
    c_pr <- sp$cost_prog   * rgamma(1, shape = 1 / cv^2, scale = cv^2)
    res <- run_markov(P, init = c(1, 0, 0), costs = c(c_st, c_pr, 0),
                      utilities = c(rbeta(1, ab_us[1], ab_us[2]),
                                    rbeta(1, ab_up[1], ab_up[2]), 0),
                      n_cycles = n_cycles, discount_rate = 0.03,
                      state_names = c("Stable", "Progressed", "Dead"), dead_state = "Dead")
    cost[i] <- res$total_cost; qaly[i] <- res$total_qaly
  }
  data.frame(cost = cost, qaly = qaly)
}

out <- data.frame(sim = seq_len(n_sim))
for (nm in names(strategies)) {
  s <- simulate_strategy(strategies[[nm]])
  out[[paste0("cost_", nm)]] <- s$cost
  out[[paste0("qaly_", nm)]] <- s$qaly
}

dir.create("data", showWarnings = FALSE)
psa_demo <- out
save(psa_demo, file = "data/psa_demo.rda", version = 2, compress = "xz")

# ---- quick look --------------------------------------------------------------
means <- sapply(names(strategies), function(nm)
  c(cost = mean(out[[paste0("cost_", nm)]]), qaly = mean(out[[paste0("qaly_", nm)]])))
print(round(means, 3))
print(cea_table(cost = means["cost", ], effect = means["qaly", ],
                strategy = names(strategies), comparator = "standard", wtp = 50000), digits = 5)
print(efficiency_frontier(cost = means["cost", ], effect = means["qaly", ],
                          strategy = names(strategies)), digits = 5)
ce <- ceac(as.matrix(out[, paste0("cost_", names(strategies))]),
           as.matrix(out[, paste0("qaly_", names(strategies))]),
           wtp = c(20000, 30000, 50000, 100000), strategy = names(strategies))
print(ce, digits = 3)
print(evpi(as.matrix(out[, paste0("cost_", names(strategies))]),
           as.matrix(out[, paste0("qaly_", names(strategies))]),
           wtp = c(20000, 30000, 50000, 100000), population = 1000, strategy = names(strategies)), digits = 4)
cat("Saved data/psa_demo.rda\n")