# Decisions

## 1. Split by time (2026-12-24)
First 60% of rows train, next 20% validation, last 20% test, after removing exact duplicates. Matches real use. Rejected: random stratified split, which mixes past and future. The test part is scored only in the final run.

## 2. Alert threshold from a review budget (2026-12-24)
Set on validation so that the riskiest 0.5% are flagged, then frozen. Rejected: cost-based (the data has no costs) and best F1 (no business meaning).

## 3. H2O for the networks (2026-12-24)
H2O 3.44.0.3 on R 4.6.2 and Java 17, as the brief asks. A pretrained classifier must have the same hidden layers as its autoencoder, so both supervised variants are tuned over the same architectures.

## 4. Scaling done in R (2026-12-24)
H2O scales autoencoder and classifier inputs differently, which would make the pretrained weights meaningless. All three networks get inputs centred on the mean and divided by the range of non-fraud training rows, with H2O's own scaling off. Dividing by the standard deviation was tried first and rejected on validation: it gives every principal component the same spread, the autoencoder then learned almost nothing (AUPRC 0.03, score correlated 0.998 with plain distance from the mean), and pretraining had no effect. With the range, autoencoder AUPRC rose to 0.10 and the classifiers stayed at 0.77.

## 5. Training recipe (2026-12-24)
Layouts 16-4-16, 16-8-16, 32-16-32 (64-32-64 was dropped: 32 middle units for 31 to 33 inputs is no bottleneck); tanh; L2 1e-5 or 1e-3 for classifiers; at most 40 epochs with early stopping (autoencoder on non-fraud validation MSE, classifiers on validation AUPRC); reproducible mode; no resampling or class weights. Logistic regression is `stats::glm`. Choosing the autoencoder layout by validation AUPRC uses fraud labels, so it is not purely unsupervised.

## 6. Comparisons fixed before the test run (2026-12-24)
Main: pretrained network against logistic regression on recall at budget. Also: pretrained against supervised, and each model against logistic regression. Seed 1 is the model; seeds 2 and 3 only show spread. The score command uses the model with the best validation AUPRC.

## 7. Report is Markdown built with knitr (2026-12-24)
GitHub shows it directly and no pandoc is needed. `markdown` also writes a local HTML copy.

## 8. H2O security (2026-12-24)
H2O has an open unauthenticated REST vulnerability (CVE-2025-6544). H2O is bound to localhost, runs only during a command, and the scripts refuse to use an instance they did not start.
