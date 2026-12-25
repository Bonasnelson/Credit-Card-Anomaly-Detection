# Usage: Rscript scripts/train.R [data.csv] [model_dir] [--final]
# --final also scores the test part. Use it once, when all choices are made.
for (f in c("data", "metrics", "baselines", "models", "train")) source(file.path("R", paste0(f, ".R")))
args <- commandArgs(TRUE)
final <- "--final" %in% args
args <- setdiff(args, "--final")
results <- run_training(if (length(args) > 0) args[1] else "data/creditcard.csv",
                        if (length(args) > 1) args[2] else "models", final = final)
print(results$counts)
print(results$valid$bootstrap$intervals, digits = 3, row.names = FALSE)
cat("Chosen on validation:", model_labels[[results$chosen]], "\n")
