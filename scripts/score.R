# Usage: Rscript scripts/score.R input.csv output.csv [model_dir]
for (f in c("data", "metrics", "baselines", "models", "score")) source(file.path("R", paste0(f, ".R")))
args <- commandArgs(TRUE)
if (length(args) < 2) stop("Usage: Rscript scripts/score.R input.csv output.csv [model_dir]", call. = FALSE)
out <- score_file(args[1], args[2], if (length(args) > 2) args[3] else "models")
cat("Scored", nrow(out), "rows,", sum(out$flag), "flagged. Written to", args[2], "\n")
