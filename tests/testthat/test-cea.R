test_that("rate_to_prob converts rates to cycle probabilities", {
  expect_equal(rate_to_prob(0.1), 1 - exp(-0.1))
  expect_equal(rate_to_prob(0.1, cycle_length = 2), 1 - exp(-0.2))
  expect_equal(rate_to_prob(c(0, 0.05, 0.2)), 1 - exp(-c(0, 0.05, 0.2)))
  expect_error(rate_to_prob(-0.1))
  expect_error(rate_to_prob(0.1, cycle_length = 0))
  expect_error(rate_to_prob("a"))
})

test_that("nmb computes net monetary benefit", {
  expect_equal(nmb(10000, 0.5, 50000), 15000)
  expect_equal(nmb(c(1000, 2000), c(0.5, 0.5), 50000), c(24000, 23000))
  expect_equal(nmb(1000, 0.5, c(0, 50000)), c(-1000, 24000))
})

test_that("discount_factor follows the first-cycle-undiscounted convention", {
  expect_equal(discount_factor(0.03, 1, 3), c(1, 1 / 1.03, 1 / 1.03^2))
  expect_equal(discount_factor(0.03, 0.5, 3), c(1, 1 / 1.03^0.5, 1 / 1.03))
  expect_equal(discount_factor(0, 1, 4), rep(1, 4))
  expect_error(discount_factor(-0.03, 1, 3))
  expect_error(discount_factor(0.03, 0, 3))
})

test_that("cea_table computes incremental quantities against a comparator", {
  tab <- cea_table(cost = c(1000, 5000, 3000), effect = c(1, 1.5, 0.8),
                   strategy = c("Standard", "New", "Cheap"), comparator = 1, wtp = 50000)
  expect_equal(tab$inc_cost, c(0, 4000, 2000))
  expect_equal(tab$inc_effect, c(0, 0.5, -0.2))
  expect_equal(tab$icer, c(NA, 8000, -10000))
  expect_equal(tab$interpretation, c("reference", "trade-off", "dominated"))
  expect_equal(tab$nmb, c(49000, 70000, 37000))
  expect_equal(tab$favorable, c(FALSE, TRUE, FALSE))

  # dominant strategy: less costly and more effective
  tab2 <- cea_table(cost = c(5000, 4000), effect = c(1, 1.2), strategy = c("Old", "New"))
  expect_equal(tab2$interpretation[2], "dominant")
  expect_equal(tab2$icer[2], -5000)

  # comparator can be given by name; zero incremental effect gives NA ICER
  tab3 <- cea_table(cost = c(1000, 1000), effect = c(1, 1), strategy = c("A", "B"), comparator = "A")
  expect_true(is.na(tab3$icer[2]))
  expect_equal(tab3$interpretation[2], "equal")
  expect_error(cea_table(cost = 1, effect = c(1, 2)))
  expect_error(cea_table(cost = c(1, 2), effect = c(1, 2), comparator = 5))
})