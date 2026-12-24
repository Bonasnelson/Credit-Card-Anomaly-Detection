test_that("average precision matches hand-worked values, with and without ties", {
  expect_equal(average_precision(c(4, 3, 2, 1), c(1, 0, 1, 0)), (1 + 2 / 3) / 2)
  expect_equal(average_precision(c(1, 1, 1, 1), c(1, 0, 0, 0)), 0.25)
  expect_equal(average_precision(c(2, 1), c(1, 0)), 1)
})

test_that("budget recall shares tied rows fairly", {
  score <- c(9, 5, 5, 5, 1, 1, 1, 1, 1, 1)
  y <- c(1, 1, 0, 0, 0, 0, 0, 0, 0, 0)
  expect_equal(recall_at_budget(score, y, 0.2), (1 + 1 / 3) / 2)
  expect_equal(budget_threshold(score, 0.2), 5)
  expect_equal(at_threshold(score, y, 5)$flagged, 4)
  expect_equal(at_threshold(score, y, 100)$precision, 0)
})

test_that("bootstrap differences are zero against itself", {
  y <- rep(c(1, 0, 0, 0), 25)
  s <- y + seq_along(y) / 1000
  out <- bootstrap_compare(list(a = s, b = s), y, list(c("b", "a")), budget = 0.25, reps = 20)
  expect_true(all(out$differences$low == 0 & out$differences$high == 0))
  expect_true(all(out$intervals$value == 1))
})
