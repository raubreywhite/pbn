# The assertion files of the functions folder: expect.R and expect_*.R. initialize_project()
# sources them into an environment below that of the project. So an assertion sees CFG and
# the analysis functions, and the analysis sees no name that an assertion file defines.

assertion_pattern <- "^expect(_.*)?\\.[rR]$"

# TRUE for each assertion file of `files`, the values of sourcing_order().
is_assertion_file <- function(files) {
  return(grepl(assertion_pattern, basename(files)))
}

# Checks and sources the .R files of the functions folder of `version` in `home`: the
# analysis into `env`, and the assertions into a new environment, which it returns.
source_functions <- function(home, version, env, packages_missing_ok) {
  files <- sourcing_order(home, version)
  own <- is_assertion_file(files)
  check_assertion_files(home, files[own])
  names <- lapply(file.path(home, files), function(f) {
    return(assigned_names(parse(f, keep.source = FALSE)))
  })
  check_one_group(files, names, own)
  # org checks the packages that the files name, and sources each file of a folder. So it
  # gets the lines of the files as comments, and pbn sources the files.
  folder <- tempfile("pbn_packages_")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  lines <- unlist(lapply(file.path(home, files), readLines, warn = FALSE))
  writeLines(paste("#", lines), file.path(folder, "lines.R"), useBytes = TRUE)
  suppressMessages(org::initialize_project(
    env = env,
    home = home,
    folders_to_be_sourced = folder,
    source_folders_absolute = TRUE,
    max_loc_per_file = Inf,
    packages_missing_ok = packages_missing_ok
  ))
  for (f in files[!own]) {
    source(file.path(home, f), local = env)
  }
  assertions <- assertion_env(env, unlist(names[own]))
  for (f in files[own]) {
    source(file.path(home, f), local = assertions)
  }
  return(assertions)
}

# A new environment below `env` for the assertions. Stops when `env` or the workspace that
# it sees has one of `names`, the names that the assertion files define, because the
# analysis could then use an old value and give no error.
assertion_env <- function(env, names) {
  seen <- c(env, if (identical(parent.env(env), globalenv())) globalenv())
  for (e in seen) {
    left <- names[vapply(
      names,
      exists,
      logical(1),
      envir = e,
      inherits = FALSE
    )]
    if (length(left) > 0) {
      stop(
        "An assertion file defines ",
        left[1],
        ", and an object with this name is there already. An earlier version of the ",
        "code, a person or an analysis file made it, so the analysis could use it. ",
        "Restart R, or call rm(",
        left[1],
        "), and run the script again.",
        call. = FALSE
      )
    }
  }
  return(new.env(parent = env))
}

# Removes from `env` the objects that the last initialize_project() of this R session
# sourced into it, `earlier`, the list with its `env` and `sourced_at`. An object that a
# person assigned since then has another address, and stays.
remove_earlier <- function(env, earlier) {
  if (!identical(earlier$env, env)) {
    return(invisible(NULL))
  }
  now <- object_addresses(env)
  now <- now[names(now) %in% setdiff(names(earlier$sourced_at), ".Random.seed")]
  rm(list = names(now)[now == earlier$sourced_at[names(now)]], envir = env)
  return(invisible(NULL))
}

# The names that the top-level assignments of the expressions `exprs` define.
assigned_names <- function(exprs) {
  hit <- vapply(as.list(exprs), is_name_assignment, logical(1))
  return(vapply(
    as.list(exprs)[hit],
    function(e) return(as.character(e[[2]])),
    character(1)
  ))
}

# TRUE when the expression `e` assigns to one name with <- or =.
is_name_assignment <- function(e) {
  return(
    is.call(e) &&
      (identical(e[[1]], as.name("<-")) || identical(e[[1]], as.name("="))) &&
      (is.symbol(e[[2]]) || is.character(e[[2]]))
  )
}

# Stops when an analysis file and an assertion file of `files` define one name. `names`
# holds the names of each file, and `own` is TRUE for an assertion file.
check_one_group <- function(files, names, own) {
  for (name in unlist(names[own])) {
    has <- vapply(names, function(n) return(name %in% n), logical(1))
    if (any(has & !own)) {
      stop(
        files[has & !own][1],
        " and ",
        files[has & own][1],
        " both define ",
        name,
        ". The analysis does not see an assertion file, so give one of the two ",
        "another name.",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# The functions that the expression of a constant of an assertion file can call. None of
# them changes the R session.
constant_calls <- c(
  c(
    "(",
    "[",
    "[[",
    "$",
    ":",
    "c",
    "list",
    "data.frame",
    "data.table::data.table"
  ),
  c(
    "+",
    "-",
    "*",
    "/",
    "^",
    "%%",
    "%/%",
    "==",
    "!=",
    "<",
    ">",
    "<=",
    ">=",
    "&",
    "|"
  ),
  c("abs", "exp", "log", "log2", "log10", "sqrt", "floor", "ceiling", "cumsum"),
  c("min", "max", "range", "sum", "prod"),
  c(
    "rep",
    "seq",
    "seq_len",
    "names",
    "unlist",
    "setNames",
    "stats::setNames",
    "length"
  ),
  c("!", "mean", "round", "signif", "paste", "paste0", "as.Date", "matrix"),
  c(
    "plogis",
    "qlogis",
    "qnorm",
    "stats::plogis",
    "stats::qlogis",
    "stats::qnorm"
  )
)

# TRUE when the code `x` is a constant: a literal, a name, function(...), or a call of
# constant_calls with constants.
is_constant_code <- function(x) {
  if (!is.call(x) || identical(x[[1]], as.name("function"))) {
    return(TRUE)
  }
  head <- gsub("`", "", paste(deparse(x[[1]]), collapse = ""), fixed = TRUE)
  parts <- as.list(x)[-1]
  empty <- vapply(parts, identical, logical(1), quote(expr = ))
  return(
    head %in%
      constant_calls &&
      all(vapply(parts[!empty], is_constant_code, logical(1)))
  )
}

# Stops when the top level of an assertion file `files` in `home` holds other code than the
# assignment of a function or a constant. Such code could change the R session of the
# analysis.
check_assertion_files <- function(home, files) {
  for (f in files) {
    exprs <- parse(file.path(home, f), keep.source = TRUE)
    ok <- vapply(
      as.list(exprs),
      function(e) return(is_name_assignment(e) && is_constant_code(e[[3]])),
      logical(1)
    )
    if (!all(ok)) {
      stop(
        f,
        ":",
        as.integer(attr(exprs, "srcref")[!ok][[1]])[1],
        ": the top level of an assertion file holds functions and constants only. ",
        "Move this code into a function, or into a file of the analysis.",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# The function expect_<scenario>() of the assertion files, or NULL. Stops when an analysis
# file defines it.
expect_function <- function(scenario) {
  name <- paste0("expect_", scenario)
  find <- function(env) {
    return(get0(name, envir = env, mode = "function", inherits = FALSE))
  }
  fn <- find(state$assertions)
  if (is.null(fn) && !is.null(find(state$env))) {
    stop(
      name,
      "() is not in an assertion file, so the analysis can see it. Move it to ",
      state$version,
      "_functions/",
      name,
      ".R.",
      call. = FALSE
    )
  }
  return(fn)
}

#' Get the assertions of one scenario at the console
#'
#' `get_expect()` returns the function `expect_<scenario>()` of the project. The functions of
#' `expect.R` and `expect_*.R` are not in the workspace, so this is the way to call one by
#' hand.
#'
#' @param scenario The scenario, for example `"known"`.
#' @details
#' Call [initialize_project()] first. After a change of an assertion file, call it again.
#'
#' ```
#' expect <- pbn::get_expect("known")
#' expect(pbn::read_results("v001", scenario = "known"))
#' ```
#'
#' The functions and the constants of the assertion files are in `environment(expect)`.
#' [read_results()] stops on results with a failed assertion. Read such results with
#' `qs2::qs_read("results/v001/known/results.qs2")`.
#' @return The function.
#' @family checks of fake scenarios
#' @seealso [initialize_project()], section The assertion files.
#' @export
get_expect <- function(scenario) {
  check_state("get_expect")
  if (!is_scenario_name(scenario)) {
    stop(
      "`scenario` must be one scenario, for example \"known\".",
      call. = FALSE
    )
  }
  fn <- expect_function(scenario)
  if (is.null(fn)) {
    stop(
      "No assertion file defines expect_",
      scenario,
      "(). The assertion files are expect.R and expect_*.R in ",
      state$version,
      "_functions/.",
      call. = FALSE
    )
  }
  return(fn)
}
