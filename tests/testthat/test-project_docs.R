# docs_gitexclude/ of a project: the manual of pbn and the article of writeit.

docs_of <- function(home) {
  return(file.path(
    home,
    "docs_gitexclude",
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
    unlink(file.path(p$home, "docs_gitexclude"), recursive = TRUE)
    said <- grep("docs_gitexclude", messages_of(calls[[name]]()), value = TRUE)
    expect_length(said, 1)
    expect_match(
      said,
      "^pbn: wrote docs_gitexclude/pbn.md \\(pbn .* and docs_gitexclude/writing",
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
    expect_length(grep("docs_gitexclude", messages_of(calls[[name]]())), 0)
  }
  # Another version of one package writes its file only.
  writeLines("pbn 2020.1.1: copied by pbn, do not edit.", docs_of(p$home)[1])
  said <- messages_of(utils::capture.output(rules(p$home)))
  expect_match(said, "pbn.md", fixed = TRUE)
  expect_false(grepl("writing-a-manuscript.md", said, fixed = TRUE))
  expect_identical(
    readLines(docs_of(p$home)[1], encoding = "UTF-8")[-(1:2)],
    readLines(system.file("docs/pbn.md", package = "pbn"), encoding = "UTF-8")
  )
})

test_that("a folder that pbn cannot write gives one message and no stop", {
  p <- local_project()
  writeLines("a file", file.path(p$home, "docs_gitexclude"))
  table <- NULL
  said <- messages_of(expect_no_error(utils::capture.output(
    table <- rules(p$home)
  )))
  expect_match(said, "^pbn could not write docs_gitexclude/: ")
  expect_length(said, 1)
  expect_identical(nrow(table), length(all_rules()))
})

test_that("no rule and no stamp reads docs_gitexclude/, with and without git, and the .gitignore of a new project covers it", {
  p <- local_project()
  before <- source_md5(p$home, "v001")
  utils::capture.output(suppressMessages(rules(p$home)))
  # The stamp of the results does not cover the folder.
  expect_identical(source_md5(p$home, "v001"), before)
  write_lines(p$home, "docs_gitexclude/Another.R", "setwd('/home/a')")
  expect_identical(open_findings(project_findings(p$home)), character(0))
  expect_false(any(startsWith(project_entries(p$home), "docs_gitexclude")))
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  home <- withr::local_tempdir()
  suppressMessages(create_project(home))
  git_in(home, "init", "-q")
  utils::capture.output(suppressMessages(rules(home)))
  git_in(home, "add", "-A")
  expect_true(all(file.exists(docs_of(home))))
  expect_false(any(grepl("docs_gitexclude", git_in(home, "ls-files"))))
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
