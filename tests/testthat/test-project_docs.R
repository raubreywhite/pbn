# docs/ of a project: the manual of pbn and the article of writeit.

docs_of <- function(home) {
  return(file.path(
    home,
    "docs",
    c("pbn.md", "writing-a-manuscript.md")
  ))
}

# The messages of `code`.
messages_of <- function(code) {
  return(vapply(
    testthat::capture_messages(code),
    trimws,
    character(1),
    USE.NAMES = FALSE
  ))
}

test_that("rules(), check_all() and initialize_project() write the two files once for each version, and say so in one line", {
  top <- paste0(
    c("pbn ", "writeit "),
    c(utils::packageVersion("pbn"), utils::packageVersion("writeit")),
    ": copied by pbn, do not edit."
  )
  p <- local_project()
  calls <- list(
    rules = function() utils::capture.output(rules(p$home)),
    check_all = function() project_findings(p$home),
    initialize_project = function() {
      local_clean_state()
      env <- new.env(parent = globalenv())
      initialize_project("v001", p$home, p$data_default, env = env)
    }
  )
  for (name in names(calls)) {
    unlink(file.path(p$home, "docs"), recursive = TRUE)
    said <- grep("docs", messages_of(calls[[name]]()), value = TRUE)
    expect_length(said, 1)
    expect_match(
      said,
      "^pbn: wrote docs/pbn.md \\(pbn .* and docs/writing",
      label = name
    )
    first <- vapply(
      docs_of(p$home),
      readLines,
      character(1),
      n = 1,
      USE.NAMES = FALSE
    )
    expect_identical(first, top, label = name)
    # The files are there now.
    expect_length(grep("docs", messages_of(calls[[name]]())), 0)
  }
})

test_that("pbn replaces a file of an older version only, and leaves a file without a version with one message", {
  p <- local_project()
  file <- docs_of(p$home)[1]
  utils::capture.output(suppressMessages(rules(p$home)))
  current <- readLines(file, encoding = "UTF-8")
  expect_identical(
    current[-(1:2)],
    readLines(system.file("docs/pbn.md", package = "pbn"), encoding = "UTF-8")
  )
  after <- function(top) {
    writeLines(c(top, "own text"), file)
    said <- messages_of(utils::capture.output(rules(p$home)))
    return(list(said = said, lines = readLines(file, encoding = "UTF-8")))
  }
  mark <- ": copied by pbn, do not edit."
  installed <- unlist(utils::packageVersion("pbn"))
  # Older, also where the text sorts after that of the installed version.
  older <- c(paste0(installed[1] - 1, ".12.99"), "999.1.1")
  for (top in paste0("pbn ", older, mark)) {
    out <- after(top)
    expect_length(out$said, 1)
    expect_match(
      out$said,
      "^pbn: wrote docs/pbn.md \\(pbn [0-9.]+\\)\\.$",
      label = top
    )
    expect_identical(out$lines, current, label = top)
  }
  # Equal, and newer, also where the text sorts before that of the installed version.
  equal <- paste(installed, collapse = ".")
  newer <- c(paste(installed + c(0, 0, 1), collapse = "."), "10000.1.1")
  for (top in paste0("pbn ", c(equal, newer), mark)) {
    out <- after(top)
    expect_identical(out$said, character(0), label = top)
    expect_identical(out$lines, c(top, "own text"), label = top)
  }
  # Not from pbn: another text, the line of another package, and a conflict of git.
  for (top in c("# Notes", paste0("writeit 2020.1.1", mark), "<<<<<<< HEAD")) {
    out <- after(top)
    expect_length(out$said, 1)
    expect_match(
      out$said,
      "^pbn: the first line of docs/pbn.md has no version",
      label = top
    )
    expect_identical(out$lines, c(top, "own text"), label = top)
  }
  cat("", file = file)
  expect_length(messages_of(utils::capture.output(rules(p$home))), 1)
  expect_identical(file.size(file), 0)
})

test_that("a folder that pbn cannot write gives one message and no stop", {
  p <- local_project()
  writeLines("a file", file.path(p$home, "docs"))
  table <- NULL
  said <- messages_of(expect_no_error(utils::capture.output(
    table <- rules(p$home)
  )))
  expect_match(said, "^pbn could not write docs/: ")
  expect_length(said, 1)
  expect_identical(nrow(table), length(all_rules()))
})

test_that("no rule and no stamp reads the two files of docs/, with and without git, and git tracks them", {
  p <- local_project()
  before <- source_md5(p$home, "v001")
  utils::capture.output(suppressMessages(rules(p$home)))
  # The stamp of the results does not cover the folder.
  expect_identical(source_md5(p$home, "v001"), before)
  expect_identical(open_findings(project_findings(p$home)), character(0))
  docs_entries <- function(home) {
    return(grep("^docs", pbn_scope(home)$entries, value = TRUE))
  }
  expect_identical(docs_entries(p$home), "docs")
  # Another file in docs/ is a file of the project.
  write_lines(p$home, "docs/Notes.txt", "x")
  open <- open_findings(project_findings(p$home))
  expect_match(open, "docs/Notes.txt")
  expect_false(any(grepl("unknown_path", open)))
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  home <- withr::local_tempdir()
  suppressMessages(create_project(home))
  git_in(home, "init", "-q")
  utils::capture.output(suppressMessages(rules(home)))
  git_in(home, "add", "-A")
  expect_setequal(
    grep("^docs/", git_in(home, "ls-files"), value = TRUE),
    c("docs/pbn.md", "docs/writing-a-manuscript.md")
  )
  expect_identical(docs_entries(home), "docs")
  expect_false(any(grepl("docs/", open_findings(project_findings(home)))))
})

test_that("a changed file of docs/ keeps each result current", {
  p <- local_project()
  save_run(p)
  results <- function() {
    return(tools::md5sum(list.files(
      file.path(p$home, "results"),
      recursive = TRUE,
      full.names = TRUE
    )))
  }
  utils::capture.output(suppressMessages(rules(p$home)))
  before <- results()
  findings <- project_findings(p$home)
  top <- "pbn 999.1.1: copied by pbn, do not edit."
  writeLines(top, docs_of(p$home)[1])
  expect_message(rows <- project_findings(p$home), "wrote docs/pbn.md")
  expect_identical(rows, findings)
  expect_identical(results(), before)
})

test_that("the file of to_one_file() writes no docs on the server", {
  p <- local_project()
  init_server(p)
  utils::capture.output(file <- to_one_file())
  is_init <- function(e) {
    return(identical(e[[1]], quote(pbn::initialize_project)))
  }
  call <- Filter(is_init, as.list(parse(file)))[[1]]
  server <- file.path(p$root, "server")
  dir.create(server)
  local_clean_state()
  env <- new.env(parent = globalenv())
  suppressMessages(initialize_project(
    "v001",
    server,
    p$data_default,
    env = env,
    generated = eval(call$generated)
  ))
  expect_identical(list.files(server), character(0))
  # Nor does the last step of the run check the project there.
  expect_silent(check_after_run())
})

test_that("inst/docs/pbn.md has the prose and the code of the manual, in order", {
  source <- test_path("../../vignettes/pbn.Rmd")
  skip_if_not(
    file.exists(source) && file.exists(test_path("../../dev")),
    "not in the repository"
  )
  # When this fails, install pbn and run: Rscript dev/make_docs.R
  # The lines of the prose, and those of each chunk that shows its code.
  parts <- function(file) {
    lines <- readLines(file, encoding = "UTF-8")
    lines <- lines[!cumsum(lines == "---") %in% 1 & lines != "---"]
    fence <- startsWith(lines, "```")
    inside <- cumsum(fence) %% 2 == 1
    chunk <- c("", lines[fence])[cumsum(fence) + 1]
    hidden <- grepl("(include|echo) = FALSE", chunk)
    keep <- !fence & nzchar(lines)
    return(list(
      prose = lines[keep & !inside],
      code = lines[keep & inside & !hidden]
    ))
  }
  want <- parts(source)
  got <- parts(system.file("docs/pbn.md", package = "pbn"))
  expect_identical(intersect(got$prose, want$prose), unique(want$prose))
  expect_identical(setdiff(want$code, got$code), character(0))
  # Only the title, the label of fake data and the tables that a chunk prints are new.
  new <- setdiff(got$prose, want$prose)
  new <- new[!grepl("^\\||^:?-+:?\\||^\\*\\*(FAKE DATA|Table 1)", new)]
  expect_identical(new, "# Get started with pbn")
})

test_that("each table of tasks names sections that are there, in at most 8 lines", {
  headings <- function(package, file) {
    lines <- readLines(
      system.file("docs", file, package = package),
      encoding = "UTF-8"
    )
    return(sub("^#+ ", "", grep("^#+ ", lines, value = TRUE)))
  }
  manual <- headings("pbn", "pbn.md")
  article <- headings("writeit", "writing-a-manuscript.md")
  tasks <- function(lines) {
    at <- which(lines == "| For this task | Read this section |")
    expect_length(at, 1)
    rows <- lines[seq(at, length(lines))]
    rows <- rows[seq_len(which(!startsWith(rows, "|"))[1] - 1)]
    return(rows)
  }
  quoted <- function(x) {
    return(gsub("\"", "", unlist(regmatches(x, gregexpr("\"[^\"]+\"", x)))))
  }
  rows <- tasks(readLines(system.file("templates/AGENTS.md", package = "pbn")))
  expect_lte(length(rows), 8)
  parts <- unlist(strsplit(rows, "(?<=\\.) (?=`)", perl = TRUE))
  in_article <- grepl("`writing-a-manuscript.md`", parts, fixed = TRUE)
  expect_identical(setdiff(quoted(parts[in_article]), article), character(0))
  expect_identical(setdiff(quoted(parts[!in_article]), manual), character(0))
  expect_length(quoted(rows), 11)
  rows <- tasks(readLines(
    system.file("docs/pbn.md", package = "pbn"),
    encoding = "UTF-8"
  ))
  expect_lte(length(rows), 9)
  expect_identical(setdiff(quoted(rows), manual), character(0))
})
