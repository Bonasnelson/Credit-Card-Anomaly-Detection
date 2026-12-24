# Finding card fraud with autoencoders in R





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

Networks use H2O with `tanh` layers and stop early when validation results stop improving. Three layouts are tried (16-8-16, 32-16-32 and 64-32-64) and, for the classifiers, two L2 penalties. Inputs are scaled with averages from genuine training payments. No resampling or class weights are used in any model.

## Baselines on the validation part



|Model               | AUPRC| Recall at 0.5% budget|
|:-------------------|-----:|---------------------:|
|Amount only         | 0.002|                 0.018|
|Logistic regression | 0.601|                 0.789|





## Limits

- Two days of data from 2013. Nothing here shows how a model holds up over months.
- `V1` to `V28` were computed by the data's publisher, probably from all rows including the later ones. That cannot be undone here.
- There are few frauds, so the intervals are wide. They come from resampling test rows one at a time; they do not cover training randomness, and real frauds arrive in bursts, so the true uncertainty is larger.
- The test part covers only the last hours of the second day.
- The model scores only files built the same way as this dataset, with `Time` counted from a comparable starting point.
