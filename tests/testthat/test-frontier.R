test_that("efficiency_frontier keeps all non-dominated strategies on the frontier", {
  f <- efficiency_frontier(cost = c(0, 1000, 5000), effect = c(0, 0.1, 0.2),
                           strategy = c("A", "B", "C"))
  expect_equal(f$strategy, c("A", "B", "C"))
  expect_true(all(f$on_frontier))
  expect_equal(f$icer_vs_prev, c(NA, 10000, 40000))
})

test_that("efficiency_frontier removes strictly dominated strategies", {
  # C is more expensive and less effective than B
  f <- efficiency_frontier(cost = c(0, 5000, 6000), effect = c(0, 0.5, 0.4),
                           strategy = c("A", "B", "C"))
  expect_equal(f$on_frontier, c(TRUE, TRUE, FALSE))
  expect_true(is.na(f$icer_vs_prev[3]))
  expect_equal(f$icer_vs_prev[2], 10000)

  # equal effect, higher cost -> dominated
  f2 <- efficiency_frontier(cost = c(0, 1000, 1500), effect = c(0, 0.1, 0.1),
                            strategy = c("A", "B", "B_expensive"))
  expect_equal(f2$on_frontier, c(TRUE, TRUE, FALSE))
})

test_that("efficiency_frontier removes extended-dominated strategies", {
  # B costs 30,000 per QALY vs A, but C costs only 12,500 per QALY vs A
  f <- efficiency_frontier(cost = c(0, 3000, 5000), effect = c(0, 0.1, 0.4),
                           strategy = c("A", "B", "C"))
  expect_equal(f$on_frontier, c(TRUE, FALSE, TRUE))
  expect_true(is.na(f$icer_vs_prev[2]))
  expect_equal(f$icer_vs_prev[3], 5000 / 0.4)

  # A, B, C, D with a non-convex step in the middle: C dropped, B and D kept
  f2 <- efficiency_frontier(cost = c(0, 1000, 2500, 4500), effect = c(0, 0.1, 0.15, 0.4),
                            strategy = c("A", "B", "C", "D"))
  expect_equal(f2$on_frontier, c(TRUE, TRUE, FALSE, TRUE))
  expect_equal(f2$icer_vs_prev[4], (4500 - 1000) / (0.4 - 0.1))
})

test_that("efficiency_frontier handles edge cases", {
  f1 <- efficiency_frontier(cost = 100, effect = 1, strategy = "Only")
  expect_true(f1$on_frontier)
  expect_true(is.na(f1$icer_vs_prev))

  # identical strategies: only one remains on the frontier
  f2 <- efficiency_frontier(cost = c(100, 100), effect = c(1, 1))
  expect_equal(sum(f2$on_frontier), 1L)

  expect_error(efficiency_frontier(cost = 1, effect = c(1, 2)))
  expect_error(efficiency_frontier(cost = numeric(0), effect = numeric(0)))
})