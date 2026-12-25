# Scores a CSV with a saved model. Model files are trusted local files: never load ones from elsewhere.

score_file <- function(input, output, model_dir = "models") {
  if (normalizePath(input, mustWork = FALSE) == normalizePath(output, mustWork = FALSE))
    stop("Output must not overwrite the input", call. = FALSE)
  bundle_path <- file.path(model_dir, "bundle.rds")
  if (!file.exists(bundle_path)) stop("No saved model. Run scripts/train.R first.", call. = FALSE)
  bundle <- readRDS(bundle_path)
  d <- add_features(read_transactions(input, require_class = FALSE))
  score <- if (bundle$type == "amount") {
    d$Amount
  } else if (bundle$type == "logistic") {
    logistic_score(bundle$coefficients, d)
  } else {
    h2o_start()
    on.exit(h2o_stop())
    model <- h2o::h2o.loadModel(normalizePath(file.path(model_dir, bundle$h2o_file)))
    frame <- h2o::as.h2o(apply_scaler(d, bundle$scaler)[, bundle$features])
    values <- h2o_score(model, frame)
    rm(frame)
    values
  }
  out <- data.frame(row = seq_len(nrow(d)), score = score, flag = as.integer(score >= bundle$threshold))
  utils::write.csv(out, output, row.names = FALSE)
  invisible(out)
}
