test_that("bad files are rejected with a clear message", {
  d <- fake_transactions(20)
  expect_error(read_transactions(write_temp(d[, -2])), "Missing column.*V1")
  expect_error(read_transactions(write_temp(d[0, ])), "no rows")
  empty <- tempfile()
  file.create(empty)
  expect_error(read_transactions(empty), "Cannot read CSV")
  expect_error(read_transactions("no-such-file.csv"), "not found")
  bad <- d
  bad$V3 <- as.character(bad$V3)
  bad$V3[2] <- "abc"
  expect_error(read_transactions(write_temp(bad)), "V3 has blank or non-numeric")
  bad <- d
  bad$Amount[1] <- NA
  expect_error(read_transactions(write_temp(bad)), "Amount has blank")
  bad <- d
  bad$Amount[1] <- -1
  expect_error(read_transactions(write_temp(bad)), "negative")
  bad <- d
  bad$Class[1] <- 2
  expect_error(read_transactions(write_temp(bad)), "0 or 1")
})

test_that("columns are matched by name and Class is optional for scoring", {
  d <- fake_transactions(20)
  shuffled <- cbind(extra = "x", d[, rev(names(d))])
  expect_equal(names(read_transactions(write_temp(shuffled))), names(d))
  expect_false("Class" %in% names(read_transactions(write_temp(d[, names(d) != "Class"]), require_class = FALSE)))
})

test_that("the hour cycle wraps after a day", {
  d <- fake_transactions(3)
  d$Time <- c(3600, 3600 + 86400, 3600 + 5 * 86400)
  f <- add_features(d)
  expect_equal(f$hour_sin, rep(sin(2 * pi / 24), 3))
  expect_equal(f$log_amount, log1p(d$Amount))
})

test_that("split follows time and keeps one second in one part", {
  d <- fake_transactions(1000)
  d$Time <- rep(1:100, each = 10)
  p <- split_by_time(d[sample(nrow(d)), ])
  expect_equal(sum(vapply(p, nrow, 1L)), 1000)
  expect_lt(max(p$train$Time), min(p$valid$Time))
  expect_lt(max(p$valid$Time), min(p$test$Time))
})

test_that("duplicate column names are rejected and zero amounts are fine", {
  d <- fake_transactions(20)
  names(d)[3] <- "V1"
  expect_error(read_transactions(write_temp(d)), "Missing column|Duplicate column")
  expect_true(all(is.finite(add_features(fake_transactions(20))$log_amount)))
})

test_that("scaling uses the given rows only and survives a constant column", {
  d <- data.frame(a = c(1, 2, 3), b = c(5, 5, 5))
  s <- fit_scaler(d, c("a", "b"))
  expect_equal(apply_scaler(data.frame(a = 4, b = 5), s), data.frame(a = 1, b = 0))
})
