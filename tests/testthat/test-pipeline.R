skip_if(Sys.which("java") == "", "Java is needed for H2O")

test_that("validation-only training, the default, never scores the test part", {
  r <- run_training(write_temp(fake_transactions()), tempfile(), quick = TRUE, say = function(...) NULL)
  expect_null(r$test)
  expect_equal(r$counts$part, c("train", "valid"))
  expect_true(all(is.na(r$by_seed$test_ap)))
})

test_that("final training evaluates all five models", {
  r <- run_training(write_temp(fake_transactions()), tempfile(), quick = TRUE, final = TRUE, say = function(...) NULL)
  expect_setequal(unique(r$test$bootstrap$intervals$model), names(model_labels))
  expect_false(anyNA(r$by_seed$test_ap))
  # The networks find the planted signal far better than chance (about 0.04).
  expect_true(all(r$by_seed$valid_ap > 0.3))
})
