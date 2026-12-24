for (f in list.files(file.path("..", "..", "R"), full.names = TRUE)) source(f)

# Made-up transactions with a visible fraud signal. No real data is used in tests.
fake_transactions <- function(n = 3000, seed = 1) {
  set.seed(seed)
  d <- as.data.frame(matrix(rnorm(n * 28), n, dimnames = list(NULL, v_names)))
  d$Time <- sort(sample(0:172000, n, replace = TRUE))
  d$Amount <- round(rexp(n, 1 / 80), 2)
  d$Amount[seq_len(min(5, n))] <- 0
  d$Class <- rbinom(n, 1, 0.04)
  d[d$Class == 1, c("V1", "V2", "V3")] <- d[d$Class == 1, c("V1", "V2", "V3")] + 3
  d[, c("Time", v_names, "Amount", "Class")]
}

write_temp <- function(d) {
  path <- tempfile(fileext = ".csv")
  write.csv(d, path, row.names = FALSE)
  path
}
