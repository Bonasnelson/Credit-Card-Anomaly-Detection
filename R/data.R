# Reading, checking, splitting and feature building. Nothing here is fitted on data.

v_names <- paste0("V", 1:28)

read_transactions <- function(path, require_class = TRUE) {
  if (!file.exists(path)) stop("File not found: ", path, call. = FALSE)
  d <- tryCatch(utils::read.csv(path, check.names = FALSE, na.strings = c("", "NA")),
                error = function(e) stop("Cannot read CSV: ", conditionMessage(e), call. = FALSE))
  wanted <- c("Time", v_names, "Amount", if (require_class) "Class")
  missing <- setdiff(wanted, names(d))
  if (length(missing)) stop("Missing column(s): ", paste(missing, collapse = ", "), call. = FALSE)
  if (anyDuplicated(names(d))) stop("Duplicate column names", call. = FALSE)
  if (nrow(d) == 0) stop("The file has no rows", call. = FALSE)
  d <- d[, c(wanted, if (!require_class && "Class" %in% names(d)) "Class"), drop = FALSE]
  for (col in setdiff(wanted, "Class")) {
    if (!is.numeric(d[[col]]) || !all(is.finite(d[[col]])))
      stop("Column ", col, " has blank or non-numeric values", call. = FALSE)
  }
  if (any(d$Amount < 0)) stop("Column Amount has negative values", call. = FALSE)
  if (any(d$Time < 0)) stop("Column Time has negative values", call. = FALSE)
  if (require_class && !all(d$Class %in% c(0, 1))) stop("Column Class must be 0 or 1", call. = FALSE)
  d
}

add_features <- function(d) {
  d$log_amount <- log1p(d$Amount)
  # Time counts seconds from the first transaction, so this is a 24-hour cycle, not clock time.
  angle <- 2 * pi * ((d$Time %/% 3600) %% 24) / 24
  d$hour_sin <- sin(angle)
  d$hour_cos <- cos(angle)
  d
}

feature_names <- function(hour = TRUE) c(v_names, "log_amount", if (hour) c("hour_sin", "hour_cos"))

# Split by time. Boundaries fall between seconds, so one second never sits in two parts.
split_by_time <- function(d, train = 0.6, valid = 0.2) {
  d <- d[order(d$Time), , drop = FALSE]
  n <- nrow(d)
  t1 <- d$Time[floor(n * train)]
  t2 <- d$Time[floor(n * (train + valid))]
  list(train = d[d$Time <= t1, , drop = FALSE],
       valid = d[d$Time > t1 & d$Time <= t2, , drop = FALSE],
       test = d[d$Time > t2, , drop = FALSE])
}
