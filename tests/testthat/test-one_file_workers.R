test_that("one_file_workers sets the workers of pbn::run_plan() in the file of to_one_file, and the header says where they come from", {
  p <- local_project()
  writeLines(
    run_script_lines("v001", p$data_default, workers = 18),
    file.path(p$home, "v001_run.R")
  )
  init_server(p, one_file_workers = 1L)
  utils::capture.output(file <- to_one_file())
  lines <- readLines(file)
  expect_true(any(lines == "r <- pbn::run_plan(p, workers = 1L)"))
  expect_false(any(grepl("workers = 18", lines, fixed = TRUE)))
  expect_true(any(
    lines ==
      "# Workers: pbn::run_plan() below runs with workers = 1L, from one_file_workers."
  ))
  expect_true(any(
    lines ==
      "# To change the number of workers, change one_file_workers in the run script."
  ))
})

test_that("one_file_workers adds the argument workers to a call of pbn::run_plan() without it", {
  p <- local_project()
  writeLines(
    run_script_lines("v001", p$data_default),
    file.path(p$home, "v001_run.R")
  )
  init_server(p, one_file_workers = 4L)
  utils::capture.output(file <- to_one_file())
  expect_true(any(readLines(file) == "r <- pbn::run_plan(p, workers = 4L)"))
})

test_that("to_one_file stops with one_file_workers when the run script has not exactly one call of pbn::run_plan()", {
  p <- local_project()
  writeLines(
    run_script_lines("v001", p$data_default, extra = "r2 <- pbn::run_plan(p)"),
    file.path(p$home, "v001_run.R")
  )
  init_server(p, one_file_workers = 1L)
  expect_error(to_one_file(), "exactly one call of pbn::run_plan\\(\\)")
})

test_that("initialize_project stops on one_file_workers that is not a whole number of 1 or more, or without the paths of the server", {
  p <- local_project()
  expect_error(init(p, one_file_workers = 1L), "one_file_home")
  expect_error(init_server(p, one_file_workers = 0), "one_file_workers")
  expect_error(init_server(p, one_file_workers = "1"), "one_file_workers")
  expect_error(init_server(p, one_file_workers = c(1, 2)), "one_file_workers")
})

test_that("the md5 of the run script leaves out a literal one_file_workers, and keeps one that is code", {
  base <- paste0(
    "pbn::initialize_project(version = \"v001\", home = \".\", ",
    "folders = c(main = \"d\"), one_file_home = \"N:/x\", ",
    "one_file_folders = c(main = \"N:/d\"))\n"
  )
  with <- sub("))\n", "), one_file_workers = 1L)\n", base, fixed = TRUE)
  code <- sub("))\n", "), one_file_workers = n)\n", base, fixed = TRUE)
  kept <- function(x) return(run_script_kept(charToRaw(x)))
  expect_identical(kept(with), kept(base))
  expect_false(identical(kept(code), kept(base)))
})

test_that("one_file_workers replaces workers given without a name, also before a named p", {
  p <- local_project()
  for (form in c(
    "pbn::run_plan(p, 18)",
    "pbn::run_plan(18, p = p)",
    "pbn::run_plan(p = p, workers = 18)"
  )) {
    lines <- run_script_lines("v001", p$data_default)
    lines[lines == "r <- pbn::run_plan(p)"] <- paste0("r <- ", form)
    writeLines(lines, file.path(p$home, "v001_run.R"))
    init_server(p, one_file_workers = 1L)
    utils::capture.output(file <- to_one_file())
    expect_true(
      any(readLines(file) == "r <- pbn::run_plan(p, workers = 1L)"),
      label = form
    )
  }
})

test_that("to_one_file stops with one_file_workers on a call of pbn::run_plan() without p, and on a call inside another call that it changes", {
  p <- local_project()
  lines <- run_script_lines("v001", p$data_default)
  lines[lines == "r <- pbn::run_plan(p)"] <- "r <- p |> pbn::run_plan()"
  writeLines(lines, file.path(p$home, "v001_run.R"))
  init_server(p, one_file_workers = 1L)
  expect_error(to_one_file(), "not through a pipe")
  lines <- run_script_lines("v001", p$data_default)
  lines[lines == "scenarios <- pbn::scenarios(CFG)"] <- ""
  lines[
    lines == "r <- pbn::run_plan(p)"
  ] <- "r <- pbn::run_plan(p, workers = length(scenarios <- pbn::scenarios(CFG)))"
  writeLines(lines, file.path(p$home, "v001_run.R"))
  init_server(p, one_file_workers = 1L)
  expect_error(to_one_file(), "inside another of them")
})
