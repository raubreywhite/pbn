# The assertion files expect.R and expect_*.R: an environment of their own, below that of the
# project.

# Adds a file expect_extra.R with `lines` to the project `p`.
write_extra <- function(p, ...) {
  return(write_lines(p$home, "v001_functions/expect_extra.R", c(...)))
}

# Lets the analysis fit_models() of `p` return a data.frame with the value of `code`.
write_fit <- function(p, code) {
  file <- file.path(p$home, "v001_functions/analyses.R")
  lines <- readLines(file)
  at <- grep("^fit_models <- ", lines)
  return(writeLines(
    c(
      lines[seq_len(at - 1)],
      "fit_models <- function(data, argset) {",
      paste0("  return(data.frame(estimate = ", code, "))"),
      "}"
    ),
    file
  ))
}

# The message of the error of a run of `p` with `workers`, or "no error".
run_says <- function(p, workers = 1) {
  sourced <- init(p, env = parent.frame())
  plan <- build_plan(sourced, scenarios(sourced$CFG, only = "known"))
  out <- NULL
  shown <- utils::capture.output(
    out <- said_error(run_plan(plan, workers = workers))
  )
  return(paste(c(out, shown), collapse = "\n"))
}

test_that("a function, a constant and an S3 method of an assertion file are not there for the analysis, serial and on a worker", {
  p <- local_project()
  write_extra(
    p,
    "truth <- 5",
    "triple <- function(x) return(3 * x)",
    "size.thing <- function(x) return(42)"
  )
  uses <- c(
    "triple(2)" = "could not find function \"triple\"",
    "truth" = "object 'truth' not found",
    "get('truth')" = "object 'truth' not found"
  )
  for (code in names(uses)) {
    write_fit(p, code)
    for (workers in 1:2) {
      expect_match(
        run_says(p, workers),
        uses[[code]],
        fixed = TRUE,
        label = paste(code, "with workers", workers)
      )
    }
  }
  write_lines(
    p$home,
    "v001_functions/size.R",
    c(
      "size <- function(x) UseMethod(\"size\")",
      "size.default <- function(x) return(1)"
    )
  )
  write_fit(p, "size(structure(list(), class = 'thing'))")
  sourced <- init(p)
  expect_identical(sourced$fit_models(NULL, NULL)$estimate, 1)
})

test_that("verify() fails a run whose analysis uses an assertion file", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_extra(p, "truth <- 5")
  write_fit(p, "truth")
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 1L)
  expect_true(any(grepl("object 'truth' not found", out, fixed = TRUE)))
})

test_that("an assertion sees CFG, the analysis and the other assertion files, and state$sourced has the names of both groups", {
  p <- local_project()
  write_extra(
    p,
    "limit <- 1",
    "twice <- function(x) return(double_it(x) + limit)"
  )
  write_lines(
    p$home,
    "v001_functions/expect_known.R",
    "expect_known <- function(results) return(list(twice(2), CFG$outcomes))"
  )
  sourced <- init(p)
  expect_identical(get_expect("known")(NULL), list(5, c("y", "z")))
  expect_setequal(
    ls(state$assertions),
    c("limit", "twice", "expect_known", "expect_null")
  )
  expect_identical(intersect(ls(sourced), ls(state$assertions)), character(0))
  expect_true(all(c("CFG", "limit", "twice") %in% state$sourced))
  # The md5 covers each file, as before.
  expect_true("v001_functions/expect_extra.R" %in% names(state$manifest_md5))
})

test_that("only expect.R and expect_*.R directly in the functions folder are assertion files", {
  yes <- c("expect.R", "expect_known.R", "expect_a_b.r")
  no <- c(
    "expected_rate.R",
    "my_expect.R",
    "expects.R",
    "expect_a.Rmd",
    "expect-a.R"
  )
  expect_identical(is_assertion_file(c(yes, no)), rep(c(TRUE, FALSE), c(3, 5)))
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/expected_rate.R",
    "rate <- options(\"digits\")"
  )
  sourced <- init(p)
  expect_true(exists("rate", envir = sourced, inherits = FALSE))
})

test_that("a second start in one R session removes the names that went from the analysis, and keeps the object of a person", {
  p <- local_project()
  file <- write_lines(
    p$home,
    "v001_functions/rates.R",
    c("rate <- 5", "other <- 1", "mine <- 1")
  )
  start <- function(env) {
    suppressMessages(initialize_project(
      "v001",
      p$home,
      p$data_default,
      env = env
    ))
  }
  local_clean_state()
  env <- new.env(parent = globalenv())
  start(env)
  expect_identical(env$rate, 5)
  env$mine <- "changed by hand"
  env$plan <- "of the run script"
  # The rate is for the assertions only now.
  writeLines("fit_rate <- function() return(rate)", file)
  write_extra(p, "rate <- 7")
  expect_identical(said_error(start(env)), "no error")
  expect_error(env$fit_rate(), "object 'rate' not found")
  expect_false(exists("other", envir = env))
  expect_identical(env$mine, "changed by hand")
  expect_identical(env$plan, "of the run script")
  # Another environment, as make_outputs() uses it, removes nothing here.
  start(new.env(parent = parent.env(globalenv())))
  expect_true(exists("fit_rate", envir = env, inherits = FALSE))
})

test_that("an object of a person with the name of an assertion stops, in the environment and in the workspace above it", {
  p <- local_project()
  write_extra(p, "pbn_test_truth <- 5")
  start <- function(env) {
    local_clean_state()
    return(said_error(suppressMessages(
      initialize_project("v001", p$home, p$data_default, env = env)
    )))
  }
  text <- "An assertion file defines pbn_test_truth, and an object with this name is there already."
  env <- new.env(parent = globalenv())
  env$pbn_test_truth <- 1
  expect_match(start(env), text, fixed = TRUE)
  list2env(list(pbn_test_truth = 1), envir = globalenv())
  withr::defer(rm("pbn_test_truth", envir = globalenv()))
  expect_match(start(new.env(parent = globalenv())), text, fixed = TRUE)
  # This environment does not see the workspace.
  expect_identical(start(new.env(parent = parent.env(globalenv()))), "no error")
})

test_that("the top level of an assertion file holds functions and constants only, and the error gives the line", {
  p <- local_project()
  good <- c(
    "# A comment.",
    "truth <- c(a = log(2), b = -0.5)",
    "table = data.table::data.table(x = 1:2, y = CFG$outcomes)",
    "check <- list(f = function(x) { options(digits = 3); x }, n = truth[[\"a\"]])",
    "alias <- check",
    "limits <- max(abs(c(-1, 2))) + mean(1:3)"
  )
  write_extra(p, good)
  expect_identical(said_error(init(p)), "no error")
  bad <- c(
    "options(OutDec = \",\")",
    "set.seed(1)",
    "library(stats)",
    "limit <- { options(digits = 3); 1 }",
    "CFG$outcomes <- \"y\"",
    "leak <<- 1",
    "assign(\"leak\", 1, envir = globalenv())",
    "registerS3method(\"print\", \"thing\", print)",
    "rate <- read.csv(\"a.csv\")"
  )
  before <- options("digits", "OutDec")
  for (line in bad) {
    write_extra(p, good, line)
    expect_identical(
      said_error(init(p)),
      paste0(
        "v001_functions/expect_extra.R:7: the top level of an assertion file holds ",
        "functions and constants only. Move this code into a function, or into a file ",
        "of the analysis."
      ),
      label = line
    )
  }
  expect_identical(options("digits", "OutDec"), before)
})

test_that("an expect_<scenario>() in an analysis file stops, and the message names its file", {
  p <- local_project()
  from <- file.path(p$home, "v001_functions/expect_known.R")
  file.rename(from, file.path(p$home, "v001_functions/checks.R"))
  sourced <- init(p)
  expect_identical(
    said_error(scenarios(sourced$CFG)),
    paste0(
      "expect_known() is not in an assertion file, so the analysis can see it. Move it to ",
      "v001_functions/expect_known.R."
    )
  )
})

test_that("a name in an analysis file and in an assertion file stops, and the message names both files", {
  p <- local_project()
  write_extra(p, "double_it <- function(x) return(100)")
  expect_identical(
    said_error(init(p)),
    paste0(
      "v001_functions/double_it.R and v001_functions/expect_extra.R both define double_it. ",
      "The analysis does not see an assertion file, so give one of the two another name."
    )
  )
})

test_that("a missing package of an assertion file or of the analysis stops, as before", {
  p <- local_project()
  for (name in c("expect_extra.R", "extra.R")) {
    file <- write_lines(
      p$home,
      file.path("v001_functions", name),
      "f <- function() return(pbnfakepkgxyz::f())"
    )
    expect_match(
      said_error(init(p)),
      "Missing packages: pbnfakepkgxyz",
      fixed = TRUE
    )
    unlink(file)
  }
})

test_that("get_expect() gives the function of a scenario, and names the files when there is none", {
  p <- local_project()
  local_clean_state()
  expect_error(
    get_expect("known"),
    "Call pbn::initialize_project() before pbn::get_expect().",
    fixed = TRUE
  )
  save_run(p, only = "known")
  rows <- get_expect("known")(read_results("v001", "known", home = p$home))
  expect_identical(rows$pass, c(TRUE, TRUE))
  expect_match(
    said_error(get_expect("other")),
    "No assertion file defines expect_other(). The assertion files are expect.R and",
    fixed = TRUE
  )
  expect_error(get_expect(1), "`scenario` must be one scenario")
})

test_that("a change of a constant of an assertion file in place is a failed assertion, and the test of the assertions puts it back", {
  p <- local_project()
  write_extra(p, "truths <- data.table::data.table(a = c(1.5, 2.5))")
  body <- function(when) {
    write_lines(
      p$home,
      "v001_functions/expect_known.R",
      c(
        "expect_known <- function(results) {",
        "  x <- results$models$estimate[2]",
        paste0(
          "  if (",
          when,
          ") data.table::set(truths, j = \"a\", value = 9)"
        ),
        "  return(data.frame(assertion = \"a\", expected = 1.25, observed = x,",
        "    pass = isTRUE(all.equal(x, 1.25))))",
        "}"
      )
    )
  }
  body("TRUE")
  run <- save_run(p, only = "known")
  expect_true(any(grepl(
    "expect_known() changed truths",
    run$out,
    fixed = TRUE
  )))
  # Only the numbers that the test changes lead to the change of the constant.
  body("!isTRUE(all.equal(x, 1.25))")
  run <- save_run(p, only = "known")
  expect_s3_class(run$err, "data.frame")
  expect_identical(state$assertions$truths$a, c(1.5, 2.5))
  file <- file.path(p$home, "results/v001/known/results.qs2")
  expect_identical(
    qs2::qs_read(file)$manifest$estimates_checked,
    c(table1 = "not_checked", models = "checked")
  )
})

test_that("on the server, the code of the assertion files is below that of the analysis", {
  p <- local_project()
  write_extra(
    p,
    "truth <- 5",
    "expect_real <- function(results) return(c(truth, CFG$n))"
  )
  init_server(p)
  utils::capture.output(file <- to_one_file())
  exprs <- parse(file)
  call <- Filter(
    function(e) return(identical(e[[1]], quote(pbn::initialize_project))),
    as.list(exprs)
  )
  made <- eval(call[[1]]$generated)
  expect_true("double_it" %in% assigned_names(made$code[-1]))
  expect_identical(
    assigned_names(made$assertions[-1]),
    c("truth", "expect_real")
  )
  # The copies hold each file, with the functions of the fake scenarios.
  expect_true("v001_functions/expect_known.R" %in% names(made$files))

  made$code <- quote({
    CFG <- list(n = 1)
    fit <- function() return(truth)
  })
  server <- file.path(p$root, "server")
  dir.create(server)
  local_clean_state()
  env <- new.env(parent = globalenv())
  start <- function() {
    suppressMessages(initialize_project(
      "v001",
      server,
      p$data_default,
      env = env,
      generated = made
    ))
  }
  # The file MAY run twice in one R session.
  start()
  start()
  expect_error(env$fit(), "object 'truth' not found")
  expect_identical(get_expect("real")(NULL), c(5, 1))
})
