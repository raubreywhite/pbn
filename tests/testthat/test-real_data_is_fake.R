# real_data_is_fake(): TRUE while the scenario "real" runs on fake real
# data, and the argument packages_missing_ok of initialize_project().

# The run script of `p` as a one-file project: its call
# pbn::initialize_project() gives the paths of the server, and `extra`,
# code of more arguments. The last line of the run script writes into
# real/, so it goes.
make_one_file_script <- function(p, extra = "") {
  file <- file.path(p$home, "v001_run.R")
  lines <- readLines(file)
  i <- init_line(lines)
  lines[i] <- sub(
    "\\)\\)$",
    paste0(
      "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\")",
      extra,
      ")"
    ),
    lines[i]
  )
  writeLines(lines[-length(lines)], file)
  return(invisible(p))
}

# _cfg.R of `p` with the line that reads real_data_is_fake() at the top
# level, as a project does to choose a setting.
add_cfg_flag <- function(p) {
  write_lines(
    p$home,
    "v001_functions/_cfg.R",
    c(cfg_lines(), "CFG$n_impute <- if (pbn::real_data_is_fake()) 2L else 20L")
  )
  return(invisible(p))
}

# initialize_project() of `p` in this R session with the arguments `...`.
# Returns the environment of the functions folder.
init_flag <- function(p, ..., env = parent.frame()) {
  local_clean_state(env)
  sourced <- new.env(parent = globalenv())
  suppressMessages(initialize_project(
    "v001",
    p$home,
    p$data_default,
    env = sourced,
    ...
  ))
  return(sourced)
}

test_that("real_data_is_fake() stops before an initialize_project() of the R session", {
  local_clean_state()
  expect_error(
    real_data_is_fake(),
    "Call pbn::initialize_project() before pbn::real_data_is_fake().",
    fixed = TRUE
  )
})

test_that("the installed pbn exports real_data_is_fake()", {
  skip_if_pbn_not_installed()
  # A new R session loads the installed pbn, whose NAMESPACE file decides the
  # exports. load_all() exports every function, so it cannot see this.
  exports <- callr::r(function() return(getNamespaceExports("pbn")))
  expect_true("real_data_is_fake" %in% exports)
  said <- callr::r(function() {
    return(tryCatch(pbn::real_data_is_fake(), error = conditionMessage))
  })
  expect_identical(
    said,
    "Call pbn::initialize_project() before pbn::real_data_is_fake()."
  )
})

test_that("real_data_is_fake() is TRUE in a one-file project on its own computer, also in a top-level _cfg.R", {
  p <- local_project()
  add_cfg_flag(p)
  make_one_file_script(p)
  sourced <- NULL
  # _cfg.R calls real_data_is_fake() while org sources it, so the value MUST
  # be set before the source.
  expect_no_error(
    sourced <- init_flag(
      p,
      one_file_home = "N:/x",
      one_file_folders = c(main = "N:/d")
    )
  )
  expect_identical(real_data_is_fake(), TRUE)
  expect_identical(sourced$CFG$n_impute, 2L)
})

test_that("real_data_is_fake() is TRUE with fake_real_data = TRUE, and FALSE in a project with neither", {
  p <- local_project()
  add_cfg_flag(p)
  sourced <- NULL
  expect_no_error(sourced <- init_flag(p, fake_real_data = TRUE))
  expect_identical(real_data_is_fake(), TRUE)
  expect_identical(sourced$CFG$n_impute, 2L)
  sourced <- NULL
  expect_no_error(sourced <- init_flag(p))
  expect_identical(real_data_is_fake(), FALSE)
  expect_identical(sourced$CFG$n_impute, 20L)
})

# The call of the file of to_one_file(): `generated`, and no option of the
# run of check_one_file().
init_generated <- function(env = parent.frame()) {
  home <- tempfile("pbnserver")
  dir.create(home)
  withr::defer(unlink(home, recursive = TRUE), envir = env)
  local_clean_state(env)
  sourced <- new.env(parent = globalenv())
  suppressMessages(initialize_project(
    "v001",
    home,
    c(main = file.path(home, "data")),
    env = sourced,
    generated = list(
      project = "project",
      source_md5 = c(v001_run.R = strrep("0", 32)),
      code = quote({
        CFG <- list(n_impute = if (pbn::real_data_is_fake()) 2L else 20L)
      }),
      assertions = quote({
      }),
      files = embedded_texts()
    )
  ))
  return(sourced)
}

test_that("real_data_is_fake() is FALSE in the file of to_one_file() on the server, also in its code", {
  withr::local_options(pbn.one_file_check_fake = NULL)
  sourced <- init_generated()
  expect_identical(real_data_is_fake(), FALSE)
  expect_identical(sourced$CFG$n_impute, 20L)
})

test_that("real_data_is_fake() in the file of to_one_file() is the value that the run of check_one_file() carries", {
  withr::local_options(pbn.one_file_check_fake = TRUE)
  sourced <- init_generated()
  expect_identical(real_data_is_fake(), TRUE)
  expect_identical(sourced$CFG$n_impute, 2L)
})

test_that("the file of to_one_file() holds no packages_missing_ok, also when the run script gives it", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/server_only.R",
    "read_server <- function(f) return(pbnfakepkgxyz::qread(f))"
  )
  make_one_file_script(p, ", packages_missing_ok = \"pbnfakepkgxyz\"")
  init_flag(
    p,
    one_file_home = "N:/x",
    one_file_folders = c(main = "N:/d"),
    packages_missing_ok = "pbnfakepkgxyz"
  )
  utils::capture.output(file <- to_one_file())
  one <- readLines(file.path(p$home, "v001_one_file.R"))
  expect_true(any(grepl("^pbn::initialize_project\\($", one)))
  expect_false(any(grepl("packages_missing_ok", one, fixed = TRUE)))
})

test_that("initialize_project() gives packages_missing_ok to org: a declared missing package does not stop it, and an undeclared one does", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/server_only.R",
    "read_server <- function(f) return(pbnfakepkgxyz::qread(f))"
  )
  sourced <- NULL
  expect_no_error(
    sourced <- init_flag(p, packages_missing_ok = "pbnfakepkgxyz")
  )
  expect_true(is.function(sourced$read_server))
  expect_error(
    init_flag(p),
    "Missing packages: pbnfakepkgxyz",
    fixed = TRUE
  )
  # The call that stopped leaves no value.
  expect_error(
    real_data_is_fake(),
    "Call pbn::initialize_project() before pbn::real_data_is_fake().",
    fixed = TRUE
  )
})

test_that("check_one_file() passes on a one-file project whose _cfg.R reads real_data_is_fake(), and both runs see TRUE", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_one_file_files(p)
  # Zeta.R tests the order of org, and its capital letter is a FAIL of
  # lower_case_names.
  unlink(file.path(p$home, "v001_functions", "Zeta.R"))
  add_cfg_flag(p)
  write_lines(
    p$home,
    "v001_functions/analyses.R",
    sub(
      "^  return\\(pbn::table1\\(data\\$d, by = \"g\", vars = CFG\\$vars\\)\\)$",
      "  t1 <- pbn::table1(data$d, by = \"g\", vars = CFG$vars)\n  t1$n_impute <- CFG$n_impute\n  return(t1)",
      analysis_lines()
    )
  )
  make_one_file_script(p)
  res <- run_script(p$home)
  expect_identical(res$status, 0L, info = res$stdout)
  file <- file.path(p$home, "results/v001", "fake", "results.qs2")
  seen <- if (file.exists(file)) unique(qs2::qs_read(file)$table1$n_impute)
  # The value of the run of the project: 2 is TRUE.
  expect_identical(seen, 2L)
  init_server(p)
  expect_identical(real_data_is_fake(), TRUE)
  utils::capture.output(to_one_file())
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_true(ok, label = paste(out, collapse = "\n"))
  expect_match(out, "^PASS: ", all = FALSE)
})
