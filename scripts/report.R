# Usage: Rscript scripts/report.R   (from the project root, after training)
# Writes report/report.md (read on GitHub) and report/report.html.
setwd("report")
knitr::knit("report.Rmd", "report.md", quiet = TRUE, envir = new.env())
invisible(markdown::mark_html("report.md", output = "report.html",
                              meta = list(title = "Card fraud detection")))
cat("Written report/report.md and report/report.html\n")
