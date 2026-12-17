test_that("ceac returns winning probabilities that sum to one", {
  # Standard is cheaper in both draws; New is more effective in both draws
  # draw 1: cost (0, 10000), effect (0.1, 0.3)  -> tie at wtp 50,000
  # draw 2: cost (2000, 8000), effect (0.1, 0.3) -> New wins at wtp 50,000
  cost <- matrix(c(0, 10000,
                   2000, 8000), ncol = 2, byrow = TRUE)
  effect <- matrix(c(0.1, 0.3,
                     0.1, 0.3), ncol = 2, byrow = TRUE)
  ce <- ceac(cost, effect, wtp = c(0, 50000, 100000), strategy = c("Standard", "New"))

  expect_equal(names(ce), c("wtp", "strategy", "probability"))
  expect_equal(levels(ce$strategy), c("Standard", "New"))
  expect_equal(nrow(ce), 6L)

  # wtp = 0: NMB = -cost -> Standard wins both draws
  expect_equal(ce$probability[ce$wtp == 0], c(1, 0))
  # wtp = 50,000: tie in draw 1 (split 0.5/0.5), New in draw 2 -> Standard 0.25, New 0.75
  expect_equal(ce$probability[ce$wtp == 50000], c(0.25, 0.75))
  # wtp = 100,000: New wins both draws
  expect_equal(ce$probability[ce$wtp == 100000], c(0, 1))
  # Every threshold: probabilities sum to 1
  expect_equal(as.numeric(tapply(ce$probability, ce$wtp, sum)), c(1, 1, 1))

  # Single deterministic draw: the strategy with larger NMB wins with probability 1
  ce1 <- ceac(matrix(c(1000, 5000), ncol = 2), matrix(c(0.5, 0.55), ncol = 2), wtp = 10000)
  expect_equal(ce1$probability, c(1, 0))
})

test_that("ceac splits ties equally", {
  cost <- matrix(c(0, 10000), ncol = 2)                 # one draw, 2 strategies
  effect <- matrix(c(0.1, 0.3), ncol = 2)
  ce <- ceac(cost, effect, wtp = 50000)                 # both NMB = 5000
  expect_equal(ce$probability, c(0.5, 0.5))
})

test_that("evpi matches a hand calculation", {
  # two draws, two strategies
  cost <- matrix(c(0, 5000,
                   0, 15000), ncol = 2, byrow = TRUE)
  effect <- matrix(c(0.2, 0.22,
                     0.2, 0.45), ncol = 2, byrow = TRUE)
  ev <- evpi(cost, effect, wtp = 100000, population = 1000,
             strategy = c("Standard", "New"))

  # draw 1: NMB Standard = 20000, New = 17000 -> Standard
  # draw 2: NMB Standard = 20000, New = 30000 -> New
  # perfect information: mean(20000, 30000) = 25000
  # current: max(20000, mean(c(17000, 30000)) = 23500) = 23500
  expect_equal(ev$expected_nmb_perfect, 25000)
  expect_equal(ev$expected_nmb_current, 23500)
  expect_equal(ev$evpi_per_person, 1500)
  expect_equal(ev$evpi_population, 1500000)
  expect_equal(ev$current_best, "New")
})

test_that("evpi is zero when one strategy dominates in every draw", {
  cost <- matrix(c(1000, 2000, 1500, 2500), ncol = 2, byrow = TRUE)
  effect <- matrix(c(0.5, 0.4, 0.6, 0.55), ncol = 2, byrow = TRUE)
  ev <- evpi(cost, effect, wtp = c(0, 50000, 100000), population = 100,
             strategy = c("A", "B"))
  expect_equal(ev$evpi_per_person, c(0, 0, 0))
  expect_equal(ev$current_best, c("A", "A", "A"))
})

test_that("psa functions validate inputs", {
  cost <- matrix(c(0, 1000), ncol = 2); effect <- matrix(c(0.1, 0.2), ncol = 2)
  expect_error(ceac(cost, matrix(c(0.1, 0.2, 0.3, 0.4), nrow = 2), wtp = 1000))
  expect_error(ceac(cost, effect, wtp = -1))
  expect_error(evpi(cost, effect, wtp = 1000, population = -5))
  expect_error(ceac(cost, effect, wtp = 1000, strategy = c("only one")))
})

test_that("psa_demo dataset is consistent", {
  expect_true(is.data.frame(psa_demo))
  expect_equal(nrow(psa_demo), 1000L)
  expect_false(anyNA(psa_demo))
  expect_true(all(psa_demo$cost_standard > 0))
  expect_true(all(psa_demo$qaly_standard > 0))
  cost <- as.matrix(psa_demo[, c("cost_standard", "cost_newdrug", "cost_combo")])
  effect <- as.matrix(psa_demo[, c("qaly_standard", "qaly_newdrug", "qaly_combo")])
  ce <- ceac(cost, effect, wtp = c(20000, 50000, 100000),
             strategy = c("Standard", "New drug", "New drug + monitoring"))
  expect_equal(as.numeric(tapply(ce$probability, ce$wtp, sum)), c(1, 1, 1))
  ev <- evpi(cost, effect, wtp = c(20000, 50000, 100000), population = 1000,
             strategy = c("Standard", "New drug", "New drug + monitoring"))
  expect_true(all(ev$evpi_population >= 0))
  expect_equal(ev$evpi_population, ev$evpi_per_person * 1000)
})