# Trains the five models. Settings are chosen on the validation part only.
# The test part is scored only when final = TRUE.

settings <- function(quick) {
  if (quick) list(hidden = list(c(8, 4, 8)), l2 = 1e-4, epochs = 3, seeds = 1:2, reps = 50)
  else list(hidden = list(c(16, 4, 16), c(16, 8, 16), c(32, 16, 32)), l2 = c(1e-5, 1e-3),
            epochs = 40, seeds = 1:3, reps = 1000)
}

run_training <- function(data_path, out_dir, quick = FALSE, final = FALSE, budget = 0.005, say = message) {
  cfg <- settings(quick)
  raw <- read_transactions(data_path)
  d <- raw[!duplicated(raw), ]
  parts <- split_by_time(add_features(d))
  if (!final) parts$test <- NULL
  counts <- do.call(rbind, lapply(names(parts), function(p) data.frame(part = p, rows = nrow(parts[[p]]),
    frauds = sum(parts[[p]]$Class), from_hour = min(parts[[p]]$Time) / 3600, to_hour = max(parts[[p]]$Time) / 3600)))
  if (any(counts$frauds == 0) || any(counts$rows == 0)) stop("Every part of the split needs rows and frauds")
  checks <- list(rows = nrow(raw), duplicates = nrow(raw) - nrow(d), fraud_rows = sum(raw$Class),
                 md5 = unname(tools::md5sum(data_path)))
  tr <- parts$train
  va <- parts$valid
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

  say("Baselines")
  with_hour <- logistic_fit(tr, feature_names(TRUE))
  without_hour <- logistic_fit(tr, feature_names(FALSE))
  hour_ap <- c(with = average_precision(logistic_score(with_hour, va), va$Class),
               without = average_precision(logistic_score(without_hour, va), va$Class))
  use_hour <- unname(hour_ap["with"] >= hour_ap["without"])
  features <- feature_names(use_hour)
  coefs <- if (use_hour) with_hour else without_hour

  h2o_start()
  on.exit(h2o_stop())
  scaler <- fit_scaler(tr[tr$Class == 0, ], features)
  frames <- lapply(parts, function(p) to_h2o(apply_scaler(p, scaler), features))
  normal <- function(f) f[f$Class == "0", ]
  train_normal <- normal(frames$train)
  valid_normal <- normal(frames$valid)
  ap_valid <- function(model) average_precision(h2o_score(model, frames$valid), va$Class)

  tried <- list()
  best <- list()
  keep <- function(kind, model, hidden, l2) {
    ap <- ap_valid(model)
    tried[[length(tried) + 1]] <<- data.frame(model = kind, hidden = paste(hidden, collapse = "-"),
      l2 = l2, epochs = utils::tail(model@model$scoring_history$epochs, 1), valid_ap = ap)
    if (is.null(best[[kind]]) || ap > best[[kind]]$ap)
      best[[kind]] <<- list(model = model, ap = ap, hidden = hidden, l2 = l2)
  }
  for (hidden in cfg$hidden) {
    size <- paste(hidden, collapse = "_")
    say("Networks with layers ", size)
    ae <- fit_autoencoder(train_normal, valid_normal, features, hidden, cfg$epochs, 1, paste0("ae_", size))
    keep("autoencoder", ae, hidden, NA)
    for (l2 in cfg$l2) {
      id <- paste0(size, "_", format(l2, scientific = TRUE))
      keep("supervised", fit_classifier(frames$train, frames$valid, features, hidden, l2,
        cfg$epochs, 1, paste0("nn_", id)), hidden, l2)
      keep("pretrained", fit_classifier(frames$train, frames$valid, features, hidden, l2,
        cfg$epochs, 1, paste0("pre_", id), autoencoder = ae), hidden, l2)
    }
  }

  # Repeat the chosen settings with other seeds to see how much results move by chance.
  say("Seed repeats")
  score_parts <- function(model) lapply(frames, function(f) h2o_score(model, f))
  by_seed <- list()
  seed_row <- function(kind, seed, scores) {
    y <- parts$test$Class
    data.frame(model = kind, seed = seed,
      valid_ap = average_precision(scores$valid, va$Class),
      valid_recall = recall_at_budget(scores$valid, va$Class, budget),
      test_ap = if (final) average_precision(scores$test, y) else NA,
      test_recall = if (final) recall_at_budget(scores$test, y, budget) else NA)
  }
  scores <- list(
    amount = lapply(parts, function(p) p$Amount),
    logistic = lapply(parts, function(p) logistic_score(coefs, p)))
  for (kind in c("autoencoder", "supervised", "pretrained")) {
    scores[[kind]] <- score_parts(best[[kind]]$model)
    by_seed[[length(by_seed) + 1]] <- seed_row(kind, 1, scores[[kind]])
    for (seed in cfg$seeds[-1]) {
      b <- best[[kind]]
      ae <- if (kind != "supervised") fit_autoencoder(train_normal, valid_normal, features, b$hidden,
        cfg$epochs, seed, paste0("ae_", kind, "_s", seed))
      model <- if (kind == "autoencoder") ae else fit_classifier(frames$train, frames$valid, features,
        b$hidden, b$l2, cfg$epochs, seed, paste0(kind, "_s", seed), autoencoder = ae)
      by_seed[[length(by_seed) + 1]] <- seed_row(kind, seed, score_parts(model))
    }
  }

  say("Evaluation")
  thresholds <- vapply(scores, function(s) budget_threshold(s$valid, budget), numeric(1))
  valid_ap <- vapply(scores, function(s) average_precision(s$valid, va$Class), numeric(1))
  chosen <- names(which.max(valid_ap))
  # Fixed in advance. The main question is the pretrained network against logistic regression.
  pairs <- c(lapply(setdiff(names(scores), "logistic"), c, "logistic"), list(c("pretrained", "supervised")))
  evaluate <- function(part) {
    y <- parts[[part]]$Class
    s <- lapply(scores, `[[`, part)
    list(y = y, scores = s,
         bootstrap = bootstrap_compare(s, y, pairs, budget, cfg$reps),
         at_threshold = do.call(rbind, lapply(names(s), function(m)
           cbind(model = m, at_threshold(s[[m]], y, thresholds[[m]])))))
  }

  bundle <- list(type = chosen, features = features, scaler = scaler, threshold = thresholds[[chosen]], budget = budget)
  if (chosen == "logistic") bundle$coefficients <- coefs
  if (chosen %in% names(best))
    bundle$h2o_file <- basename(h2o::h2o.saveModel(best[[chosen]]$model, path = normalizePath(out_dir), force = TRUE))
  saveRDS(bundle, file.path(out_dir, "bundle.rds"))

  results <- list(checks = checks, counts = counts, budget = budget, hour_ap = hour_ap,
    use_hour = use_hour, chosen = chosen, thresholds = thresholds, tried = do.call(rbind, tried),
    by_seed = do.call(rbind, by_seed), valid = evaluate("valid"), test = if (final) evaluate("test"),
    versions = c(R = R.version.string, h2o = as.character(utils::packageVersion("h2o"))), quick = quick)
  saveRDS(results, file.path(out_dir, "results.rds"))
  rm(frames, train_normal, valid_normal)
  invisible(results)
}
