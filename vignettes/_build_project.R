# The state of the fake project that an article starts from. The set-up chunk of an article
# calls build_project() with the sections whose chunks run before it. The articles hold the code
# of the project once, and this file holds none of it.

# Each level 2 section of the five articles of the manual, in the order in which the project
# grows, with the article that holds it.
manual_sections <- c(
  "What pbn is for" = "pbn",
  "The layout" = "pbn",
  "The run script" = "pbn",
  "The config and the scenarios" = "pbn",
  "The data steps" = "pbn",
  "The analyses and the controls" = "pbn",
  "The checks of the fake scenarios" = "check-on-fake-data",
  "The figures and the tables" = "manuscripts",
  "Running the plan" = "pbn",
  "Progress" = "pbn",
  "The results" = "manuscripts",
  "The run log" = "check-on-fake-data",
  "The checks" = "check-on-fake-data",
  "Imputation is data" = "change-verify-freeze",
  "Stepping through one analysis by hand" = "change-verify-freeze",
  "The output" = "manuscripts",
  "Checking the project" = "change-verify-freeze",
  "Verifying a version" = "change-verify-freeze",
  "Creating a project" = "pbn",
  "Freezing a version" = "change-verify-freeze",
  "Starting a new version" = "change-verify-freeze",
  "Manuscripts" = "manuscripts",
  "Running on an air-gapped server" = "air-gapped-server",
  "What pbn does not do yet" = "change-verify-freeze"
)

# The names of the sections up to the section `last`.
sections_to <- function(last) {
  return(names(manual_sections)[seq_len(match(
    last,
    names(manual_sections)
  ))])
}

# Runs each chunk of the sections `sections` in `env`, in the order of manual_sections, and
# shows nothing. A chunk that shows an error on purpose does not run.
build_project <- function(sections, env = parent.frame()) {
  stopifnot(sections %in% names(manual_sections))
  for (s in intersect(names(manual_sections), sections)) {
    file <- paste0(manual_sections[[s]], ".Rmd")
    lines <- readLines(file, encoding = "UTF-8")
    start <- match(paste("##", s), lines)
    # A file that a chunk writes MAY have headings of its own.
    ends <- which(lines %in% paste("##", names(manual_sections)))
    ends <- c(ends, length(lines) + 1)
    lines <- lines[seq(start, min(ends[ends > start]) - 1)]
    if (any(grepl("^[ \t>]+(`{3,}|~{3,})[ \t]*\\{", lines))) {
      stop("A chunk of the section ", s, " MUST start at the start of a line.")
    }
    for (from in grep("^```\\{", lines)) {
      if (!grepl("error = TRUE|clean-up", lines[from])) {
        to <- from + match("```", lines[-seq_len(from)])
        run_chunk(lines[from], lines[seq(from + 1, to - 1)], env)
      }
    }
  }
  return(invisible(NULL))
}

# Runs one chunk: writes the file of a chunk of the engine cat, and evaluates any other.
run_chunk <- function(header, code, env) {
  if (startsWith(header, "```{cat")) {
    options <- str2lang(sub(
      "^```\\{cat, engine.opts = (.*)\\}$",
      "\\1",
      header
    ))
    writeLines(code, eval(options, env)$file)
  } else {
    utils::capture.output(suppressMessages(eval(parse(text = code), env)))
  }
  return(invisible(NULL))
}
