# The rules frozen_versions_unchanged, no_cross_version_reads and
# no_escape_hatches, freeze_version() and verify(). The rules
# readme_and_changelog, changelog_with_code and comment_share are in
# test-rules_changelog.R.

# The findings of the rule `rule` in the project in `home`.
rule_rows <- function(home, rule) {
  found <- project_findings(home)
  return(found[found$rule == rule, c("status", "path", "detail")])
}

# A second version v002 of the project in `home`, with the run script
# `run` after its initialize_project() line and the functions file
# v002_functions/f.R with the lines `fun`.
add_v002 <- function(
  home,
  run = character(0),
  fun = "f <- function() return(1)"
) {
  # Each version but the newest MUST be frozen.
  freeze_version("v001", home)
  write_lines(
    home,
    "v002_run.R",
    c(
      "pbn::initialize_project(version = \"v002\", home = \".\", folders = c(main = \"x\"))",
      run,
      "pbn::make_outputs(scenarios)"
    )
  )
  write_lines(home, "v002_functions/f.R", fun)
  cat("\n## v002\n", file = file.path(home, "CHANGELOG.md"), append = TRUE)
  return(invisible(home))
}

test_that("no_local_copy_of_pbn_function fails a local verify() and freeze_version()", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/verify.R",
    c(
      "verify <- function(x) return(x)",
      "freeze_version <- function(x) return(x)"
    )
  )
  expect_identical(
    rule_rows(p$home, "no_local_copy_of_pbn_function")$detail,
    with_fix(
      "no_local_copy_of_pbn_function",
      "v001_functions/verify.R: defines verify, freeze_version, a pbn export"
    )
  )
})

test_that("freeze_version writes the md5 of the run script and of each file under the functions folder, sorted, in the format of md5sum", {
  p <- local_project()
  write_lines(p$home, "v001_functions/sub/deep.txt", "x")
  write_lines(p$home, "v001_functions/.hidden", "x")
  write_lines(p$home, "v002_functions/other.R", "x")
  expect_identical(freeze_version("v001", p$home), "v001_frozen.md5")
  lines <- readLines(file.path(p$home, "v001_frozen.md5"))
  paths <- c(
    "v001_functions/.hidden",
    "v001_functions/_cfg.R",
    "v001_functions/analyses.R",
    "v001_functions/double_it.R",
    "v001_functions/expect_known.R",
    "v001_functions/expect_null.R",
    "v001_functions/get_data.R",
    "v001_functions/sub/deep.txt",
    "v001_run.R"
  )
  # The md5 of an .R file is that of its text with LF line ends, and the
  # project has CR LF line ends on Windows. The other files keep their bytes.
  md5 <- vapply(
    file.path(p$home, paths),
    function(f) {
      if (!endsWith(f, ".R")) {
        return(unname(tools::md5sum(f)))
      }
      tmp <- withr::local_tempfile()
      writeBin(charToRaw(paste0(readLines(f), "\n", collapse = "")), tmp)
      return(unname(tools::md5sum(tmp)))
    },
    character(1),
    USE.NAMES = FALSE
  )
  expect_identical(lines, paste0(md5, "  ", paths))
  bytes <- readBin(file.path(p$home, "v001_frozen.md5"), "raw", 10000)
  expect_false(as.raw(13) %in% bytes)
  expect_error(
    freeze_version("v002", p$home),
    "freeze_version() needs v002_run.R and v002_functions/ in ",
    fixed = TRUE
  )
  expect_error(freeze_version("1", p$home), "`version` must be")
})

test_that("frozen_versions_unchanged passes a frozen version without a change, and a change of another version", {
  p <- local_project()
  expect_identical(
    rule_rows(p$home, "frozen_versions_unchanged")$detail,
    paste(
      "every version but the newest has a vNNN_frozen.md5, and no file of a",
      "frozen version changed after pbn::freeze_version()"
    )
  )
  add_v002(p$home)
  write_lines(p$home, "v002_functions/g.R", "g <- function() return(2)")
  write_lines(p$home, "adhoc/notes.R", "x <- 1")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(
    found[found$rule == "frozen_versions_unchanged", "status"],
    "PASS"
  )
  expect_rule_green("frozen_versions_unchanged", found)
  # The file of freeze_version() is in the house layout.
  expect_identical(found[found$rule == "unknown_path", "status"], "PASS")
})

test_that("frozen_versions_unchanged fails each version but the newest without its vNNN_frozen.md5, also after a delete, with the fix to freeze it", {
  p <- local_project()
  add_v002(p$home)
  write_lines(
    p$home,
    "v003_run.R",
    c(
      "pbn::initialize_project(version = \"v003\", home = \".\", folders = c(main = \"x\"))",
      "pbn::make_outputs(scenarios)"
    )
  )
  write_lines(p$home, "v003_functions/f.R", "f <- function() return(3)")
  cat("\n## v003\n", file = file.path(p$home, "CHANGELOG.md"), append = TRUE)
  # An agent deletes the file of v001 to get rid of a FAIL.
  unlink(file.path(p$home, "v001_frozen.md5"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "frozen_versions_unchanged")
  expect_rule_red("frozen_versions_unchanged", found)
  rows <- found[found$rule == "frozen_versions_unchanged", ]
  expect_identical(rows$path, c("v001_frozen.md5", "v002_frozen.md5"))
  expect_identical(
    rows$detail,
    c(
      paste0(
        "v001_frozen.md5: missing, and v001 is older than the newest version ",
        "v003. Fix: run pbn::freeze_version(\"v001\"), or restore ",
        "v001_frozen.md5 with git if it was deleted."
      ),
      paste0(
        "v002_frozen.md5: missing, and v002 is older than the newest version ",
        "v003. Fix: run pbn::freeze_version(\"v002\"), or restore ",
        "v002_frozen.md5 with git if it was deleted."
      )
    )
  )
  # The newest version needs no file.
  freeze_version("v001", p$home)
  freeze_version("v002", p$home)
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_false(file.exists(file.path(p$home, "v003_frozen.md5")))
})

test_that("frozen_versions_unchanged fails a changed, an added and a removed file of a frozen version, and names each file", {
  p <- local_project()
  freeze_version("v001", p$home)
  cat("x <- 2\n", file = file.path(p$home, "v001_run.R"), append = TRUE)
  write_lines(p$home, "v001_functions/new.R", "n <- function() return(1)")
  unlink(file.path(p$home, "v001_functions", "double_it.R"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "frozen_versions_unchanged")
  rows <- found[found$rule == "frozen_versions_unchanged", ]
  expect_identical(
    rows$path,
    c("v001_functions/double_it.R", "v001_functions/new.R", "v001_run.R")
  )
  expect_identical(
    rows$detail,
    with_fix(
      "frozen_versions_unchanged",
      paste0(
        c(
          "v001_functions/double_it.R: removed",
          "v001_functions/new.R: added",
          "v001_run.R: changed"
        ),
        " after pbn::freeze_version() wrote v001_frozen.md5"
      )
    )
  )
  expect_message(
    freeze_version("v001", p$home),
    paste0(
      "v001_frozen.md5 now records these changes as intended:\n",
      "  v001_functions/double_it.R: removed\n",
      "  v001_functions/new.R: added\n",
      "  v001_run.R: changed"
    ),
    fixed = TRUE
  )
  expect_identical(failed_rules(project_findings(p$home)), character(0))

  writeLines(
    c(readLines(file.path(p$home, "v001_frozen.md5")), "not a line"),
    file.path(p$home, "v001_frozen.md5")
  )
  expect_identical(
    rule_rows(p$home, "frozen_versions_unchanged")$detail,
    with_fix(
      "frozen_versions_unchanged",
      "v001_frozen.md5: line 8 is not \"<md5>  <path>\" of pbn::freeze_version()"
    )
  )
})

# Writes the lines of the file `file` again, each with the line end `eol`.
write_line_ends <- function(file, eol) {
  lines <- readLines(file)
  writeBin(charToRaw(paste0(lines, eol, collapse = "")), file)
  return(invisible(file))
}

test_that("frozen_versions_unchanged passes a frozen .R file with CR LF line ends and the same text, and fails a change of the text", {
  p <- local_project()
  files <- file.path(p$home, c("v001_run.R", "v001_functions/_cfg.R"))
  for (f in files) {
    write_line_ends(f, "\n")
  }
  freeze_version("v001", p$home)
  frozen <- readLines(file.path(p$home, "v001_frozen.md5"))
  before <- md5_of(files)
  for (f in files) {
    write_line_ends(f, "\r\n")
  }
  # The bytes of each file changed.
  expect_false(any(md5_of(files) == before))
  expect_identical(
    rule_rows(p$home, "frozen_versions_unchanged")$status,
    "PASS"
  )
  # The md5 of a file with CR LF line ends is that of the same text with LF.
  expect_silent(freeze_version("v001", p$home))
  expect_identical(readLines(file.path(p$home, "v001_frozen.md5")), frozen)

  cat("x <- 2\r\n", file = file.path(p$home, "v001_run.R"), append = TRUE)
  expect_identical(
    rule_rows(p$home, "frozen_versions_unchanged")$detail,
    with_fix(
      "frozen_versions_unchanged",
      "v001_run.R: changed after pbn::freeze_version() wrote v001_frozen.md5"
    )
  )
})

test_that("frozen_versions_unchanged hashes each file that is not .R as its bytes, so CR LF line ends in a .csv or a .txt fail", {
  p <- local_project()
  files <- c("v001_functions/lookup.csv", "v001_functions/notes.txt")
  write_lines(p$home, files[1], c("code,label", "1,a", "2,b"))
  write_lines(p$home, files[2], c("first line", "second line"))
  for (f in file.path(p$home, files)) {
    write_line_ends(f, "\n")
  }
  freeze_version("v001", p$home)
  expect_identical(
    rule_rows(p$home, "frozen_versions_unchanged")$status,
    "PASS"
  )
  for (f in file.path(p$home, files)) {
    write_line_ends(f, "\r\n")
  }
  expect_identical(
    rule_rows(p$home, "frozen_versions_unchanged")$detail,
    with_fix(
      "frozen_versions_unchanged",
      paste0(
        files,
        ": changed after pbn::freeze_version() wrote v001_frozen.md5"
      )
    )
  )
})

test_that("no_escape_hatches warns on each call in a run script and a functions folder, with the file and the line", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/hatches.R",
    c(
      "f <- function(x) {",
      "  y <- suppressWarnings(as.numeric(x))",
      "  base::suppressMessages(message(\"a\"))",
      "  z <- try(log(-1), silent = TRUE)",
      "  `tryCatch`(stop(\"b\"), error = function(e) return(NULL))",
      "  withCallingHandlers(warning(\"c\"), warning = function(w) invokeRestart(\"muffleWarning\"))",
      "  return(y)",
      "}"
    )
  )
  cat(
    "r <- tryCatch(1, error = function(e) 2)\n",
    file = file.path(p$home, "v001_run.R"),
    append = TRUE
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  rows <- found[found$rule == "no_escape_hatches", ]
  expect_identical(rows$status, rep("WARN", 6))
  expect_rule_red("no_escape_hatches", found, level = "warn")
  n <- length(readLines(file.path(p$home, "v001_run.R")))
  expect_identical(
    rows$detail,
    with_fix(
      "no_escape_hatches",
      c(
        "v001_functions/hatches.R:2: suppressWarnings()",
        "v001_functions/hatches.R:3: suppressMessages()",
        "v001_functions/hatches.R:4: try()",
        "v001_functions/hatches.R:5: tryCatch()",
        "v001_functions/hatches.R:6: withCallingHandlers()",
        paste0("v001_run.R:", n, ": tryCatch()")
      )
    )
  )
  write_lines(
    p$home,
    "pbn.yml",
    c(
      house_line,
      "allow:",
      "  # The run script needs tryCatch() for a reason that pbn.yml states.",
      "  no_escape_hatches: [v001_run.R]"
    )
  )
  rows <- rule_rows(p$home, "no_escape_hatches")
  expect_identical(
    rows$detail[rows$path == "v001_run.R"],
    with_fix(
      "no_escape_hatches",
      paste0("v001_run.R:", n, ": tryCatch() (allowed)")
    )
  )
})

test_that("no_escape_hatches passes the words in a comment or a string, a variable named try, a call from another package and a file outside the version", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/words.R",
    c(
      "# tryCatch(x) and suppressWarnings(x) in a comment",
      "f <- function(try = 1) {",
      "  msg <- \"use tryCatch() or try()\"",
      "  tries <- try + 1",
      "  other::try(1)",
      "  return(tries)",
      "}"
    )
  )
  write_lines(p$home, "adhoc/explore.R", "x <- try(log(-1))")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(
    found[found$rule == "no_escape_hatches", c("status", "detail")],
    data.frame(
      status = "PASS",
      detail = paste(
        "neither the run script nor the functions folder of the newest version calls suppressWarnings(),",
        "suppressMessages(), try(), tryCatch() or withCallingHandlers()"
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_green("no_escape_hatches", found)
})

test_that("no_cross_version_reads fails each string that names another version, an item of one, or adhoc/, with the file and the line", {
  p <- local_project()
  add_v002(
    p$home,
    run = c(
      "old <- pbn::read_results(\"v001\")",
      "f <- pbn::folder(\"main\", \"results/v003\")"
    ),
    fun = c(
      "g <- function() {",
      "  source(\"../v001_functions/get_data.R\")",
      "  source(\"..\\\\v001_run.R\")",
      "  readRDS(\"results/v001/real/results.qs2\")",
      "  source(\"adhoc/helpers.R\")",
      "  return(file.path(\"..\", \"v001_cache_gitexclude\"))",
      "}"
    )
  )
  found <- project_findings(p$home)
  expect_identical(
    failed_rules(found),
    c("no_cross_version_reads", "no_absolute_paths")
  )
  rows <- found[found$rule == "no_cross_version_reads", ]
  expect_identical(rows$status, rep("FAIL", 7))
  expect_rule_red("no_absolute_paths", found)
  expect_rule_red("no_cross_version_reads", found)
  expect_identical(
    rows$detail,
    with_fix(
      "no_cross_version_reads",
      c(
        "v002_functions/f.R:2: \"../v001_functions/get_data.R\" names v001",
        "v002_functions/f.R:3: \"..\\\\v001_run.R\" names v001",
        "v002_functions/f.R:4: \"results/v001/real/results.qs2\" names v001",
        "v002_functions/f.R:5: \"adhoc/helpers.R\" names adhoc/",
        "v002_functions/f.R:6: \"v001_cache_gitexclude\" names v001",
        "v002_run.R:2: \"v001\" names v001",
        "v002_run.R:3: \"results/v003\" names v003"
      )
    )
  )
})

test_that("no_cross_version_reads passes the own version, a comment, a column such as v001_age, adhoc in a sentence and a file outside the versions", {
  p <- local_project()
  add_v002(
    p$home,
    run = c(
      "# results/v001/real and adhoc/ in a comment",
      "r <- pbn::read_results(\"v002\")",
      "x <- pbn::folder(\"main\", \"results/v002\")"
    ),
    fun = c(
      "g <- function(d) {",
      "  d$v001_age <- d[[\"v001_age\"]]",
      "  label <- \"an adhoc analysis of v001\"",
      "  n <- c(\"v1\", \"v10\", \"v001x\", \"version v001\", sprintf(\"v%03d\", 1))",
      "  return(file.path(\"..\", \"results/v002\"))",
      "}"
    )
  )
  write_lines(p$home, "adhoc/compare.R", "a <- pbn::read_results(\"v001\")")
  found <- project_findings(p$home)
  expect_identical(
    found[found$rule == "no_cross_version_reads", c("status", "detail")],
    data.frame(
      status = "PASS",
      detail = paste(
        "no string in the run script or the functions folder of the newest",
        "version names another version or adhoc/"
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_green("no_cross_version_reads", found)
  expect_identical(failed_rules(found), "no_absolute_paths")
})

test_that("verify() runs a passing version and gives the verdict PASS, with status 0, no failed assertion and no FAIL", {
  skip_if_pbn_not_installed()
  p <- local_project()
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 0L)
  expect_identical(nrow(res$assertions), 0L)
  expect_identical(
    names(res$assertions),
    c("file", "assertion", "expected", "observed")
  )
  expect_false(any(res$findings$status == "FAIL"))
  expect_identical(attr(res, "verdict"), "PASS")
  expect_identical(
    attr(res, "lines"),
    c(
      "verify(v001): v001_run.R ended with status 0.",
      "check.csv files of this run: 2.",
      "Scenarios checked: known, null.",
      "Scenarios missing: none.",
      "Failed assertions: 0.",
      "check_project(): 0 FAIL, 0 WARN.",
      "Verdict: PASS"
    )
  )
  expect_true(file.exists(file.path(
    p$home,
    "results/v001",
    "known",
    "check.csv"
  )))
})

test_that("verify() gives the verdict FAIL for a run with a failed assertion, with its status, the assertion and the FAIL of scenario_checks", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/expect_known.R",
    expect_known_lines(events_a = 3)
  )
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 1L)
  expect_identical(
    res$assertions,
    data.frame(
      file = "results/v001/known/check.csv",
      assertion = "events of x in group a",
      expected = "3",
      observed = "4"
    )
  )
  expect_identical(attr(res, "verdict"), "FAIL")
  fail <- res$findings[res$findings$status == "FAIL", ]
  expect_identical(fail$rule, "scenario_checks")
  expect_identical(
    attr(res, "lines"),
    c(
      "verify(v001): v001_run.R ended with status 1.",
      "check.csv files of this run: 2.",
      "Scenarios checked: known, null.",
      "Scenarios missing: none.",
      "Failed assertions: 1.",
      "  results/v001/known/check.csv: events of x in group a: expected 3, observed 4",
      "check_project(): 1 FAIL, 0 WARN.",
      paste0("FAIL  scenario_checks  ", fail$detail),
      paste0(
        "Verdict: FAIL, because the run ended with status 1, an assertion ",
        "failed and a rule of check_project() failed."
      )
    )
  )
})

test_that("verify() under Rscript prints the verdict and ends with status 1 after a FAIL, and 0 after a PASS", {
  skip_if_pbn_not_installed()
  p <- local_project()
  script <- file.path(p$root, "verify.R")
  writeLines("pbn::verify(\"v001\")", script)
  ok <- callr::rscript(
    script,
    wd = p$home,
    show = FALSE,
    fail_on_status = FALSE
  )
  ok_lines <- strsplit(ok$stdout, "\r?\n")[[1]]
  expect_identical(ok$status, 0L)
  expect_identical(ok_lines[length(ok_lines)], "Verdict: PASS")
  write_lines(
    p$home,
    "v001_functions/expect_known.R",
    expect_known_lines(events_a = 3)
  )
  bad <- callr::rscript(
    script,
    wd = p$home,
    show = FALSE,
    fail_on_status = FALSE
  )
  bad_lines <- strsplit(bad$stdout, "\r?\n")[[1]]
  expect_identical(bad$status, 1L)
  expect_true(startsWith(
    bad_lines[length(bad_lines)],
    "Verdict: FAIL, because "
  ))
  expect_true("Failed assertions: 1." %in% bad_lines)
})

# A run script for verify() that starts the project v001, calls scenarios()
# and then runs the lines `lines`. It needs no plan.
write_run <- function(home, lines) {
  return(write_lines(
    home,
    "v001_run.R",
    c(
      "pbn::initialize_project(version = \"v001\", home = \".\", folders = c(main = \"x\"))",
      "pbn::scenarios(CFG)",
      lines
    )
  ))
}

# R code that writes the check.csv of the scenario `scenario` with one
# assertion whose pass is `pass`.
check_csv_lines <- function(scenario, pass) {
  return(c(
    paste0(
      "dir.create(\"results/v001/",
      scenario,
      "\", recursive = TRUE, showWarnings = FALSE)"
    ),
    paste0(
      "utils::write.csv(data.frame(assertion = \"a\", expected = \"1\", ",
      "observed = \"2\", pass = ",
      pass,
      "), \"results/v001/",
      scenario,
      "/check.csv\", row.names = FALSE)"
    )
  ))
}

test_that("verify() gives FAIL for a failed assertion of this run also when scenario_checks is off and the run ends with status 0", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_lines(
    p$home,
    "pbn.yml",
    c(
      house_line,
      "rules:",
      "  scenario_checks: off",
      "  real_results_are_fake: off"
    )
  )
  write_run(
    p$home,
    c(check_csv_lines("known", "FALSE"), check_csv_lines("null", "TRUE"))
  )
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 0L)
  expect_false(any(res$findings$status == "FAIL"))
  expect_identical(res$assertions$file, "results/v001/known/check.csv")
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_identical(
    utils::tail(attr(res, "lines"), 1),
    "Verdict: FAIL, because an assertion failed."
  )
})

test_that("verify() reads only the check.csv files of this run, and passes a run whose own files pass", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_lines(
    p$home,
    "pbn.yml",
    c(
      house_line,
      "rules:",
      "  scenario_checks: warn",
      "  real_results_are_fake: off"
    )
  )
  # A failed check.csv of an earlier run, of a scenario that CFG no longer
  # has.
  old <- write_lines(
    p$home,
    "results/v001/old/check.csv",
    c(
      "\"assertion\",\"expected\",\"observed\",\"pass\"",
      "\"b\",\"1\",\"2\",FALSE"
    )
  )
  Sys.setFileTime(old, Sys.time() - 3600)
  write_run(
    p$home,
    c(check_csv_lines("known", "TRUE"), check_csv_lines("null", "TRUE"))
  )
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 0L)
  expect_identical(nrow(res$assertions), 0L)
  expect_identical(attr(res, "verdict"), "PASS")
  expect_identical(attr(res, "lines")[2], "check.csv files of this run: 2.")
  # The run wrote no real results, so the PASS covers the fake data only.
  expect_identical(
    utils::tail(attr(res, "lines"), 1),
    "Verdict: PASS on the fake scenarios only. The scenario `real` did not run."
  )
  # The old file is still a finding of check_project().
  expect_identical(
    res$findings$status[res$findings$rule == "scenario_checks"],
    "WARN"
  )
})

test_that("verify() gives FAIL for a run with status 0 that wrote no check.csv", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_pbn_yml(p$home, "rules:", "  real_results_are_fake: off")
  write_run(p$home, "x <- 1")
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 0L)
  expect_false(any(res$findings$status == "FAIL"))
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_identical(
    attr(res, "lines"),
    c(
      "verify(v001): v001_run.R ended with status 0.",
      "check.csv files of this run: 0. The run wrote no check of a fake scenario.",
      "Scenarios checked: none.",
      "Scenarios missing: known, null.",
      "  known: results/v001/known/check.csv: the run did not write it",
      "  null: results/v001/null/check.csv: the run did not write it",
      "Failed assertions: 0.",
      "check_project(): 0 FAIL, 0 WARN.",
      paste(
        "Verdict: FAIL, because the run wrote no check.csv and the run wrote",
        "no valid check of the scenarios known and null."
      )
    )
  )
})

test_that("verify() does not count a check.csv of an earlier run in the same second as its call", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_pbn_yml(p$home, "rules:", "  real_results_are_fake: off")
  write_run(p$home, "x <- 1")
  # Start at the beginning of a second, so that the call of verify_result()
  # below comes in the same second as the time of the old file.
  now <- as.numeric(Sys.time())
  Sys.sleep(ceiling(now) - now + 0.01)
  second <- floor(as.numeric(Sys.time()))
  old <- write_lines(
    p$home,
    "results/v001/known/check.csv",
    c(
      "\"assertion\",\"expected\",\"observed\",\"pass\"",
      "\"a\",\"1\",\"1\",TRUE"
    )
  )
  Sys.setFileTime(old, as.POSIXct(second, origin = "1970-01-01"))
  # The test proves the same-second case only when the call starts in that
  # second. Otherwise it would pass without the case, so it skips.
  if (floor(as.numeric(Sys.time())) != second) {
    skip(
      "the setup crossed a second boundary, so the call is not in the same second"
    )
  }
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(res$status, 0L)
  expect_identical(
    attr(res, "lines")[2],
    "check.csv files of this run: 0. The run wrote no check of a fake scenario."
  )
  expect_identical(
    utils::tail(attr(res, "lines"), 1),
    paste(
      "Verdict: FAIL, because the run wrote no check.csv and the run wrote",
      "no valid check of the scenarios known and null."
    )
  )
})

test_that("verify() stops without the run script", {
  p <- local_project()
  expect_error(
    verify_result("v002", p$home),
    "verify() needs v002_run.R in ",
    fixed = TRUE
  )
})
