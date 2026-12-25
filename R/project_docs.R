# docs/ in a project: the manual of pbn and the article of writeit, copied from the installed
# packages. git tracks the folder, and no rule of check_all() reads the two files.

docs_folder <- "docs"

# The file of each package in its folder docs/.
docs_files <- c(pbn = "pbn.md", writeit = "writing-a-manuscript.md")

# Writes each file of docs_files into docs/ of the project in `home`, when it is absent or
# of an older version, and says so in one line. A folder that cannot be written gives one
# message, and never a stop.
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
# the file is there with this version or a newer one, of a coworker, or is not from pbn.
write_doc <- function(package, home) {
  file <- file.path(home, docs_folder, docs_files[[package]])
  installed <- utils::packageVersion(package)
  version <- paste(package, installed)
  mark <- ": copied by pbn, do not edit."
  if (file.exists(file)) {
    top <- readLines(file, n = 1, warn = FALSE)
    pattern <- paste0("^", package, " ([0-9]+([.-][0-9]+)+)", mark, "$")
    if (!any(grepl(pattern, top))) {
      message(
        "pbn: the first line of ",
        docs_folder,
        "/",
        docs_files[[package]],
        " has no version of ",
        package,
        ", so pbn leaves the file. Remove it to get a copy."
      )
      return(NULL)
    }
    if (installed <= package_version(sub(pattern, "\\1", top))) {
      return(NULL)
    }
  }
  text <- system.file(
    "docs",
    docs_files[[package]],
    package = package,
    mustWork = TRUE
  )
  dir.create(dirname(file), showWarnings = FALSE)
  writeLines(
    c(paste0(version, mark), "", readLines(text)),
    file,
    useBytes = TRUE
  )
  return(paste0(docs_folder, "/", docs_files[[package]], " (", version, ")"))
}
