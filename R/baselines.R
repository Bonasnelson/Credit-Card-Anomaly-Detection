# Baseline and input scaling. The amount-only rule is just the Amount column.

model_labels <- c(amount = "Amount only", logistic = "Logistic regression",
                  autoencoder = "Autoencoder error", supervised = "Neural network",
                  pretrained = "Pretrained network")

logistic_fit <- function(train, features) {
  fit <- suppressWarnings(stats::glm(Class ~ ., stats::binomial(), train[, c(features, "Class")]))
  # Keep the coefficients only: a saved glm object would carry the training rows with it.
  stats::coef(fit)
}

logistic_score <- function(coefficients, d) {
  x <- cbind(1, as.matrix(d[, names(coefficients)[-1], drop = FALSE]))
  unname(stats::plogis(drop(x %*% coefficients)))
}

# Inputs of all three networks are scaled here, with statistics from non-fraud training rows,
# because H2O would otherwise scale autoencoders and classifiers in different ways.
fit_scaler <- function(train_normal, features) {
  x <- as.matrix(train_normal[, features])
  sds <- apply(x, 2, stats::sd)
  sds[sds == 0] <- 1
  list(mean = colMeans(x), sd = sds)
}

apply_scaler <- function(d, scaler) {
  for (f in names(scaler$mean)) d[[f]] <- (d[[f]] - scaler$mean[[f]]) / scaler$sd[[f]]
  d
}
