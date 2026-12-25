# Finding card fraud with autoencoders in R



## Answer

Question: does a network pretrained from an autoencoder catch more fraud than logistic regression when analysts can review the riskiest 0.5% of transactions? Measured on the last part of the data, which was not used for any choice:

- Pretrained network against logistic regression: **no difference shown** (difference in recall -0.014, 95% interval -0.043 to +0.027).
- Pretrained network against neural network: **no difference shown** (difference in recall -0.014, 95% interval -0.048 to +0.000).
- Autoencoder error against logistic regression: **worse** (difference in recall -0.230, 95% interval -0.341 to -0.145).

The secondary measure, AUPRC, covers all review sizes, not only the budget:

- Pretrained network against logistic regression: **better** (difference in AUPRC +0.080, 95% interval +0.029 to +0.140).
- Neural network against logistic regression: **better** (difference in AUPRC +0.085, 95% interval +0.034 to +0.148).
- Pretrained network against neural network: **no difference shown** (difference in AUPRC -0.005, 95% interval -0.024 to +0.007).

The model chosen on validation data was **neural network**. On the test part it caught 83.8% of frauds within the budget (95% interval 75.0% to 91.9%).

## The problem

Card fraud is rare and costly. A bank cannot check every payment by hand, so a model ranks payments and analysts review the riskiest ones. Accuracy is useless here: calling every payment genuine is right more than 99.8% of the time and catches nothing. This report therefore measures:

- **Recall at budget:** the share of all frauds found among the riskiest 0.5% of payments.
- **AUPRC** (area under the precision-recall curve): how well the ranking does across all review sizes. A random ranking scores about the fraud rate.
- **Precision:** the share of reviewed payments that really are fraud.

## Data

[Credit Card Fraud Detection](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud), version 3, by the Machine Learning Group of Université Libre de Bruxelles, under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/). It holds two days of payments by European cardholders in September 2013. `V1` to `V28` are principal components that hide the original fields. `Time` is the number of seconds since the first payment in the file.


|Check                        |   Value|
|:----------------------------|-------:|
|Rows                         | 284,807|
|Columns                      |      31|
|Missing values               |       0|
|Frauds                       |     492|
|Exact duplicate rows removed |   1,081|
|Frauds after removal         |     473|

File checksum (MD5): e90efcb83d69faf99fcab8b0255024de.

### Split by time

The first 60% of payments train the models, the next 20% are for choosing settings (validation), and the last 20% are the test. A real system is always used on payments made after the ones it learned from, so a random split would flatter it.


|Part       |    Rows| Frauds| Fraud rate| Hours since start|
|:----------|-------:|------:|----------:|-----------------:|
|Training   | 170,235|    342|     0.201%|       0.0 to 33.4|
|Validation |  56,745|     57|     0.100%|      33.4 to 40.3|
|Test       |  56,746|     74|     0.130%|      40.3 to 48.0|

## What the training data shows

Everything in this section uses the training part only, so nothing about the later payments influences a choice.


|Amount  | 25th percentile| Median| 75th percentile| 99th percentile|
|:-------|---------------:|------:|---------------:|---------------:|
|Genuine |            5.49|  21.95|           76.83|         1007.82|
|Fraud   |            1.00|  11.39|          103.38|         1298.75|

Amounts are very uneven (skewness 15.8), so the models use `log(1 + Amount)` (skewness 0.2).

<div class="figure">
<img src="figures/amount-plot-1.png" alt="Density of log amount for genuine and fraud payments"  />
<p class="caption">plot of chunk amount-plot</p>
</div>

<div class="figure">
<img src="figures/hour-plot-1.png" alt="Fraud rate by hour of the 24-hour cycle"  />
<p class="caption">plot of chunk hour-plot</p>
</div>

<div class="figure">
<img src="figures/separation-1.png" alt="Features whose averages differ most between fraud and genuine payments"  />
<p class="caption">plot of chunk separation</p>
</div>

## Methods

A **neural network** passes the inputs through layers of weighted sums and simple curves, and adjusts the weights to reduce its error. An **autoencoder** is a network trained to output its own input through a narrow middle layer. Here it learns from genuine payments only, so a payment it rebuilds badly is unusual; the error (mean squared error) is its fraud score. **Transfer learning** here means starting a fraud classifier from the autoencoder's weights instead of random ones.

| Model | What it learns from |
|---|---|
| Amount only | Nothing: larger payments rank higher |
| Logistic regression | Labelled training payments; the baseline to beat |
| Autoencoder error | Genuine training payments only |
| Neural network | Labelled training payments |
| Pretrained network | Autoencoder weights, then labelled training payments |

Networks use H2O with `tanh` layers and stop early when validation results stop improving. Three layouts are tried (16-4-16, 16-8-16 and 32-16-32) and, for the classifiers, two L2 penalties. Inputs are centred and divided by the range seen in genuine training payments. Dividing by the standard deviation was tried first and dropped after validation: it gives every component the same spread, which left the autoencoder nothing to compress (validation AUPRC about 0.03). No resampling or class weights are used in any model.




## Test results

The budget is 284 of 56,746 test payments. With 74 frauds among them, precision at the budget cannot exceed 26.1% even for a perfect model. Ranges are 95% bootstrap intervals.


|Model               |                  AUPRC|       Recall at budget|
|:-------------------|----------------------:|----------------------:|
|Amount only         | 0.001 (0.001 to 0.003)| 0.014 (0.000 to 0.047)|
|Logistic regression | 0.696 (0.590 to 0.797)| 0.838 (0.741 to 0.914)|
|Autoencoder error   | 0.187 (0.127 to 0.270)| 0.608 (0.484 to 0.700)|
|Neural network      | 0.782 (0.686 to 0.870)| 0.838 (0.750 to 0.919)|
|Pretrained network  | 0.776 (0.680 to 0.868)| 0.824 (0.731 to 0.909)|

<div class="figure">
<img src="figures/pr-curves-1.png" alt="Precision-recall curves of the five models on the test part"  />
<p class="caption">plot of chunk pr-curves</p>
</div>

### Paired differences

Each row is the first model minus the second, on the same resampled payments.


|Comparison                                   |Metric           |                Difference|Verdict             |
|:--------------------------------------------|:----------------|-------------------------:|:-------------------|
|Amount only minus logistic regression        |AUPRC            | -0.695 (-0.796 to -0.589)|worse               |
|Amount only minus logistic regression        |Recall at budget | -0.824 (-0.908 to -0.725)|worse               |
|Autoencoder error minus logistic regression  |AUPRC            | -0.509 (-0.574 to -0.428)|worse               |
|Autoencoder error minus logistic regression  |Recall at budget | -0.230 (-0.341 to -0.145)|worse               |
|Neural network minus logistic regression     |AUPRC            | +0.085 (+0.034 to +0.148)|better              |
|Neural network minus logistic regression     |Recall at budget | +0.000 (-0.034 to +0.054)|no difference shown |
|Pretrained network minus logistic regression |AUPRC            | +0.080 (+0.029 to +0.140)|better              |
|Pretrained network minus logistic regression |Recall at budget | -0.014 (-0.043 to +0.027)|no difference shown |
|Pretrained network minus neural network      |AUPRC            | -0.005 (-0.024 to +0.007)|no difference shown |
|Pretrained network minus neural network      |Recall at budget | -0.014 (-0.048 to +0.000)|no difference shown |

### Using a fixed alert threshold

A live system cannot wait to rank a whole period, so it uses a fixed score threshold. Each threshold below was set on the validation part to flag the riskiest share shown, then applied unchanged to the test part. The share actually flagged can differ.


|Model               |Target | Flagged| Caught| False alarms| Precision| Recall|
|:-------------------|:------|-------:|------:|------------:|---------:|------:|
|Neural network      |0.1%   |   0.13%|     56|           15|     78.9%|  75.7%|
|Neural network      |0.5%   |   0.41%|     62|          170|     26.7%|  83.8%|
|Neural network      |1.0%   |   0.79%|     62|          387|     13.8%|  83.8%|
|Neural network      |2.0%   |   1.65%|     63|          873|      6.7%|  85.1%|
|Logistic regression |0.1%   |   0.11%|     47|           17|     73.4%|  63.5%|
|Logistic regression |0.5%   |   0.49%|     62|          218|     22.1%|  83.8%|
|Logistic regression |1.0%   |   0.92%|     63|          461|     12.0%|  85.1%|
|Logistic regression |2.0%   |   1.99%|     64|         1063|      5.7%|  86.5%|

All five models at the 0.5% validation threshold:


|Model               | Flagged| Caught| False alarms| Precision| Recall|
|:-------------------|-------:|------:|------------:|---------:|------:|
|Amount only         |   0.32%|      0|          181|      0.0%|   0.0%|
|Logistic regression |   0.49%|     62|          218|     22.1%|  83.8%|
|Autoencoder error   |   0.38%|     40|          177|     18.4%|  54.1%|
|Neural network      |   0.41%|     62|          170|     26.7%|  83.8%|
|Pretrained network  |   0.42%|     61|          176|     25.7%|  82.4%|

Confusion matrix for the chosen model at that threshold:


|            | Genuine| Fraud|
|:-----------|-------:|-----:|
|Not flagged |  56,502|    12|
|Flagged     |     170|    62|


## Validation results

These numbers were used to choose settings, so they are optimistic. They are shown to make the choices visible.


|Model               |                  AUPRC|       Recall at budget|
|:-------------------|----------------------:|----------------------:|
|Amount only         | 0.002 (0.001 to 0.004)| 0.018 (0.000 to 0.056)|
|Logistic regression | 0.617 (0.480 to 0.751)| 0.825 (0.722 to 0.921)|
|Autoencoder error   | 0.097 (0.063 to 0.148)| 0.544 (0.415 to 0.672)|
|Neural network      | 0.774 (0.667 to 0.875)| 0.807 (0.712 to 0.909)|
|Pretrained network  | 0.771 (0.662 to 0.873)| 0.825 (0.731 to 0.923)|

The hour-of-cycle variable was dropped: logistic regression scored 0.601 AUPRC with it and 0.617 without.

### Settings tried


|Model              |Layers   | L2 penalty| Epochs kept| Validation AUPRC|
|:------------------|:--------|----------:|-----------:|----------------:|
|Autoencoder error  |16-4-16  |       none|          10|            0.096|
|Neural network     |16-4-16  |      1e-05|          21|            0.767|
|Pretrained network |16-4-16  |      1e-05|          21|            0.767|
|Neural network     |16-4-16  |      1e-03|          10|            0.757|
|Pretrained network |16-4-16  |      1e-03|          10|            0.757|
|Autoencoder error  |16-8-16  |       none|          10|            0.097|
|Neural network     |16-8-16  |      1e-05|          19|            0.769|
|Pretrained network |16-8-16  |      1e-05|          19|            0.769|
|Neural network     |16-8-16  |      1e-03|          10|            0.759|
|Pretrained network |16-8-16  |      1e-03|          10|            0.758|
|Autoencoder error  |32-16-32 |       none|          34|            0.038|
|Neural network     |32-16-32 |      1e-05|          10|            0.774|
|Pretrained network |32-16-32 |      1e-05|          19|            0.771|
|Neural network     |32-16-32 |      1e-03|          10|            0.759|
|Pretrained network |32-16-32 |      1e-03|          10|            0.758|

### Effect of the random seed

Each network's chosen settings were trained with three seeds. The first seed is the model used everywhere else in this report; the others only show how much chance moves the result.


|Model              | Seed| Validation AUPRC| Validation recall| Test AUPRC| Test recall|
|:------------------|----:|----------------:|-----------------:|----------:|-----------:|
|Autoencoder error  |    1|            0.097|             0.544|      0.187|       0.608|
|Autoencoder error  |    2|            0.098|             0.561|      0.203|       0.608|
|Autoencoder error  |    3|            0.088|             0.561|      0.182|       0.568|
|Neural network     |    1|            0.774|             0.807|      0.782|       0.838|
|Neural network     |    2|            0.772|             0.825|      0.778|       0.838|
|Neural network     |    3|            0.771|             0.825|      0.775|       0.838|
|Pretrained network |    1|            0.771|             0.825|      0.776|       0.824|
|Pretrained network |    2|            0.775|             0.825|      0.778|       0.824|
|Pretrained network |    3|            0.770|             0.807|      0.778|       0.824|

Software: R version 4.6.2 (2026-10-29 ucrt), H2O 3.44.0.3.

## Limits

- Two days of data from 2013. Nothing here shows how a model holds up over months.
- `V1` to `V28` were computed by the data's publisher, probably from all rows including the later ones. That cannot be undone here.
- There are few frauds, so the intervals are wide. They come from resampling test rows one at a time; they do not cover training randomness, and real frauds arrive in bursts, so the true uncertainty is larger.
- The test part covers only the last hours of the second day.
- The model scores only files built the same way as this dataset, with `Time` counted from a comparable starting point.
