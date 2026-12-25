# to_one_file() and check_one_file(): the run of the real data as one file.

test_that("to_one_file writes the header, the server paths as given, the code in the order of org without the fake expect_ functions, and the run script for real", {
  local_midday()
  p <- local_project()
  add_one_file_files(p)
  sourced <- init(
    p,
    one_file_home = "N:/durable/project",
    one_file_folders = c(main = "N:/durable/data")
  )
  out <- utils::capture.output(file <- to_one_file())
  expect_identical(
    file,
    file.path(normalizePath(p$home, winslash = "/"), "v001_one_file.R")
  )
  bytes <- readBin(file, "raw", file.size(file))
  expect_false(any(bytes == as.raw(13)))
  expect_true(all(bytes < as.raw(128)))
  lines <- readLines(file)
  expect_identical(
    out,
    paste0(
      "pbn: wrote v001_one_file.R in the project folder ",
      normalizePath(p$home, winslash = "/"),
      ": ",
      length(lines),
      " lines, ",
      file.size(file),
      " bytes, the longest line ",
      max(nchar(lines)),
      " characters."
    )
  )
  expect_identical(
    lines[1:5],
    c(
      "# v001_one_file.R: the run of the real data of the project project, version v001,",
      "# as one file for a computer without the project folder.",
      "#",
      paste0(
        "# pbn ",
        getNamespaceVersion("pbn"),
        " generated it on ",
        format(Sys.Date(), "%Y-%m-%d"),
        " from the project folder project."
      ),
      "# Do not edit: change the project and generate again with pbn::to_one_file()."
    )
  )
  expect_true(any(
    lines ==
      paste0(
        "#   v001_run.R                     ",
        state$source_md5[["v001_run.R"]]
      )
  ))
  expect_true(any(
    lines ==
      "# Workers: pbn::run_plan() below runs on 1 worker. To use more, add"
  ))
  expect_true(any(lines == "setwd(\"N:/durable/project\")"))
  expect_true(any(lines == "  home = \"N:/durable/project\","))
  expect_true(any(lines == "    main = \"N:/durable/data\""))
  # The code of each file in the order of org, the analysis before the assertion files.
  marks <- sub(
    "^# ---- (.*) ----$",
    "\\1",
    grep("^# ---- v001_functions/", lines, value = TRUE)
  )
  order <- org_order(p)
  own <- is_assertion_file(order)
  expect_identical(marks, c(order[!own], order[own]))
  at <- function(text) return(which(lines == text))
  expect_lt(
    at(paste("# ----", order[!own][sum(!own)], "----")),
    at("    assertions = quote({")
  )
  expect_gt(
    at(paste("# ----", order[own][1], "----")),
    at("    assertions = quote({")
  )
  expect_identical(
    marks[1:3],
    c(
      "v001_functions/_cfg.R",
      "v001_functions/01_first.R",
      "v001_functions/analyses.R"
    )
  )
  # The run script, with the real data only.
  expect_identical(
    sum(lines == "scenarios <- pbn::scenarios(CFG, only = \"real\")"),
    1L
  )
  expect_false(any(grepl("pbn::scenarios(CFG)", lines, fixed = TRUE)))
  expect_identical(sum(startsWith(lines, "pbn::initialize_project(")), 1L)
  # The fake expect_ functions are left out, and expect_real() stays.
  # Only the copy of each file, in strings, holds them.
  code_lines <- lines[seq_len(which(lines == "    files = list("))]
  expect_false(any(grepl("expect_known <-", code_lines, fixed = TRUE)))
  expect_false(any(grepl("expect_null <-", code_lines, fixed = TRUE)))
  expect_true(any(lines == "expect_real <- function(results) {"))
  expect_identical(
    utils::tail(lines, 2),
    c(
      "# ---- The end of the run ----",
      "# The real results are in N:/durable/project/results/v001/real/."
    )
  )
  # The file parses, and the call holds the md5 of the project.
  exprs <- parse(file, keep.source = FALSE)
  init_call <- exprs[[which(vapply(
    as.list(exprs),
    function(e) {
      return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
    },
    logical(1)
  ))]]
  # The call has the paths of the server as home and folders, and no
  # argument of this computer.
  expect_identical(
    names(init_call)[-1],
    c("version", "home", "folders", "generated")
  )
  one <- eval(init_call$generated)
  expect_identical(one$project, "project")
  # The md5 of the run script and of the functions folder. No file of
  # manuscript/ is there.
  expect_identical(one$source_md5, state$source_md5)
  expect_false(any(startsWith(names(one$source_md5), "manuscript/")))
  # The copies are the files of the project, byte by byte.
  expect_identical(
    names(one$files),
    c(
      setdiff(names(state$source_md5), "v001_run.R"),
      "manuscript/blocks.R",
      "manuscript/formatters.R"
    )
  )
  for (f in names(one$files)) {
    expect_identical(
      text_to_bytes(one$files[[f]]$text),
      read_bytes(file.path(p$home, f)),
      info = f
    )
    expect_identical(one$files[[f]]$md5, md5_of(file.path(p$home, f)))
  }
})

test_that("to_one_file stops before initialize_project(), on a path that is not ASCII, and on a changed file", {
  p <- local_project()
  local_clean_state()
  expect_error(
    to_one_file(),
    "Call pbn::initialize_project() before pbn::to_one_file().",
    fixed = TRUE
  )
  two <- c(main = p$data_default, lookup = file.path(p$root, "lookup_absent"))
  init(
    p,
    folders = two,
    one_file_home = "N:/caf\u00e9",
    one_file_folders = c(main = "N:/d", lookup = "N:/l")
  )
  expect_error(to_one_file(), "is not ASCII", fixed = TRUE)
  init(
    p,
    folders = two,
    one_file_home = "N:/x",
    one_file_folders = c(lookup = "N:/l", main = "N:/d")
  )
  # one_file_folders comes in the order of folders.
  expect_identical(state$one_file_folders, c(main = "N:/d", lookup = "N:/l"))
  write_lines(p$home, "v001_functions/new.R", "new_one <- function() return(1)")
  expect_error(
    to_one_file(),
    paste0(
      "These files changed after pbn::initialize_project() ran: ",
      "v001_functions/new.R. Run pbn::initialize_project() again, then ",
      "pbn::to_one_file()."
    ),
    fixed = TRUE
  )
  expect_false(file.exists(file.path(p$home, "v001_one_file.R")))
})

test_that("to_one_file stops on a file that is not UTF-8 with its file and line, and on a run script without exactly one pbn::scenarios(CFG) and one pbn::initialize_project()", {
  p <- local_project()
  rel <- "v001_functions/analyses.R"
  lines <- readLines(file.path(p$home, rel))
  # The byte of e with an acute accent in Latin-1, which is not UTF-8.
  con <- file(file.path(p$home, rel), "wb")
  writeBin(charToRaw(paste0(lines[1], "\n", lines[2], "\n# caf")), con)
  writeBin(as.raw(0xe9), con)
  writeBin(
    charToRaw(paste0("\n", paste(lines[-(1:2)], collapse = "\n"), "\n")),
    con
  )
  close(con)
  # org stops on such a file in initialize_project() in a UTF-8 locale, so
  # the check of to_one_file() reads it directly.
  expect_error(
    ascii_lines(p$home, rel),
    paste0(rel, ":3 is not UTF-8."),
    fixed = TRUE
  )
  writeLines(lines, file.path(p$home, rel))
  run <- readLines(file.path(p$home, "v001_run.R"))
  cases <- list(
    only = list(
      sub(
        "pbn::scenarios(CFG)",
        "pbn::scenarios(CFG, only = \"null\")",
        run,
        fixed = TRUE
      ),
      "v001_run.R has 1 calls of pbn::scenarios(): pbn::scenarios(CFG, only = \"null\"). pbn::to_one_file() needs exactly one call"
    ),
    none = list(
      sub("pbn::scenarios(CFG)", "scenarios(CFG)", run, fixed = TRUE),
      "v001_run.R has 0 calls of pbn::scenarios(). pbn::to_one_file() needs exactly one call"
    ),
    two_init = list(
      c(run[1], run),
      "v001_run.R has 2 top-level calls pbn::initialize_project(). pbn::to_one_file() needs exactly one."
    )
  )
  for (case in names(cases)) {
    writeLines(cases[[case]][[1]], file.path(p$home, "v001_run.R"))
    init_server(p)
    expect_error(
      to_one_file(),
      cases[[case]][[2]],
      fixed = TRUE,
      info = case
    )
  }
  expect_false(file.exists(file.path(p$home, "v001_one_file.R")))
  # A TAB before the call and a second statement on its line keep their
  # place.
  writeLines(
    sub(
      "scenarios <- pbn::scenarios(CFG)",
      "\tscenarios <- pbn::scenarios(CFG); n_sc <- 1",
      run,
      fixed = TRUE
    ),
    file.path(p$home, "v001_run.R")
  )
  init_server(p)
  utils::capture.output(file <- to_one_file())
  expect_true(any(
    readLines(file) ==
      "\tscenarios <- pbn::scenarios(CFG, only = \"real\"); n_sc <- 1"
  ))
})

test_that("to_one_file keeps the workers of the run script, and the header says how to change them", {
  p <- local_project()
  writeLines(
    run_script_lines("v001", p$data_default, workers = 2),
    file.path(p$home, "v001_run.R")
  )
  init_server(p)
  utils::capture.output(file <- to_one_file())
  lines <- readLines(file)
  expect_true(any(
    lines == "# Workers: pbn::run_plan() below runs with workers = 2."
  ))
  expect_true(any(
    lines == "# To change the number of workers, change that argument."
  ))
  expect_true(any(lines == "r <- pbn::run_plan(p, workers = 2)"))
})

test_that("check_one_file prints PASS for the file of the project, and the first difference when the data of the copy differs", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_one_file_files(p)
  res <- run_script(p$home)
  expect_identical(res$status, 0L, info = res$stdout)
  init_server(p)
  utils::capture.output(to_one_file())
  # The new R session gets its library paths from check_one_file(), not
  # from R_LIBS of this R session, as in R CMD build.
  withr::local_envvar(R_LIBS = NA)
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_identical(
    out,
    paste0(
      "PASS: the file of pbn::to_one_file() gives the real results of the ",
      "project, apart from manifest$run_date, manifest$packages, ",
      "manifest$writer$version, manifest$pbn_version, manifest$data_cache$from_cache, ",
      "manifest$data_cache$cache_key, manifest$fake and ",
      "manifest$failed_fake_checks. It gives the names, the raw values and the stamps of 2 blocks too. ",
      "The results and the raw values are identical."
    )
  )
  expect_true(ok)
  # The data changes after the normal run, so the copy differs.
  write_data(p$data_default)
  csv <- file.path(p$data_default, "d.csv")
  writeLines(c(readLines(csv), "\"b\",0,7,1"), csv)
  init_server(p)
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_match(
    out,
    "^FAIL: results.qs2\\$manifest\\$data_files\\$size\\[1\\] is [0-9]+ in the project and [0-9]+ in the file of pbn::to_one_file\\(\\)\\. The file and its run are in "
  )
})

test_that("initialize_project with generated evaluates its code, needs no functions folder and no pbn.yml, and a use of the cache checks no data_*.R file", {
  p <- local_project()
  local_clean_state()
  server <- file.path(p$root, "server")
  dir.create(server)
  files <- embedded_texts("v001_functions/data_x.R" = "# The data.\n")
  one <- list(
    project = "project",
    source_md5 = c(
      "v001_functions/data_x.R" = files[["v001_functions/data_x.R"]]$md5,
      v001_run.R = "ffeeddccbbaa99887766554433221100"
    ),
    code = quote({
      CFG <- list(scenarios = data.frame(scenario = "real", sims = 1))
      data_x <- function(scenario, sim) return(data.frame(x = 1:2))
    }),
    assertions = quote({}),
    files = files
  )
  env <- new.env(parent = globalenv())
  suppressMessages(initialize_project(
    "v001",
    server,
    c(main = p$data_default),
    env = env,
    generated = one
  ))
  expect_identical(env$CFG$scenarios$scenario, "real")
  expect_setequal(state$sourced, c("CFG", "data_x"))
  expect_identical(state$source_md5, one$source_md5)
  expect_identical(state$project, "project")
  expect_identical(list.files(server), character(0))
  sc <- scenarios(env$CFG)
  plan <- plnr::Plan$new()
  add_data(
    plan,
    "d",
    fn = function(scenario, sim) return(env$data_x(scenario, sim)),
    cache = TRUE
  )
  add_analyses(plan, sc, "a", fn = function(data, argset) return(nrow(data$d)))
  out <- utils::capture.output(r <- run_plan(plan))
  expect_identical(
    out,
    "pbn: data d, real sim_0001: computed, because there is no cache file."
  )
  expect_identical(r[["real__sim_0001__a__1"]], 2L)
  bad <- one
  bad$code <- quote(CFG <- 1)
  expect_error(
    suppressMessages(initialize_project(
      "v001",
      server,
      c(main = p$data_default),
      generated = bad
    )),
    "`generated` is for the file of pbn::to_one_file() only.",
    fixed = TRUE
  )
})

test_that("to_one_file has no argument, and writes into the project of the last initialize_project()", {
  expect_identical(names(formals(to_one_file)), "...")
  expect_identical(names(formals(check_one_file)), "...")
  a <- local_project()
  b <- local_project()
  init_server(b)
  out <- utils::capture.output(to_one_file())
  expect_match(
    out,
    paste0(
      "in the project folder ",
      normalizePath(b$home, winslash = "/"),
      ":"
    ),
    fixed = TRUE
  )
  expect_true(file.exists(file.path(b$home, "v001_one_file.R")))
  expect_false(file.exists(file.path(a$home, "v001_one_file.R")))
})

test_that("to_one_file stops when kept code uses a dropped expect_ function, or when a dropped assignment shares its line, and writes no file", {
  p <- local_project()
  file <- file.path(p$home, "v001_one_file.R")
  write_lines(
    p$home,
    "v001_functions/uses.R",
    c(
      "# A helper that the real data also needs.",
      "check_null <- function(results) {",
      "  return(expect_null(results))",
      "}"
    )
  )
  init_server(p)
  expect_error(
    to_one_file(),
    paste0(
      "v001_functions/uses.R:3 uses expect_null, and pbn::to_one_file() ",
      "leaves that function of a fake scenario out."
    ),
    fixed = TRUE
  )
  expect_false(file.exists(file))
  unlink(file.path(p$home, "v001_functions", "uses.R"))
  # The run script uses it too.
  run <- readLines(file.path(p$home, "v001_run.R"))
  writeLines(c(run, "x <- expect_known"), file.path(p$home, "v001_run.R"))
  init_server(p)
  expect_error(
    to_one_file(),
    paste0("v001_run.R:", length(run) + 1, " uses expect_known"),
    fixed = TRUE
  )
  writeLines(run, file.path(p$home, "v001_run.R"))
  # A dropped assignment that shares its line with other code.
  rel <- file.path(p$home, "v001_functions", "expect_null.R")
  lines <- readLines(rel)
  writeLines(c(lines[-length(lines)], "}; helper <- 1"), rel)
  init_server(p)
  expect_error(
    to_one_file(),
    paste0(
      "v001_functions/expect_null.R:",
      length(lines),
      ": the assignment of ",
      "expect_null shares its line with other code."
    ),
    fixed = TRUE
  )
  writeLines(c("x <- 1; expect_null <- function(results) 1"), rel)
  init_server(p)
  expect_error(
    to_one_file(),
    "v001_functions/expect_null.R:1: the assignment of expect_null shares its line",
    fixed = TRUE
  )
  # A comment after it is no code, and the file is written.
  writeLines(c("expect_null <- function(results) 1 # the null check"), rel)
  init_server(p)
  utils::capture.output(to_one_file())
  expect_true(file.exists(file))
})

test_that("to_one_file parses the whole file as its last step, and writes no file that does not parse", {
  p <- local_project()
  init_server(p)
  local_mocked_bindings(one_file_footer = function(home, version) {
    return("x <- (")
  })
  expect_error(
    to_one_file(),
    "The file of pbn::to_one_file() does not parse, so pbn wrote no file.",
    fixed = TRUE
  )
  expect_false(file.exists(file.path(p$home, "v001_one_file.R")))
})

test_that("check_one_file prints the exit status and the last lines of the output when the run of the file stops", {
  skip_if_pbn_not_installed()
  p <- local_project_with_block()
  res <- run_script(p$home)
  expect_identical(res$status, 0L, info = res$stdout)
  init_server(p)
  made <- one_file_lines
  local_mocked_bindings(one_file_lines = function(...) {
    return(c(made(...), "stop(\"boom in the new session\")"))
  })
  utils::capture.output(to_one_file())
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_match(
    out[1],
    paste0(
      "^FAIL: the file of pbn::to_one_file\\(\\) stopped in its new R session ",
      "with the exit status 1, so there are no results to compare\\. The last ",
      "[0-9]+ lines of its output:$"
    )
  )
  expect_true(any(grepl("boom in the new session", out, fixed = TRUE)))
  expect_match(
    out[length(out)],
    "^Its whole output is in .*run\\.log\\. The file and its run are in "
  )
})

test_that("a Windows path with \\ and a short name goes into the file as text that R reads back", {
  p <- local_project()
  home <- "C:\\Users\\RUNNER~1\\AppData\\Local\\Temp\\Rtmp a b\\home"
  main <- "D:\\data dir\\main"
  init(p, one_file_home = home, one_file_folders = c(main = main))
  utils::capture.output(file <- to_one_file())
  exprs <- parse(file, keep.source = FALSE)
  init_call <- exprs[[which(vapply(
    as.list(exprs),
    function(e) {
      return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
    },
    logical(1)
  ))]]
  expect_identical(init_call$home, home)
  expect_identical(eval(init_call$folders), c(main = main))
  expect_identical(exprs[[1]], call("setwd", home))
})

test_that("check_one_file says that the results are older than the code, and runs nothing, when a file other than blocks.R changed after the run", {
  p <- local_project()
  save_run(p, only = c("real", "known"))
  write_lines(
    p$home,
    "v001_functions/double_it.R",
    "double_it <- function(x) return(x + x)"
  )
  init_server(p)
  utils::capture.output(to_one_file())
  local_mocked_bindings(run_rscript = function(...) stop("no run expected"))
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_identical(
    out,
    paste0(
      "FAIL: the results of the project are older than its code. These ",
      "files changed after the run that made them: ",
      "v001_functions/double_it.R. Run v001_run.R again, then ",
      "pbn::check_one_file()."
    )
  )
})

test_that("check_one_file without real results compares the file of the project first, and then says to run the project", {
  p <- local_project()
  init_server(p)
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_identical(
    out,
    paste0(
      "FAIL: there is no file v001_one_file.R in the project. Run ",
      "pbn::to_one_file() first, then pbn::check_one_file()."
    )
  )
  utils::capture.output(to_one_file())
  expect_error(
    check_one_file(),
    paste0(
      "There are no real results in results/v001/real/. The file of ",
      "pbn::to_one_file() passes the checks that need no results: it is the ",
      "file that pbn::to_one_file() writes now"
    ),
    fixed = TRUE
  )
  file <- file.path(p$home, "v001_one_file.R")
  md5 <- tools::md5sum(file)
  writeLines(
    c("x <- 1", "`caf\u00e9` <- 2"),
    file.path(p$home, "v001_functions", "odd.R"),
    useBytes = TRUE
  )
  init_server(p)
  expect_error(
    check_one_file(),
    "v001_functions/odd.R:2 has the name `caf\u00e9`, which is not ASCII.",
    fixed = TRUE
  )
  expect_identical(tools::md5sum(file), md5)
})

test_that("check_one_file fails when the file of the project is older than the code, names the first line that differs, and runs nothing", {
  p <- local_project()
  save_run(p, only = c("real", "known"))
  init_server(p)
  utils::capture.output(to_one_file())
  local_mocked_bindings(run_rscript = function(...) stop("no run expected"))
  write_lines(
    p$home,
    "v001_functions/double_it.R",
    "double_it <- function(x) return(x + x)"
  )
  init_server(p)
  lines <- readLines(file.path(p$home, "v001_one_file.R"))
  # The first line that differs is the md5 of the file in the header.
  i <- grep("^#   v001_functions/double_it.R ", lines)
  expect_length(i, 1)
  md5 <- c(
    unname(tools::md5sum(file.path(p$home, "v001_functions/double_it.R")))
  )
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_identical(
    out,
    paste0(
      "FAIL: the file v001_one_file.R in the project is older than the code ",
      "of the project: run pbn::to_one_file() again, then check. The first ",
      "line that differs is line ",
      i,
      ". The file has \"",
      lines[i],
      "\", and pbn::to_one_file() writes \"",
      sub("[0-9a-f]{32}$", md5, lines[i]),
      "\" now."
    )
  )
  # Without the lines of the md5, the first line that differs is the code.
  now <- one_file_lines("v001", "N:/x", c(main = "N:/d"))
  keep <- !grepl("[0-9a-f]{32}", lines)
  expect_match(
    first_line_difference(lines[keep], now[keep]),
    "The file has \"double_it <- function(x) return(2 * x)\", and pbn::to_one_file() writes \"double_it <- function(x) return(x + x)\" now.",
    fixed = TRUE
  )
  # A file that is longer than the file of to_one_file() now.
  utils::capture.output(to_one_file())
  file <- file.path(p$home, "v001_one_file.R")
  writeLines(c(readLines(file), "# a line by hand"), file)
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_match(
    out,
    "then check\\. The file has [0-9]+ lines, and pbn::to_one_file\\(\\) writes [0-9]+ lines now\\.$"
  )
  # A file without a call of pbn::initialize_project().
  writeLines("x <- 1", file)
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_match(
    out,
    "then check. The first line that differs is line 1. The file has \"x <- 1\"",
    fixed = TRUE
  )
})

test_that("the FAIL of a file that is older than the code cuts each quoted line to 80 characters and keeps the line number", {
  long_disk <- paste0("x <- c(", strrep("1, ", 1200), "1)")
  long_now <- paste0("x <- c(", strrep("2, ", 1200), "2)")
  said <- first_line_difference(
    c("a <- 1", long_disk, "b <- 2"),
    c("a <- 1", long_now, "b <- 2")
  )
  expect_identical(
    said,
    paste0(
      "The first line that differs is line 2. The file has \"",
      substr(long_disk, 1, 80),
      "\" [...], and pbn::to_one_file() writes \"",
      substr(long_now, 1, 80),
      "\" [...] now."
    )
  )
  expect_lt(nchar(said), 300)
  # A line of 80 characters stays whole.
  line80 <- strrep("y", 80)
  expect_identical(
    first_line_difference(line80, "z"),
    paste0(
      "The first line that differs is line 1. The file has \"",
      line80,
      "\", and pbn::to_one_file() writes \"z\" now."
    )
  )
})

test_that("check_one_file runs the file of the project with the temporary paths, and the line of the pbn version and the date does not count", {
  p <- local_project_with_block()
  save_run(p, only = c("real", "known"))
  init_server(p)
  utils::capture.output(to_one_file())
  file <- file.path(p$home, "v001_one_file.R")
  lines <- readLines(file)
  at <- grep("^# pbn .* generated it on ", lines)
  expect_length(at, 1)
  lines[at] <- sub(
    "pbn [^ ]+ generated it on [0-9-]+",
    "pbn 1.0.0 generated it on 2000-01-01",
    lines[at]
  )
  writeLines(lines, file)
  ran <- NULL
  local_mocked_bindings(run_rscript = function(file, log) {
    ran <<- readLines(file)
    writeLines("stopped by the test", log)
    return(3L)
  })
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_false(ok)
  expect_match(out[1], "with the exit status 3", fixed = TRUE)
  # The run got the file of the project, with its own line of the date. Only
  # the lines with a path differ, and each holds the temporary path.
  expect_length(ran, length(lines))
  expect_identical(ran[at], lines[at])
  swapped <- which(ran != lines)
  expect_true(all(grepl("N:/", lines[swapped], fixed = TRUE)))
  expect_false(any(grepl("N:/", ran, fixed = TRUE)))
  expect_true(all(grepl("pbn_one_file_", ran[swapped], fixed = TRUE)))
  expect_true(any(ran == "  version = \"v001\","))
  # setwd(), home and main of the call, and two comments with home.
  expect_length(swapped, 5)
})

# The FAIL line of check_one_file() for the real results of the project `p`,
# whose run had the fake scenario null with a failed assertion.
failed_null_refusal <- function(p) {
  root <- file.path(p$home, "results/v001")
  file <- file.path(root, "real", "results.qs2")
  return(paste0(
    "FAIL: manifest$failed_fake_checks of ",
    file,
    " names a fake scenario with a failed assertion: \"null\". Its ",
    "assertions are in ",
    file.path(root, "null", "check.csv"),
    ". Correct the analysis, and run the scenario \"real\" again with the ",
    "fake scenarios. To look at the results for debugging, read them with ",
    "qs2::qs_read(\"",
    file,
    "\")."
  ))
}

# Runs the project `p` with a failed assertion in the fake scenario null,
# writes the file of to_one_file(), and returns what check_one_file() prints
# and returns.
check_failed_null <- function(p, env = parent.frame()) {
  write_lines(
    p$home,
    "v001_functions/expect_null.R",
    sub("abs(b) < 1", "abs(b) > 100", expect_null_lines(), fixed = TRUE)
  )
  res <- run_script(p$home)
  testthat::expect_identical(res$status, 1L, info = res$stdout)
  init_server(p, env = env)
  utils::capture.output(to_one_file())
  check <- said_check()
  out <- check$out
  ok <- check$ok
  return(list(out = out, ok = ok))
}

test_that("check_one_file refuses real results whose fake scenario failed, and runs nothing", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_one_file_files(p)
  got <- check_failed_null(p)
  expect_identical(got$out, failed_null_refusal(p))
  expect_false(got$ok)
})

test_that("the comparison of check_one_file leaves failed_fake_checks out, so character(0) and no element compare as equal", {
  with <- list(
    manifest = list(version = "v001", failed_fake_checks = character(0))
  )
  without <- list(manifest = list(version = "v001"))
  expect_identical(comparable_results(with), comparable_results(without))
})

test_that("check_one_file() passes after an update of writeit, and finds another package that wrote the results", {
  results <- function(package, version) {
    return(list(
      manifest = list(
        version = "v001",
        writer = list(package = package, version = version)
      ),
      n = 1
    ))
  }
  here <- comparable_results(results("writeit", "2026.12.27"))
  there <- comparable_results(results("writeit", "2026.12.28"))
  expect_identical(here, there)
  other <- comparable_results(results("another", "2026.12.28"))
  expect_identical(
    first_difference(here, other, "results.qs2"),
    paste0(
      "results.qs2$manifest$writer$package[1] is writeit in the project and ",
      "another in the file of pbn::to_one_file()."
    )
  )
})

test_that("check_one_file() gives PASS for results of an older writeit, and stops on a changed number beside it", {
  skip_if_pbn_not_installed()
  p <- local_project()
  save_run(p, only = c("real", "known"))
  init_server(p)
  utils::capture.output(to_one_file())
  change <- function(f) {
    file <- file.path(p$home, "results/v001/real/results.qs2")
    qs2::qs_save(f(qs2::qs_read(file)), file)
    return(make_scenario_blocks("real"))
  }
  change(function(x) {
    x$manifest$writer$version <- "2026.1.1"
    return(x)
  })
  check <- said_check()
  expect_true(check$ok, label = paste(check$out, collapse = " "))
  change(function(x) {
    x$models$estimate[1] <- x$models$estimate[1] + 1
    return(x)
  })
  check <- said_check()
  expect_false(check$ok)
  expect_match(
    check$out[1],
    "^FAIL: results.qs2\\$models\\$estimate\\[1\\] is "
  )
})

# The real results of the project `p` changed with `f`, and their blocks made again.
change_results <- function(p, f) {
  file <- file.path(p$home, "results/v001/real/results.qs2")
  qs2::qs_save(f(qs2::qs_read(file)), file)
  return(make_scenario_blocks("real"))
}

# The results `x` as another version of pbn, with a cache, writes them.
as_other_pbn <- function(x) {
  x$manifest$pbn_version <- "2027.1.1"
  x$manifest$data_cache$cache_key <- strrep("0", 32)
  return(x)
}

test_that("check_one_file() ignores the version of pbn and the cache key in the results and in the stamps, and still finds each other change", {
  p <- local_project()
  save_run(p, only = c("real", "known"))
  folder <- file.path(p$home, "results/v001/real")
  read <- function() return(qs2::qs_read(file.path(folder, "results.qs2")))
  x <- read()
  own <- blocks_of_run(folder)
  change_results(p, as_other_pbn)
  y <- read()
  other <- blocks_of_run(folder)
  extra <- other$stamp$manifest_extra
  expect_identical(extra$pbn_version, "2027.1.1")
  expect_identical(extra$data_cache$cache_key, strrep("0", 32))
  difference <- function(y) {
    return(first_difference(comparable_results(x), comparable_results(y), "r"))
  }
  expect_null(difference(y))
  expect_null(blocks_difference(own, other, TRUE))
  # Each other change beside them is found.
  # toString() gives "" for NULL, so each expectation below reports by itself.
  changed <- function(f) return(toString(difference(f(y))))
  expect_match(
    changed(function(y) {
      y$models$estimate[1] <- y$models$estimate[1] + 1
      return(y)
    }),
    "^r\\$models\\$estimate\\[1\\] is "
  )
  expect_match(
    changed(function(y) {
      y$manifest$source_md5[1] <- "0"
      return(y)
    }),
    "^r\\$manifest\\$source_md5"
  )
  expect_match(
    changed(function(y) {
      y$manifest$data_files$md5[1] <- "0"
      return(y)
    }),
    "^r\\$manifest\\$data_files\\$md5\\[1\\] is "
  )
  expect_match(
    changed(function(y) {
      y$manifest$data_files$md5 <- NULL
      return(y)
    }),
    "^r\\$manifest\\$data_files.* has other names or another length"
  )
  expect_match(
    changed(function(y) {
      y$manifest$data_cache$cache <- TRUE
      return(y)
    }),
    "^r\\$manifest\\$data_cache\\$cache\\[1\\] is "
  )
  other$stamp$manifest_extra$run_script_md5 <- "0"
  expect_match(
    blocks_difference(own, other, TRUE),
    "^the stamp of blocks.qs2\\$manifest_extra\\$run_script_md5"
  )
})

test_that("check_one_file() stops when the results or the stamp have no pbn_version or no cache_key", {
  p <- local_project()
  save_run(p, only = c("real", "known"))
  folder <- file.path(p$home, "results/v001/real")
  x <- qs2::qs_read(file.path(folder, "results.qs2"))
  own <- blocks_of_run(folder)
  without <- list(
    pbn_version = function(m) {
      m$pbn_version <- NULL
      return(m)
    },
    cache_key = function(m) {
      m$data_cache$cache_key <- NULL
      return(m)
    }
  )
  for (field in names(without)) {
    y <- x
    y$manifest <- without[[field]](x$manifest)
    expect_match(
      toString(first_difference(
        comparable_results(y),
        comparable_results(x),
        "r"
      )),
      "^r\\$manifest.* has other names or another length",
      info = field
    )
    other <- own
    other$stamp$manifest_extra <- without[[field]](own$stamp$manifest_extra)
    expect_match(
      toString(blocks_difference(other, own, TRUE)),
      "^the stamp of blocks.qs2\\$manifest_extra.* has other names or another length",
      info = field
    )
  }
})

test_that("check_one_file() gives PASS for results of another pbn with another cache key, and stops on a changed estimate, function or data file and on a missing md5 column", {
  skip_if_pbn_not_installed()
  p <- local_project()
  save_run(p, only = c("real", "known"))
  init_server(p)
  utils::capture.output(to_one_file())
  file <- file.path(p$home, "results/v001/real/results.qs2")
  change_results(p, as_other_pbn)
  passing <- qs2::qs_read(file)
  check <- said_check()
  expect_true(check$ok, label = paste(check$out, collapse = " "))
  says <- function() {
    check <- said_check()
    expect_false(check$ok)
    return(check$out[1])
  }
  change_results(p, function(x) {
    x$models$estimate[1] <- x$models$estimate[1] + 1
    return(x)
  })
  expect_match(says(), "^FAIL: results.qs2\\$models\\$estimate\\[1\\] is ")
  change_results(p, function(x) {
    x <- passing
    x$manifest$data_files$md5 <- NULL
    return(x)
  })
  expect_match(says(), "^FAIL: results.qs2\\$manifest\\$data_files")
  # The data file gets a column that no analysis reads, so only data_files differs.
  change_results(p, function(x) return(passing))
  csv <- file.path(p$data_default, "d.csv")
  old <- withr::local_tempfile()
  file.copy(csv, old, copy.date = TRUE)
  writeLines(paste0(readLines(csv), c(",\"unread\"", rep(",1", 10))), csv)
  expect_match(
    says(),
    "^FAIL: results.qs2\\$manifest\\$data_files\\$size\\[1\\] is "
  )
  file.copy(old, csv, overwrite = TRUE, copy.date = TRUE)
  # A function that no analysis calls changes after the run, so only source_md5
  # differs. The check of the age of the results finds it before the run.
  cat(
    "\nanother <- function() return(1)\n",
    file = file.path(p$home, "v001_functions/double_it.R"),
    append = TRUE
  )
  init_server(p)
  utils::capture.output(to_one_file())
  expect_match(
    says(),
    "^FAIL: the results of the project are older than its code\\. .*: v001_functions/double_it.R\\. "
  )
  # Without that check, the comparison of the results finds it.
  local_mocked_bindings(stale_results = function(...) return(NULL))
  expect_match(says(), "^FAIL: results.qs2\\$manifest\\$source_md5")
})

test_that("check_one_file() stops at the estimate when the project ran with another kind of random number generator and its data draws random numbers", {
  skip_if_pbn_not_installed()
  p <- local_project()
  file <- file.path(p$home, "v001_functions/get_data.R")
  lines <- readLines(file)
  real <- grep("utils::read.csv", lines, fixed = TRUE)
  expect_length(real, 1)
  lines[real] <- paste(
    "    d <- utils::read.csv(pbn::folder(\"main\", \"d.csv\"))",
    "    d$z <- stats::rnorm(nrow(d))",
    "    return(d)",
    sep = "\n"
  )
  writeLines(lines, file)
  check_after <- function(kind) {
    old <- RNGkind(kind)
    on.exit(RNGkind(old[1], old[2], old[3]))
    save_run(p, only = c("real", "known"))
    init_server(p)
    utils::capture.output(to_one_file())
    return(said_check())
  }
  check <- check_after("default")
  expect_true(check$ok, label = paste(check$out, collapse = " "))
  check <- check_after("L'Ecuyer-CMRG")
  expect_false(check$ok)
  expect_match(
    check$out[1],
    "^FAIL: results.qs2\\$models\\$estimate\\[[0-9]+\\] is "
  )
})
