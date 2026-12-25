#' Run a version and check the project
#'
#' `verify()` runs `<version>_run.R` in a new R session, and then checks the
#' project with the rules of [check_all()]. It prints a short verdict:
#' the exit status of the run, each scenario checked and each one missing,
#' each failed assertion of `check.csv`, and each FAIL and WARN finding.
#'
#' @param version The version, `"v"` and three digits, for example `"v001"`.
#' @param home The project folder. The run script runs with it as the
#'   working directory, as `Rscript v001_run.R` does when you start it there.
#' @details
#' The new R session is that of `callr::rscript()`, with the library paths
#' of this session. The output of the run shows as it comes.
#'
#' `verify()` reads only the `check.csv` files of this run. These are the
#' files `results/<version>/<scenario>/check.csv` that changed at or after
#' the start of the run. Before the run starts, `verify()` waits for the
#' next whole second, up to 1 second, and that second is the start. So a
#' `check.csv` of an earlier run is older than the start, also on a file
#' system that keeps the time of a change in whole seconds. The failed
#' assertions are the rows of these files with a value of `pass` that is not
#' `TRUE`.
#'
#' [scenarios()] records the scenarios of `CFG$scenarios` in
#' `results/<version>/scenarios.csv` during the run, and `verify()` reads the
#' record of this run. These scenarios MUST have a check in this run:
#' - each scenario of `CFG$scenarios` other than `real` that has a function
#'   `expect_<scenario>()`. This holds also when the run script leaves it out
#'   with the argument `only` of [scenarios()].
#' - `real`, when the run wrote its results and there is an `expect_real()`.
#'
#' A scenario is missing when the run wrote no `check.csv` for it. It is also
#' missing when R cannot read the file, or when the file has no column `pass`
#' or no row. A fake
#' scenario without `expect_<scenario>()` does not change the verdict, and
#' `verify()` names it on a line of its own.
#'
#' The verdict is FAIL when one of these is true:
#' - the run ends with a status other than 0.
#' - the run wrote no `check.csv`. Then it checked no fake scenario, for
#'   example because it stopped before [save_results()].
#' - a scenario is missing.
#' - there is no record of this run that `verify()` can read, for example
#'   because the run stopped before [scenarios()].
#' - a `check.csv` of the run has a failed assertion.
#' - a rule of `check_all()` fails.
#'
#' Each reason other than the last holds at each level of the rule
#' `scenario_checks` in `pbn.yml`, also `off`.
#'
#' Else the verdict is PASS. The last line names each reason of a FAIL. A
#' PASS of a run that did not write `results/<version>/real/results.qs2`,
#' or `results/<version>/fake/results.qs2` in a one-file project, has the
#' last line
#' ``Verdict: PASS on the fake scenarios only. The scenario `real` did not run.``
#' When the manifest of these results has `fake = TRUE`, as in each
#' one-file project on its own computer, the last line is
#' ``Verdict: PASS on fake data only. The scenario `real` ran on fake real data.``
#' When R cannot read `fake` there, the last line says so. Each of these three is still
#' a PASS, and none of them counts as a run on real data. In a
#' non-interactive R session, `verify()` quits R with status 1 after a
#' verdict FAIL, as `check_all()` does.
#' @return Invisibly, a list with four elements. `status` is the exit
#'   status of the run. `assertions` is a data.frame of the failed
#'   assertions, with the columns `file`, `assertion`, `expected` and
#'   `observed`. `scenarios` is a data.frame with the columns `scenario`,
#'   `result` and `detail`. `result` is `"checked"`, `"missing"` or
#'   `"no function"`, and `detail` says why a scenario is not checked.
#'   `findings` holds the findings, as `check_all()` returns them.
#' @examplesIf interactive()
#' pbn::verify("v001")
#' @family checks
#' @export
verify <- function(version, home = ".") {
  result <- verify_result(version, home)
  cat(attr(result, "lines"), sep = "\n")
  if (!interactive() && identical(attr(result, "verdict"), "FAIL")) {
    quit(save = "no", status = 1)
  }
  attr(result, "lines") <- NULL
  attr(result, "verdict") <- NULL
  return(invisible(result))
}

# The argument of the run script that verify() gives.
verify_mark <- "--pbn-verify"

# The value of verify(), with the lines of its verdict as the attribute
# `lines` and the verdict, PASS or FAIL, as the attribute `verdict`. The
# tests read it without the quit().
verify_result <- function(version, home) {
  check_version(version)
  script <- paste0(version, "_run.R")
  if (!file.exists(file.path(home, script))) {
    stop(
      "verify() needs ",
      script,
      " in ",
      home,
      ". Give the folder of the project as `home`.",
      call. = FALSE
    )
  }
  # An error in pbn.yml stops here, before the run.
  config_findings(home)
  start <- wait_for_next_second()
  run <- callr::rscript(
    normalizePath(file.path(home, script)),
    # check_after_run() then leaves the findings to verify().
    cmdargs = verify_mark,
    wd = home,
    show = TRUE,
    stderr = "2>&1",
    fail_on_status = FALSE
  )
  files <- run_check_files(home, version, start)
  real <- real_run_state(home, version, start)
  config <- configured_checks(home, version, start)
  scenarios <- checks_of_scenarios(home, version, files, real, config)
  missing <- scenarios[scenarios$result == "missing", , drop = FALSE]
  assertions <- failed_assertions(home, files)
  findings <- run_checks(home)
  open <- findings[findings$status %in% c("FAIL", "WARN"), , drop = FALSE]
  n_fail <- sum(open$status == "FAIL")
  reasons <- c(
    if (run$status != 0) paste("the run ended with status", run$status),
    if (length(files) == 0) "the run wrote no check.csv",
    config$fault,
    if (nrow(missing) > 0) {
      paste(
        "the run wrote no valid check of the",
        if (nrow(missing) == 1) "scenario" else "scenarios",
        and_list(missing$scenario)
      )
    },
    if (nrow(assertions) > 0) "an assertion failed",
    if (n_fail > 0) "a rule of check_all() failed"
  )
  verdict <- if (length(reasons) > 0) "FAIL" else "PASS"
  lines <- c(
    paste0(
      "verify(",
      version,
      "): ",
      script,
      " ended with status ",
      run$status,
      "."
    ),
    paste0(
      "check.csv files of this run: ",
      length(files),
      if (length(files) == 0) {
        ". The run wrote no check of a fake scenario."
      } else {
        "."
      }
    ),
    scenario_lines(scenarios, config),
    paste0("Failed assertions: ", nrow(assertions), "."),
    paste0(
      "  ",
      assertions$file,
      ": ",
      assertions$assertion,
      ": expected ",
      assertions$expected,
      ", observed ",
      assertions$observed,
      recycle0 = TRUE
    ),
    paste0(
      "check_all(): ",
      n_fail,
      " FAIL, ",
      sum(open$status == "WARN"),
      " WARN."
    ),
    trimws(paste0(
      open$status,
      "  ",
      open$rule,
      "  ",
      open$detail,
      recycle0 = TRUE
    )),
    verdict_line(verdict, reasons, real)
  )
  out <- list(
    status = run$status,
    assertions = assertions,
    scenarios = scenarios,
    findings = findings
  )
  attr(out, "lines") <- lines
  attr(out, "verdict") <- verdict
  return(out)
}

# The last line of verify(): the verdict, the reasons of a FAIL, and for a
# PASS whether the scenario real ran on real data in this run. `real` is the
# value of real_run_state().
verdict_line <- function(verdict, reasons, real) {
  if (verdict == "FAIL") {
    return(paste0("Verdict: FAIL, because ", and_list(reasons), "."))
  }
  return(switch(
    real,
    real = "Verdict: PASS",
    fake = paste(
      "Verdict: PASS on fake data only. The scenario `real` ran on fake real",
      "data."
    ),
    unclear = paste(
      "Verdict: PASS on the fake scenarios only. The results of the scenario",
      "`real` do not say whether its data are real."
    ),
    none = paste(
      "Verdict: PASS on the fake scenarios only. The scenario `real` did",
      "not run."
    )
  ))
}

# What this run says about the scenario real: "none" when it did not write
# results.qs2 of real in `home` at or after the time `since`, "fake" and
# "real" when manifest$fake is TRUE and FALSE, and "unclear" when R
# cannot read that value. Only "real" counts as a run on real data. The
# folder is real/, or fake/ in a one-file project, see scenario_dir().
real_run_state <- function(home, version, since) {
  file <- file.path(scenario_dir(version, "real", home), "results.qs2")
  if (!file.exists(file) || file.mtime(file) < since) {
    return("none")
  }
  fake <- tryCatch(
    qs2::qs_read(file)[["manifest"]][["fake"]],
    error = function(e) return(NULL)
  )
  if (isTRUE(fake)) {
    return("fake")
  }
  return(if (isFALSE(fake)) "real" else "unclear")
}

# The scenarios that this run configured, from the record that scenarios()
# wrote at or after the time `since`, see record_scenarios(). A list: `fake`,
# a logical vector named by each fake scenario of CFG$scenarios, TRUE when
# there is an expect_<scenario>(), `real`, whether there is an expect_real(),
# and `fault`, NULL or why there is no record of this run.
configured_checks <- function(home, version, since) {
  rel <- paste0("results/", version, "/", scenario_record_name)
  file <- file.path(home, rel)
  failed <- function(fault) {
    return(list(fake = logical(0), real = FALSE, fault = fault))
  }
  if (!file.exists(file) || file.mtime(file) < since) {
    return(failed("the run did not reach pbn::scenarios()"))
  }
  found <- read_scenario_record(file)
  if (is.null(found)) {
    return(failed(paste("pbn cannot read", rel)))
  }
  expect <- stats::setNames(found$expect, found$scenario)
  return(list(
    fake = expect[names(expect) != "real"],
    real = any(expect[names(expect) == "real"]),
    fault = NULL
  ))
}

# The record `file` of record_scenarios() as a data.frame, or NULL when R
# cannot read it, or when it does not say for one or more scenarios whether
# each has an expect_<scenario>().
read_scenario_record <- function(file) {
  found <- tryCatch(
    utils::read.csv(file, stringsAsFactors = FALSE),
    error = function(e) return(NULL)
  )
  ok <- is.data.frame(found) &&
    all(c("scenario", "expect") %in% names(found)) &&
    nrow(found) > 0 &&
    is.logical(found$expect) &&
    !anyNA(found$expect)
  return(if (ok) found else NULL)
}

# One row for each scenario of this run and of `config`, the value of
# configured_checks(), sorted by name: `scenario`, `result` and `detail`.
# `result` is "checked" for a valid check.csv among `files`, "no function"
# for a fake scenario with neither a file nor an expect_<scenario>(), and
# else "missing". `real` is the value of real_run_state().
checks_of_scenarios <- function(home, version, files, real, config) {
  needed <- c(
    names(config$fake)[config$fake],
    if (config$real && real != "none") "real"
  )
  every <- union(names(config$fake), needed)
  # relative to `home`, as `files` are.
  wanted <- file.path(
    paste0("results/", version),
    basename(scenario_dir(version, every, home)),
    "check.csv"
  )
  names(wanted) <- every
  other <- setdiff(files, wanted)
  names(other) <- basename(dirname(other))
  # In a one-file project the folder fake/ is the scenario real.
  own <- basename(scenario_dir(version, "real", home))
  names(other)[names(other) == own] <- "real"
  all <- c(wanted, other)
  out <- list(data.frame(
    scenario = character(0),
    result = character(0),
    detail = character(0)
  ))
  for (i in seq_along(all)) {
    s <- names(all)[i]
    f <- all[[i]]
    fault <- if (f %in% files) {
      check_csv_fault(read_check_csv(file.path(home, f)))
    } else {
      "the run did not write it"
    }
    result <- if (is.null(fault)) {
      "checked"
    } else if (f %in% files || s %in% needed) {
      "missing"
    } else {
      "no function"
    }
    out[[i + 1]] <- data.frame(
      scenario = s,
      result = result,
      detail = switch(
        result,
        checked = "",
        missing = paste0(f, ": ", fault),
        "no function" = paste0("there is no expect_", s, "()")
      )
    )
  }
  out <- do.call(rbind, out)
  out <- out[order(out$scenario, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  return(out)
}

# The lines of verify() that name each scenario checked and each one
# missing. `scenarios` is the value of checks_of_scenarios(), and `config`
# that of configured_checks().
scenario_lines <- function(scenarios, config) {
  of <- function(result) {
    return(scenarios[scenarios$result == result, , drop = FALSE])
  }
  names_or_none <- function(x) {
    return(if (nrow(x) == 0) "none" else paste(x$scenario, collapse = ", "))
  }
  missing <- of("missing")
  no_function <- of("no function")
  return(c(
    paste0("Scenarios checked: ", names_or_none(of("checked")), "."),
    paste0("Scenarios missing: ", names_or_none(missing), "."),
    paste0("  ", missing$scenario, ": ", missing$detail, recycle0 = TRUE),
    if (!is.null(config$fault)) {
      paste0(
        "  pbn does not know each scenario of CFG$scenarios, because ",
        config$fault,
        "."
      )
    },
    if (nrow(no_function) > 0) {
      paste0(
        "Scenarios without expect_<scenario>(), so without a check: ",
        names_or_none(no_function),
        "."
      )
    }
  ))
}

# The files results/<version>/<scenario>/check.csv in `home` that changed at
# or after the time `since`, relative to `home` and sorted in the C locale.
run_check_files <- function(home, version, since) {
  folder <- paste0("results/", version)
  files <- list.files(
    file.path(home, folder),
    pattern = "^check\\.csv$",
    recursive = TRUE
  )
  files <- file.path(
    folder,
    files[dirname(files) != "." & !grepl("/", dirname(files), fixed = TRUE)]
  )
  fresh <- file.mtime(file.path(home, files)) >= since
  return(sort(files[fresh], method = "radix"))
}

# The rows of the check.csv files `files`, relative to `home`, with a value
# of pass that is not TRUE, as a data.frame with `file`, `assertion`,
# `expected` and `observed`, all text. A file with a check_csv_fault() gives
# no row here: checks_of_scenarios() makes its scenario missing.
failed_assertions <- function(home, files) {
  out <- list(data.frame(
    file = character(0),
    assertion = character(0),
    expected = character(0),
    observed = character(0)
  ))
  for (f in files) {
    found <- read_check_csv(file.path(home, f))
    if (!is.null(check_csv_fault(found))) {
      next
    }
    bad <- !found$pass %in% TRUE
    out[[f]] <- data.frame(
      file = rep(f, sum(bad)),
      assertion = csv_column(found, "assertion")[bad],
      expected = csv_column(found, "expected")[bad],
      observed = csv_column(found, "observed")[bad]
    )
  }
  return(do.call(rbind, unname(out)))
}

# The check.csv `file` as a data.frame of text with `pass` as TRUE or FALSE,
# or NULL when R cannot read it. See check_csv_fault() for a file that
# checks nothing.
read_check_csv <- function(file) {
  found <- tryCatch(
    utils::read.csv(file, stringsAsFactors = FALSE, colClasses = "character"),
    error = function(e) return(NULL)
  )
  if ("pass" %in% names(found)) {
    found$pass <- found$pass == "TRUE"
  }
  return(found)
}

# The column `name` of the data.frame `x` as text, or NA for each row when
# `x` has no such column.
csv_column <- function(x, name) {
  if (!name %in% names(x)) {
    return(rep(NA_character_, nrow(x)))
  }
  return(as.character(x[[name]]))
}

# Waits until the next whole second, plus 10 ms, and returns that second as
# a POSIXct. Each file that changed before the call then has a time of
# change before the value, also on a file system with whole seconds. Each
# file that changes after the call has a time at or after it.
wait_for_next_second <- function() {
  now <- as.numeric(Sys.time())
  start <- floor(now) + 1
  Sys.sleep(start - now + 0.01)
  return(as.POSIXct(start, origin = "1970-01-01"))
}
