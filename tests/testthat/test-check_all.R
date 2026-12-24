# check_all(): one run of the runner of checkit, pbn.yml, and the end of a session.

test_that("check_all() makes one call of checkit::check_folder(), which runs each rule once", {
  p <- local_project()
  calls <- 0
  given <- NULL
  run <- checkit::check_folder
  local_mocked_bindings(
    check_folder = function(...) {
      calls <<- calls + 1
      given <<- list(...)
      return(run(...))
    },
    .package = "checkit"
  )
  out <- capture.output(found <- check_all(p$home))
  expect_identical(calls, 1)
  expect_identical(names(given$rules), names(all_rules()))
  expect_identical(found$rule, names(all_rules()))
  expect_identical(names(found), c("rule", "status", "path", "detail"))
  expect_length(out, 60 + 2)
  expect_identical(
    out[1],
    "Rules: pbn_2026_12_22, 0 overrides, 0 allowed paths (pbn.yml)"
  )
})

test_that("check_all() and verify() get their findings from run_checks(), and verify() after the run", {
  skip_if_pbn_not_installed()
  p <- local_project()
  write_lines(p$home, "v001_run.R", "writeLines(\"x\", \"made_by_run.txt\")")
  run <- run_checks
  # Only this run_checks() has a rule unknown_path with these findings.
  local_mocked_bindings(run_checks = function(home, ..., rules = all_rules()) {
    rules$unknown_path <- checkit::rule(
      function(path, files) {
        return(project_row(
          "unknown_path",
          "WARN",
          "",
          paste("only run_checks() has this:", toString(dir(path, "made_by")))
        ))
      },
      "x",
      "y"
    )
    return(run(home, ..., rules = rules))
  })
  local_mocked_bindings(
    quit_r = function(status) return(invisible(NULL)),
    .package = "checkit"
  )
  line <- "WARN  unknown_path  only run_checks() has this: "
  out <- capture.output(check_all(p$home))
  expect_true(any(startsWith(out, line)), label = "the rule is in check_all()")
  out <- capture.output(res <- verify_result("v001", p$home))
  lines <- attr(res, "lines")
  expect_true(any(startsWith(lines, line)), label = "the rule is in verify()")
  expect_true(
    any(startsWith(lines, paste0(line, "made_by_run.txt"))),
    label = "verify() checks after the run"
  )
})

test_that("only run_checks() calls the runner of checkit", {
  runners <- c("check_folder", "folder_report", "folder_findings")
  ns <- asNamespace("pbn")
  names <- Filter(
    function(n) return(is.function(get(n, envir = ns))),
    ls(ns, all.names = TRUE)
  )
  calls <- names[vapply(
    names,
    function(n) return(any(runners %in% all.names(body(get(n, envir = ns))))),
    logical(1)
  )]
  expect_identical(calls, "run_checks")
})

test_that("check_all() quits a session that is not interactive with status 1 after a FAIL, and with 0 without one", {
  skip_if_pbn_not_installed()
  p <- local_project()
  script <- file.path(p$root, "check.R")
  writeLines("pbn::check_all()", script)
  check <- function() {
    return(callr::rscript(
      script,
      wd = p$home,
      show = FALSE,
      fail_on_status = FALSE
    ))
  }
  expect_identical(check()$status, 0L)
  write_lines(p$home, "adhoc/Notes.txt", "x")
  bad <- check()
  expect_identical(bad$status, 1L, label = "the status after a FAIL")
  expect_match(
    bad$stdout,
    "FAIL  lower_case_names  adhoc/Notes.txt",
    fixed = TRUE
  )
  write_pbn_yml(p$home, "rules:", "  lower_case_names: warn")
  expect_identical(check()$status, 0L)
})

# The error of project_findings() on a project whose pbn.yml holds the lines `...`.
yml_error <- function(...) {
  p <- local_project()
  write_lines(p$home, "pbn.yml", c(...))
  return(said_error(project_findings(p$home)))
}

test_that("a project without pbn.yml, or with the name of another set, stops check_all(), rules(), verify() and initialize_project()", {
  p <- local_project()
  want <- paste0(
    "There is no pbn.yml in ",
    p$home,
    ". Create it with this one line:\n\nextends: pbn_2026_12_22\n\n",
    "The line names the house rules of pbn::check_all(). ",
    "?pbn::check_all tells how pbn.yml changes them."
  )
  file.remove(file.path(p$home, "pbn.yml"))
  expect_error(check_all(p$home), want, fixed = TRUE)
  expect_error(rules(p$home), want, fixed = TRUE)
  # verify() stops before the run.
  write_lines(p$home, "v001_run.R", "writeLines(\"x\", \"ran.txt\")")
  expect_error(verify_result("v001", p$home), want, fixed = TRUE)
  expect_false(file.exists(file.path(p$home, "ran.txt")))
  expect_error(init(p), "There is no pbn.yml in ", fixed = TRUE)

  expect_match(
    yml_error("extends: house_2026_12_12"),
    "pbn.yml: extends: house_2026_12_12 is not a rule set of pbn .* The sets are: pbn_2026_12_22\\.$"
  )
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_12")
  expect_error(
    init(p),
    "house_2026_12_12 is not a rule set of pbn",
    fixed = TRUE
  )
})

test_that("pbn.yml cannot change the level of a locked rule or allow a path for it", {
  for (rule in c(
    "results_pbn",
    "fake_data_names",
    "no_nonum_outputs",
    "results_contract",
    "gitexclude_not_tracked"
  )) {
    reason <- all_rules()[[rule]]$locked_reason
    expect_identical(
      yml_error(house_line, "rules:", paste0("  ", rule, ": off")),
      paste0(
        "pbn.yml: rules: ",
        rule,
        " is locked, so pbn.yml cannot set it to off. ",
        reason
      )
    )
    expect_identical(
      yml_error(house_line, "allow:", paste0("  ", rule, ": [adhoc]")),
      paste0(
        "pbn.yml: allow: ",
        rule,
        " is locked, so pbn.yml cannot allow a path for it. ",
        reason
      )
    )
  }
})

test_that("pbn.yml cannot set a parameter that pbn decides, in any rule of writeit, and can set another one", {
  set <- yaml::read_yaml(system.file(
    "rules",
    paste0(pbn_set, ".yml"),
    package = "pbn"
  ))
  seen <- character(0)
  for (rule in names(writeit::writeit_rules())) {
    for (param in intersect(names(set[[rule]]), decided_params)) {
      seen <- union(seen, param)
      expect_identical(
        yml_error(
          house_line,
          "rules:",
          paste0("  ", rule, ": {", param, ": true}")
        ),
        paste0(
          "pbn.yml: rules: ",
          rule,
          ": pbn decides ",
          param,
          " itself. Remove it from pbn.yml."
        ),
        label = paste("the error for", param, "of", rule)
      )
    }
  }
  expect_setequal(seen, decided_params)
  # Each path with {scenario} is one of them, in each rule.
  for (rule in names(writeit::writeit_rules())) {
    has <- vapply(
      as.list(set[[rule]]),
      function(x) return(any(grepl("{scenario}", x, fixed = TRUE))),
      logical(1)
    )
    expect_true(all(names(has)[has] %in% decided_params), info = rule)
  }
  p <- local_project()
  write_pbn_yml(p$home, "rules:", "  limitations_heading: {word: weakness}")
  capture.output(table <- rules(p$home))
  expect_match(
    table$parameters[table$rule == "limitations_heading"],
    "word: weakness",
    fixed = TRUE
  )
})

test_that("ignore cannot name a folder of the layout, and no rule but a locked one reads an ignored folder", {
  for (entry in c(
    "v001_functions",
    "results",
    "manuscript",
    "adhoc",
    "v003.frozen.md5"
  )) {
    expect_match(
      yml_error(house_line, paste0("ignore: [", entry, "]")),
      "house layout",
      info = entry
    )
  }
  p <- local_project()
  write_lines(p$home, "old_work/Notes.txt", "x")
  write_lines(p$home, "old_work/fake_data_a.png", "x")
  expect_identical(
    open_findings(project_findings(p$home)),
    c(
      "unknown_path old_work",
      "fake_data_names old_work/fake_data_a.png",
      "lower_case_names old_work/Notes.txt"
    )
  )
  write_pbn_yml(p$home, "ignore: [old_work/]")
  expect_identical(
    open_findings(project_findings(p$home)),
    "fake_data_names old_work/fake_data_a.png"
  )
})

test_that("allowed_paths() gives the entries of the key allow, and stops on an error in pbn.yml", {
  p <- local_project()
  expect_identical(nrow(allowed_paths(p$home)), 0L)
  write_pbn_yml(
    p$home,
    "allow:",
    "  lower_case_names: adhoc/",
    "  no_escape_hatches: [\"v001_run.R\", 'v001_functions/']"
  )
  expect_identical(
    allowed_paths(p$home),
    data.frame(
      rule = c("lower_case_names", "no_escape_hatches", "no_escape_hatches"),
      path = c("adhoc", "v001_run.R", "v001_functions"),
      written = c("adhoc/", "v001_run.R", "v001_functions/")
    )
  )
  write_pbn_yml(p$home, "allow:", "  lower_case_names: [/adhoc]")
  expect_error(allowed_paths(p$home), "is not a path inside the project")
})
