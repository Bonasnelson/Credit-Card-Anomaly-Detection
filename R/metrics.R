# y is 0/1, score is higher for more suspicious.

# Average precision (area under the precision-recall curve, step version). Ties count as one step.
average_precision <- function(score, y) {
  o <- order(score, decreasing = TRUE)
  score <- score[o]
  tp <- cumsum(y[o])
  end <- c(score[-1] != score[-length(score)], TRUE)
  sum(diff(c(0, tp[end])) * tp[end] / which(end)) / sum(y)
}

budget_size <- function(n, budget) max(1, ceiling(n * budget))

budget_threshold <- function(score, budget) sort(score, decreasing = TRUE)[budget_size(length(score), budget)]

# Share of frauds caught when exactly the riskiest `budget` share is reviewed.
# Rows tied at the cut are counted as if picked at random.
recall_at_budget <- function(score, y, budget = 0.005) {
  k <- budget_size(length(score), budget)
  cut <- budget_threshold(score, budget)
  above <- score > cut
  tied <- score == cut
  (sum(y[above]) + (k - sum(above)) * mean(y[tied])) / sum(y)
}

at_threshold <- function(score, y, threshold) {
  flag <- score >= threshold
  tp <- sum(flag & y == 1)
  data.frame(flagged = sum(flag), flagged_share = mean(flag), caught = tp,
             false_alarms = sum(flag) - tp,
             precision = if (any(flag)) tp / sum(flag) else 0, recall = tp / sum(y))
}

# Bootstrap over rows, the same resamples for every model, so differences are paired.
# `pairs` lists c(model, reference) comparisons. All intervals are 95%.
bootstrap_compare <- function(scores, y, pairs, budget = 0.005, reps = 1000, seed = 1) {
  set.seed(seed)
  n <- length(y)
  metrics <- list(ap = average_precision, recall = function(s, y) recall_at_budget(s, y, budget))
  draws <- array(NA_real_, c(reps, length(scores), 2), list(NULL, names(scores), names(metrics)))
  for (r in seq_len(reps)) {
    i <- sample.int(n, n, replace = TRUE)
    if (sum(y[i]) == 0) next
    for (m in names(scores)) for (k in names(metrics)) draws[r, m, k] <- metrics[[k]](scores[[m]][i], y[i])
  }
  q <- function(v) stats::quantile(v, c(0.025, 0.975), na.rm = TRUE, names = FALSE)
  row <- function(model, metric, value, range, ...)
    data.frame(model = model, ..., metric = metric, value = value, low = range[1], high = range[2])
  value <- function(m, k) metrics[[k]](scores[[m]], y)
  list(
    intervals = do.call(rbind, lapply(names(scores), function(m)
      do.call(rbind, lapply(names(metrics), function(k) row(m, k, value(m, k), q(draws[, m, k])))))),
    differences = do.call(rbind, lapply(pairs, function(p)
      do.call(rbind, lapply(names(metrics), function(k)
        row(p[1], k, value(p[1], k) - value(p[2], k), q(draws[, p[1], k] - draws[, p[2], k]),
            reference = p[2]))))))
}
