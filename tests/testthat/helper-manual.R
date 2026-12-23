# The text and the chunks of the manual, vignettes/pbn.Rmd.

# The lines of the manual.
manual_lines <- function() {
  files <- c(
    testthat::test_path("../../vignettes/pbn.Rmd"),
    system.file("doc/pbn.Rmd", package = "pbn")
  )
  file <- files[file.exists(files)][1]
  skip_if(is.na(file), "the manual is not here")
  return(readLines(file, encoding = "UTF-8"))
}

# The lines of the section `title` of the manual, up to the next section of level 2.
manual_section <- function(title) {
  lines <- manual_lines()
  start <- which(lines == paste("##", title))
  stopifnot(length(start) == 1)
  ends <- which(startsWith(lines, "## "))
  return(lines[seq(start + 1, min(ends[ends > start], length(lines) + 1) - 1)])
}

# The code of the one chunk of `lines` that holds the text `text`. Find a chunk by a text
# that the test does not check, so that a wrong chunk fails an assertion.
chunk_with <- function(lines, text) {
  fences <- which(startsWith(lines, "```"))
  at <- grep(text, lines, fixed = TRUE)
  at <- at[vapply(
    at,
    function(i) return(sum(fences < i) %% 2 == 1),
    logical(1)
  )]
  stopifnot(length(at) == 1)
  from <- max(fences[fences < at])
  to <- min(fences[fences > at])
  return(lines[seq(from + 1, to - 1)])
}

# The call in the one chunk of `lines` that holds the text `text`.
call_with <- function(lines, text) {
  return(str2lang(paste(chunk_with(lines, text), collapse = "\n")))
}

# Expects the text `text` in one line of the section `title`.
expect_in_section <- function(title, text) {
  expect_identical(
    sum(grepl(text, manual_section(title), fixed = TRUE)),
    1L,
    label = paste0("the number of lines of \"", title, "\" with: ", text)
  )
  return(invisible(NULL))
}
