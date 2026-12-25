# The networks. H2O runs locally, is started by these scripts and stopped by them.

h2o_port <- function() as.integer(Sys.getenv("FRAUD_H2O_PORT", "54555"))

port_in_use <- function(port) {
  con <- tryCatch(suppressWarnings(socketConnection("127.0.0.1", port, open = "r+", timeout = 1)),
                  error = function(e) NULL)
  if (!is.null(con)) close(con)
  !is.null(con)
}

h2o_start <- function() {
  # h2o.init would silently attach to whatever already answers on the port.
  if (port_in_use(h2o_port()))
    stop("Port ", h2o_port(), " is in use. Stop that process or set FRAUD_H2O_PORT.", call. = FALSE)
  options(h2o.use.data.table = FALSE)
  invisible(utils::capture.output(suppressWarnings(suppressMessages(
    h2o::h2o.init(ip = "127.0.0.1", port = h2o_port(), bind_to_localhost = TRUE,
                  # A seeded script would otherwise get the same "random" cluster name every time.
                  name = paste0("fraud_", Sys.getpid()),
                  nthreads = -1, max_mem_size = "6g")))))
  h2o::h2o.no_progress()
}

h2o_stop <- function() {
  # Frames left for R to clean up at exit would try to reach the stopped cluster and print an error.
  gc()
  suppressMessages(h2o::h2o.shutdown(prompt = FALSE))
  for (i in 1:30) {
    if (!port_in_use(h2o_port())) break
    Sys.sleep(1)
  }
  invisible()
}

to_h2o <- function(d, features) {
  d <- d[, c(features, "Class"), drop = FALSE]
  d$Class <- factor(d$Class, levels = c(0, 1))
  h2o::as.h2o(d)
}

# Shared network settings. One pass over the data per scoring round, so early stopping counts epochs.
net_args <- function(features, hidden, epochs, rows, seed) {
  list(x = features, hidden = hidden, activation = "Tanh", epochs = epochs, seed = seed,
       reproducible = TRUE, standardize = FALSE, train_samples_per_iteration = rows, score_interval = 0,
       score_duty_cycle = 1, score_training_samples = 10000, score_validation_samples = 0,
       stopping_rounds = 5, stopping_tolerance = 1e-3)
}

# Trained on non-fraud rows only, so it uses the labels to choose rows (semi-supervised).
fit_autoencoder <- function(train_normal, valid_normal, features, hidden, epochs, seed, id) {
  do.call(h2o::h2o.deeplearning, c(net_args(features, hidden, epochs, h2o::h2o.nrow(train_normal), seed),
    list(training_frame = train_normal, validation_frame = valid_normal, autoencoder = TRUE,
         stopping_metric = "MSE", model_id = id)))
}

fit_classifier <- function(train, valid, features, hidden, l2, epochs, seed, id, autoencoder = NULL) {
  args <- c(net_args(features, hidden, epochs, h2o::h2o.nrow(train), seed),
    list(y = "Class", training_frame = train, validation_frame = valid, l2 = l2,
         stopping_metric = "AUCPR", model_id = id))
  if (!is.null(autoencoder)) args$pretrained_autoencoder <- autoencoder@model_id
  do.call(h2o::h2o.deeplearning, args)
}

# Reconstruction error for an autoencoder, fraud probability for a classifier.
h2o_score <- function(model, frame) {
  if (methods::is(model, "H2OAutoEncoderModel")) as.data.frame(h2o::h2o.anomaly(model, frame))[[1]]
  else as.data.frame(h2o::h2o.predict(model, frame))$p1
}
