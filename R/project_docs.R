# docs_gitexclude/ in a project: the manual of pbn and the article of writeit, copied from the
# installed packages. git ignores the folder, and no rule of check_all() reads it.

docs_folder <- "docs_gitexclude"

# The file of each package in its folder docs/.
docs_files <- c(pbn = "pbn.md", writeit = "writing-a-manuscript.md")

# Writes each file of docs_files into docs_gitexclude/ of the project in `home`, when it is
# absent or of another version, and says so in one line. A folder that cannot be written
# gives one message, and never a stop.
write_docs <- function(home) {
  wrote <- tryCatch(
    unlist(lapply(names(docs_files), write_doc, home = home)),
    error = function(e) return(e),
    warning = function(w) return(w)
  )
  if (inherits(wrote, "condition")) {
    message("pbn could not write ", docs_folder, "/: ", conditionMessage(wrote))
  } else if (length(wrote) > 0) {
    message("pbn: wrote ", paste(wrote, collapse = " and "), ".")
  }
  return(invisible(NULL))
}

# Writes the file of the package `package`. Returns its path and its version, or NULL when
# the file of this version is there.
write_doc <- function(package, home) {
  file <- file.path(home, docs_folder, docs_files[[package]])
  version <- paste(package, utils::packageVersion(package))
  top <- paste0(version, ": copied by pbn, do not edit.")
  if (file.exists(file) && identical(readLines(file, n = 1), top)) {
    return(NULL)
  }
  text <- system.file(
    "docs",
    docs_files[[package]],
    package = package,
    mustWork = TRUE
  )
  dir.create(dirname(file), showWarnings = FALSE)
  writeLines(c(top, "", readLines(text)), file, useBytes = TRUE)
  return(paste0(docs_folder, "/", docs_files[[package]], " (", version, ")"))
}
