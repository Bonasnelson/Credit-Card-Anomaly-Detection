# Plan: fraud detector
Spec: docs/specs/2026-12-24-fraud-detector.md

Phase 1: data and baselines
- [x] 1. `R/data.R`. Test: validation errors, duplicate removal, split order without overlap, hour features. Verify: `Rscript tests/testthat.R` passes.
- [x] 2. `R/metrics.R`. Test: hand-worked average precision with ties, budget recall, threshold. Verify: same.
- [x] 3. Logistic regression and amount rule; report with data checks, EDA and validation results. Verify: report renders.

Phase 2: networks
- [ ] 4. `R/models.R`, `R/train.R`, `scripts/train.R`: autoencoder, supervised and pretrained networks over 3 architectures, early stopping on validation, 3 seeds. Test: quick end-to-end run on made-up data writes results for five models. Verify: tests, then validation results from the real data.

Phase 3: final evaluation
- [ ] 5. Test-set results, threshold table, precision-recall curves, paired bootstrap against logistic regression.
- [ ] 6. `scripts/score.R`. Test: row count preserved, bad inputs fail, saved model reproduces scores.
- [ ] 7. Finished report, README.

## Review focus
- Scoring a file with rows that are exact duplicates -> every input row is scored; tested in task 6.
- Scoring a file with Time beyond two days -> hour wraps at 24; tested in task 1.
- Scoring a one-row file -> works; tested in task 6.
- Extra or reordered columns -> matched by name; tested in task 1.
- Tied scores at the threshold -> flag rule is `>=`, count reported; tested in task 2.

Progress 2026-12-24: tasks 1 to 3 committed and pushed (67d4752). Task 4 code is written and its tests pass; next is the real validation run, then tasks 5 to 7.

State note: task 4 validation run done. Input scaling changed to range scaling (decision 4) and layouts to 16-4-16, 16-8-16, 32-16-32. Next: rerun tests, commit and push phase 2 code, run `scripts/train.R --final` once (about an hour), `scripts/report.R`, check scoring on a CSV, add headline results to README, commit and push phase 3, update the vault note. Open: the h2o exit hook prints a harmless error after shutdown; silence it.
