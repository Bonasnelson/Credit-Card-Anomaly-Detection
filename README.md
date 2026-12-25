# Credit card anomaly detection with autoencoders (R and H2O)

Can an autoencoder, or a neural network pretrained from one, find card fraud better than logistic regression? This project tests that on 284,807 real card payments, of which 0.17% are fraud, using a split by time so that models are always judged on payments made after the ones they learned from.

## Results

On the last 56,746 payments (74 frauds), which were not used to choose anything, with analysts reviewing the riskiest 0.5%:

| Model | AUPRC (95% interval) | Frauds caught in the reviews (95% interval) |
|---|---|---|
| Amount only | 0.001 | 1.4% |
| Logistic regression (baseline) | 0.696 (0.590 to 0.797) | 83.8% (74.1% to 91.4%) |
| Autoencoder error | 0.187 (0.127 to 0.270) | 60.8% (48.4% to 70.0%) |
| Neural network | 0.782 (0.686 to 0.870) | 83.8% (75.0% to 91.9%) |
| Pretrained network | 0.776 (0.680 to 0.868) | 82.4% (73.1% to 90.9%) |

- Pretraining from an autoencoder did not help: the pretrained network is no different from the same network without it.
- Within the review budget, neither network catches more fraud than logistic regression. Both rank better over all review sizes (higher AUPRC).
- The autoencoder on its own is clearly worse than logistic regression.

Method, thresholds, confusion matrix and limits are in [the report](report/report.md).

## Setup

You need R 4.6 and Java 17 (H2O 3.44 runs on Java). Run all commands from the project folder.

```sh
Rscript -e "renv::restore()"
```

Download `creditcard.csv` from [Kaggle: Credit Card Fraud Detection](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud) into `data/`. The file used here has MD5 `e90efcb83d69faf99fcab8b0255024de`. It is not part of this repository.

On Windows, if `Rscript` is not found, use its full path, for example `"C:\Program Files\R\R-4.6.2\bin\Rscript.exe"`.

## Use

```sh
Rscript scripts/train.R                         # train, choose settings on validation
Rscript scripts/train.R --final                 # also evaluate on the test part
Rscript scripts/report.R                        # write report/report.md and report.html
Rscript scripts/score.R input.csv output.csv    # score new payments with the saved model
Rscript tests/testthat.R                        # tests (made-up data only)
```

`train.R` saves the models to `models/`. It takes a long time, because the networks train on one thread so that runs repeat.

`score.R` needs the columns `Time`, `V1` to `V28` and `Amount` (`Class` is optional and ignored). It writes one line per input row: `row`, `score` and `flag`. `flag` is 1 when the score reaches the threshold set on validation data. Because `V1` to `V28` are components computed by the data's publisher, only files prepared the same way as this dataset can be scored.

## Layout

| Path | Content |
|---|---|
| `R/data.R` | Reading and checking files, features, split by time |
| `R/metrics.R` | Average precision, recall at a review budget, bootstrap intervals |
| `R/baselines.R` | Logistic regression and input scaling |
| `R/models.R` | H2O autoencoder, supervised and pretrained networks |
| `R/train.R`, `R/score.R` | The training and scoring runs |
| `report/` | Report source and output |
| `docs/` | Scope, decisions, specification and plan |

## Security notes

- The H2O version on CRAN has an open vulnerability in its web interface that allows file reading and code execution without a password ([CVE-2025-6544](https://advisories.gitlab.com/pypi/h2o/CVE-2025-6544/)). These scripts bind H2O to `127.0.0.1`, stop it when they finish, and refuse to attach to an instance they did not start. Do not expose its port to a network.
- Saved model files are trusted local files. Do not load models you got from someone else.

## Data and credit

Data: Machine Learning Group, Université Libre de Bruxelles, [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/), contents under the [Database Contents License](https://opendatacommons.org/licenses/dbcl/1-0/). The authors ask that work using it cite: A. Dal Pozzolo, O. Caelen, R. A. Johnson and G. Bontempi, "Calibrating Probability with Undersampling for Unbalanced Classification", IEEE Symposium on Computational Intelligence and Data Mining, 2015.
