Status: scope approved 2026-12-24. Next: build.

# Credit card anomaly detection with autoencoders

## Problem and audience
Flag likely fraud when about 0.17% of transactions are fraudulent. A portfolio project: recruiters and peers read it on GitHub. It must show honest evaluation and clean, tested R code.

## Success measures
- Main: share of frauds caught when analysts review the riskiest 0.5% of test transactions.
- Also: area under the precision-recall curve (AUPRC). Both with 95% bootstrap intervals.
- The question answered: do an autoencoder, or a network pretrained from it, beat logistic regression? "No" is an acceptable result. No target figure is set in advance.

## Scope
MVP: data checks, EDA, hour-of-day variable; five models on one time split (amount-only rule, logistic regression, autoencoder reconstruction error, supervised network, the same network pretrained from the autoencoder); precision-recall curves and a threshold table; one command to train and one to score a CSV; saved models, tests, HTML report with short business and method background.
Later: scoring API, dashboard, cost-based threshold, random-split comparison.
Not built: deployment, real-time scoring, scoring other sources of data (V1 to V28 are anonymised components).

## Data
Kaggle `mlg-ulb/creditcardfraud`, version 3, Open Database License (contents: Database Contents License). Two days of European card transactions, September 2013. Not committed to Git.
Checked 2026-12-24: 284,807 rows, 31 columns, no missing values, 492 frauds, 1,081 exact duplicates (19 fraud), `Time` never decreases and counts seconds since the first transaction, 0 to 172,792.

## Risks and limits
| Risk or assumption | Handling |
|---|---|
| Few frauds: 57 in validation, 74 in test | Intervals on every headline number; repeated seeds for the networks |
| Test covers only the last 8 hours of the second day | State it; drop the hour variable if it hurts on validation |
| V1 to V28 were computed by the publisher, probably on all rows | Cannot be fixed; stated as a limit |
| H2O CRAN release is from January 2024 | Tested on R 4.6.2 and Java 17: training, pretraining, save and reload give identical scores |
