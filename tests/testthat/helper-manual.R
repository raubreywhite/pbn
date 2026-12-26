# The text and the chunks of the manual, five articles in vignettes/.

# Each article with its level 2 headings. This list is written by hand, and does not come from
# vignettes/_build_project.R.
manual_articles <- list(
  "pbn" = c(
    "What pbn is for",
    "The layout",
    "The run script",
    "The config and the scenarios",
    "The data steps",
    "The analyses and the controls",
    "Running the plan",
    "Progress",
    "Creating a project"
  ),
  "check-on-fake-data" = c(
    "The checks of the fake scenarios",
    "The run log",
    "The checks"
  ),
  "change-verify-freeze" = c(
    "Imputation is data",
    "Stepping through one analysis by hand",
    "Checking the project",
    "Verifying a version",
    "Freezing a version",
    "Starting a new version",
    "What pbn does not do yet"
  ),
  "manuscripts" = c(
    "The figures and the tables",
    "The results",
    "The output",
    "Manuscripts"
  ),
  "air-gapped-server" = "Running on an air-gapped server"
)

# The articles in vignettes/articles/, which are on the website only. Written by hand too.
other_articles <- c("agents", "stack", "table1")

# TRUE in the repository, and FALSE in the built package.
in_repository <- function() {
  return(file.exists(testthat::test_path("../../.Rbuildignore")))
}

# The lines of the article `name`. A missing article is an error, unless the package was
# installed without its vignettes.
article_lines <- function(name) {
  folder <- if (in_repository()) {
    testthat::test_path("../../vignettes")
  } else {
    system.file("doc", package = "pbn")
  }
  skip_if(!nzchar(folder), "pbn was installed without its vignettes")
  file <- file.path(folder, paste0(name, ".Rmd"))
  if (!file.exists(file)) {
    stop("The article ", name, ".Rmd is absent from ", folder, ".")
  }
  return(readLines(file, encoding = "UTF-8"))
}

# The lines of the five articles.
manual_lines <- function() {
  return(unlist(lapply(names(manual_articles), article_lines)))
}

# The article `name` as `lead`, the lines before its first section, and `sections`, a list of
# the lines of each section with its heading. A file that a chunk writes has headings too, so
# only the headings of manual_articles start a section.
article_parts <- function(name) {
  lines <- article_lines(name)
  headings <- manual_articles[[name]]
  at <- lapply(paste("##", headings), function(x) return(which(lines == x)))
  if (any(lengths(at) != 1) || is.unsorted(unlist(at))) {
    stop("The article ", name, " does not have its sections, in their order.")
  }
  at <- unlist(at)
  ends <- c(at[-1] - 1, length(lines))
  sections <- Map(function(from, to) return(lines[from:to]), at, ends)
  names(sections) <- headings
  lead <- lines[seq(which(lines == "---")[2] + 1, at[1] - 1)]
  return(list(lead = lead, sections = sections))
}

# The lines of the section `title` of the manual, from the one article that holds it.
manual_section <- function(title) {
  holds <- vapply(manual_articles, function(x) return(title %in% x), logical(1))
  stopifnot(sum(holds) == 1)
  return(article_parts(names(manual_articles)[holds])$sections[[title]][-1])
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
