# Plan: fraud detector
Spec: docs/specs/2026-12-24-fraud-detector.md

Phase 1: data and baselines
- [x] 1. `R/data.R`. Test: validation errors, duplicate removal, split order without overlap, hour features. Verify: `Rscript tests/testthat.R` passes.
- [x] 2. `R/metrics.R`. Test: hand-worked average precision with ties, budget recall, threshold. Verify: same.
- [x] 3. Logistic regression and amount rule; report with data checks, EDA and validation results. Verify: report renders.

Phase 2: networks
- [x] 4. `R/models.R`, `R/train.R`, `scripts/train.R`: autoencoder, supervised and pretrained networks over 3 architectures, early stopping on validation, 3 seeds. Test: quick end-to-end run on made-up data writes results for five models. Verify: tests, then validation results from the real data.

Phase 3: final evaluation
- [x] 5. Test-set results, threshold table, precision-recall curves, paired bootstrap against logistic regression.
- [x] 6. `scripts/score.R`. Test: row count preserved, bad inputs fail, saved model reproduces scores.
- [x] 7. Finished report, README.

## Review focus
- Scoring a file with rows that are exact duplicates -> every input row is scored; tested in task 6.
- Scoring a file with Time beyond two days -> hour wraps at 24; tested in task 1.
- Scoring a one-row file -> works; tested in task 6.
- Extra or reordered columns -> matched by name; tested in task 1.
- Tied scores at the threshold -> flag rule is `>=`, count reported; tested in task 2.

Done 2026-12-24: all tasks. Proof: `Rscript tests/testthat.R` exit 0; `scripts/train.R --final` exit 0 (2903 s); `scripts/report.R` rendered; `scripts/score.R` on the full dataset wrote 284,807 rows, and its flags on the test part match the report (62 caught, 170 false alarms); a file with missing columns exited 1 and wrote nothing; `renv::status()` consistent.
