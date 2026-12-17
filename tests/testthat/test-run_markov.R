test_that("run_markov reproduces the analytic two-state model", {
  # Alive -> Dead with probability 0.2 per cycle; Dead is absorbing
  P <- matrix(c(0.8, 0.2,
                0,   1), nrow = 2, byrow = TRUE)
  res <- run_markov(P, init = c(1, 0), costs = c(1000, 0), utilities = c(1, 0),
                    n_cycles = 3, discount_rate = 0, state_names = c("Alive", "Dead"),
                    dead_state = "Dead")

  # trace: occupancy at cycles 0..3
  expect_equal(res$trace$Alive, c(1, 0.8, 0.64, 0.512))
  expect_equal(res$trace$Dead, c(0, 0.2, 0.36, 0.488))
  expect_equal(res$trace$cycle, 0:3)
  expect_equal(names(res$trace), c("cycle", "Alive", "Dead"))

  # half-cycle correction: average of start and end occupancy
  occ <- 0.5 * (res$trace$Alive[1:3] + res$trace$Alive[2:4])
  expect_equal(res$rewards$ly, occ)
  expect_equal(res$total_ly, sum(occ))
  expect_equal(res$total_qaly, sum(occ))            # utility 1 while alive
  expect_equal(res$total_cost, 1000 * sum(occ))
  expect_equal(res$total_ly_discounted, sum(occ))

  # without half-cycle correction the start-of-cycle occupancy is used
  res_boc <- run_markov(P, init = c(1, 0), costs = c(1000, 0), utilities = c(1, 0),
                        n_cycles = 3, discount_rate = 0, half_cycle_correction = FALSE,
                        state_names = c("Alive", "Dead"), dead_state = 2)
  expect_equal(res_boc$total_ly, 1 + 0.8 + 0.64)
  expect_equal(res_boc$total_cost, 1000 * (1 + 0.8 + 0.64))

  # without a dead state, life-years equal total cohort time in the model
  res_all <- run_markov(P, init = c(1, 0), costs = c(1000, 0), utilities = c(1, 0),
                        n_cycles = 3, discount_rate = 0)
  expect_equal(res_all$total_ly, 3)
})

test_that("run_markov applies discounting from the second cycle onward", {
  P <- matrix(c(1, 0, 0, 1), nrow = 2, byrow = TRUE)  # everyone stays where they start
  res <- run_markov(P, init = c(1, 0), costs = c(100, 0), utilities = c(0.5, 0),
                    n_cycles = 3, discount_rate = 0.05, cycle_length = 1)
  expect_equal(res$rewards$discount_factor, c(1, 1 / 1.05, 1 / 1.05^2))
  expect_equal(res$total_cost, 100 * (1 + 1 / 1.05 + 1 / 1.05^2))
  expect_equal(res$total_qaly, 0.5 * (1 + 1 / 1.05 + 1 / 1.05^2))
  expect_equal(res$total_ly, 3)                         # undiscounted
  expect_equal(res$total_ly_discounted, 1 + 1 / 1.05 + 1 / 1.05^2)
})

test_that("run_markov supports cycle-dependent transition matrices", {
  P1 <- matrix(c(0.5, 0.5, 0, 1), nrow = 2, byrow = TRUE)
  P2 <- matrix(c(0, 1, 0, 1), nrow = 2, byrow = TRUE)
  res <- run_markov(list(P1, P2), init = c(1, 0), costs = c(0, 0), utilities = c(1, 0),
                    n_cycles = 2, discount_rate = 0)
  expect_equal(res$trace$S1, c(1, 0.5, 0))

  arr <- array(c(P1, P2), dim = c(2, 2, 2))
  res_arr <- run_markov(arr, init = c(1, 0), costs = c(0, 0), utilities = c(1, 0),
                        n_cycles = 2, discount_rate = 0)
  expect_equal(res_arr$trace, res$trace)
})

test_that("run_markov validates its inputs", {
  P <- matrix(c(0.9, 0.1, 0, 1), nrow = 2, byrow = TRUE)
  expect_error(run_markov(matrix(c(0.9, 0.2, 0, 1), nrow = 2, byrow = TRUE),
                          c(1, 0), c(1, 0), c(1, 0), 5))
  expect_error(run_markov(P, c(0.5, 0.4), c(1, 0), c(1, 0), 5))
  expect_error(run_markov(P, c(1, 0), c(1, 0, 0), c(1, 0), 5))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, 0), 5, discount_rate = -0.01))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, 0), 5, cycle_length = 0))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, 0), n_cycles = 0))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, -1), n_cycles = 5))
  expect_error(run_markov(list(P), c(1, 0), c(1, 0), c(1, 0), n_cycles = 2))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, 0), 5, state_names = "A"))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, 0), 5, dead_state = "Nobody"))
  expect_error(run_markov(P, c(1, 0), c(1, 0), c(1, 0), 5, dead_state = 9))
})

test_that("print and summary methods work", {
  P <- matrix(c(0.9, 0.1, 0, 1), nrow = 2, byrow = TRUE)
  res <- run_markov(P, c(1, 0), costs = c(100, 0), utilities = c(0.8, 0),
                    n_cycles = 10, state_names = c("Alive", "Dead"))
  expect_output(print(res), "Markov cohort model")
  expect_output(print(res), "total QALYs")
  s <- summary(res)
  expect_s3_class(s, "data.frame")
  expect_equal(nrow(s), 1L)
  expect_equal(s$total_cost, res$total_cost)
  expect_equal(s$total_qaly, res$total_qaly)
})