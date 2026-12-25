# Fraud detector
Goal: show readers how well autoencoder-based methods find card fraud compared with simple baselines, with reusable train and score commands.
Non-goals: deployment, API, dashboard, other data sources.
Approach: R modules plus two scripts and one R Markdown report. Rejected: a single notebook, which cannot be tested or reused.
Files and interfaces:
- `R/data.R`: read and validate a CSV (columns Time, V1..V28, Amount, Class optional for scoring), drop exact duplicates, split by row order, add `log_amount`, `hour_sin`, `hour_cos`.
- `R/metrics.R`: average precision, top-budget recall and precision, threshold from budget, bootstrap intervals.
- `R/baselines.R`: logistic regression and input scaling. `R/models.R`: autoencoder (non-fraud training rows only), supervised and pretrained networks; H2O start, save, load, score.
- `R/train.R`: `run_training(data_path, out_dir, quick, final = FALSE)`; selects settings by validation AUPRC, freezes thresholds, and scores test only when `final` is TRUE; writes models and `results.rds` to `out_dir`.
- `scripts/train.R`, `scripts/score.R <input.csv> <output.csv>` (row, score, flag, using the model with the best validation AUPRC).
Risks: leakage (no statistic fitted on validation or test; the autoencoder's scaling comes from non-fraud training rows); saved models are trusted local files, never load ones from elsewhere; H2O listens on 127.0.0.1 only and is shut down after use.
Assumptions (my call): model selection by validation AUPRC; three seeds for the final networks; raw `Time` and `Amount` are not inputs, `log_amount` is.
Acceptance criteria:
- [x] `Rscript scripts/train.R` on the dataset writes models and results for all five models.
- [x] `Rscript scripts/score.R` on a CSV writes one row per input row, with or without Class.
- [x] Missing column, empty file, text or blank in a number column, or negative Amount: clear error, non-zero exit, no output file.
- [x] The report (`Rscript scripts/report.R`) renders from a clean session and states split, baseline, intervals and limits.
- [x] Tests pass.
