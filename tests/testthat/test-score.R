skip_if(Sys.which("java") == "", "Java is needed for H2O")

test_that("scoring reproduces training scores and rejects bad input", {
  data <- fake_transactions()
  dir <- tempfile("models")
  r <- run_training(write_temp(data), dir, quick = TRUE, say = function(...) NULL)

  # Same rows as the input, duplicates kept, Class not needed.
  new <- data[c(1:5, 1:5), names(data) != "Class"]
  input <- write_temp(new)
  out <- tempfile(fileext = ".csv")
  score_file(input, out, dir)
  s <- read.csv(out)
  expect_equal(s$row, 1:10)
  expect_equal(s$score[1:5], s$score[6:10])

  one <- tempfile(fileext = ".csv")
  score_file(write_temp(new[1, ]), one, dir)
  expect_equal(read.csv(one)$score, s$score[1], tolerance = 1e-6)

  parts <- split_by_time(add_features(data[!duplicated(data), ]))
  again <- tempfile(fileext = ".csv")
  score_file(write_temp(parts$valid[, names(data)]), again, dir)
  expect_equal(read.csv(again)$score, r$valid$scores[[r$chosen]], tolerance = 1e-6)

  bad <- tempfile(fileext = ".csv")
  expect_error(score_file(write_temp(new[, -2]), bad, dir), "Missing column")
  expect_false(file.exists(bad))
  expect_error(score_file(input, input, dir), "overwrite the input")
})

test_that("every kind of saved network scores a file", {
  data <- fake_transactions(600)
  d <- add_features(data)
  features <- feature_names()
  scaler <- fit_scaler(d[d$Class == 0, ], features)
  dir <- tempfile("models")
  dir.create(dir)
  h2o_start()
  frame <- to_h2o(apply_scaler(d, scaler), features)
  ae <- fit_autoencoder(frame, frame, features, c(8, 4, 8), 2, 1, "ae")
  nets <- list(autoencoder = ae,
    pretrained = fit_classifier(frame, frame, features, c(8, 4, 8), 0, 2, 1, "pre", autoencoder = ae))
  saved <- lapply(nets, function(m) list(score = h2o_score(m, frame),
    file = basename(h2o::h2o.saveModel(m, path = normalizePath(dir), force = TRUE))))
  rm(frame)
  h2o_stop()
  for (kind in names(saved)) {
    saveRDS(list(type = kind, features = features, scaler = scaler, threshold = 0, h2o_file = saved[[kind]]$file),
            file.path(dir, "bundle.rds"))
    out <- tempfile(fileext = ".csv")
    score_file(write_temp(data), out, dir)
    expect_equal(read.csv(out)$score, saved[[kind]]$score, tolerance = 1e-6)
  }
})
