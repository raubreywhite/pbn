# Makes inst/docs/pbn.md, the manual vignettes/pbn.Rmd as Markdown with its output, for
# docs_gitexclude/ of a project. Run it in the top folder of the package after a change of the
# manual, with this pbn installed, because the manual starts new R sessions:
#
#   Rscript dev/make_docs.R

folder <- tempfile("pbn_docs_")
dir.create(folder)
file.copy("vignettes/pbn.Rmd", folder)
top <- normalizePath(".")
old <- setwd(folder)
knitr::knit("pbn.Rmd", quiet = TRUE)
lines <- readLines("pbn.md", encoding = "UTF-8")
setwd(old)
title <- sub(
  "^title: \"(.*)\"$",
  "\\1",
  grep("^title:", lines, value = TRUE)[1]
)
lines <- lines[-seq_len(which(lines == "---")[2])]
# The one figure is a file of the render. knitr puts empty lines around each hidden chunk.
lines <- lines[!grepl("^</?div|^<img src=|^<p class=\"caption\"", lines)]
lines <- lines[nzchar(lines) | c(TRUE, nzchar(lines[-length(lines)]))]
lines <- gsub(normalizePath(tempdir()), "/tmp", lines, fixed = TRUE)
dir.create(file.path(top, "inst/docs"), showWarnings = FALSE)
writeLines(
  c(paste("#", title), lines),
  file.path(top, "inst/docs/pbn.md"),
  useBytes = TRUE
)
