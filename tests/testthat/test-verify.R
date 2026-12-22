# verify(): a missing, unreadable or empty check of a scenario fails the
# verdict, and a run on fake real data does not count as real. The other
# tests of verify() are in test-rules_2026_11_19.R. The synthetic project of
# local_project() has the scenarios real, known and null, with
# expect_known() and expect_null().

# local_project() with the rule scenario_checks at `level`, so that at "off"
# only verify() itself can fail a check.csv. The scripts of write_short_run()
# have no output, so built_outputs_current is off.
local_project_level <- function(level = "off", env = parent.frame()) {
  p <- local_project(env = env)
  write_pbn_yml(
    p$home,
    "rules:",
    paste0("  scenario_checks: ", level),
    "  built_outputs_current: off"
  )
  return(p)
}

# A run script that starts the project, calls scenarios() with the arguments
# `scenarios`, as R code, and then runs the lines `lines`. With `scenarios`
# NULL it never calls scenarios().
write_short_run <- function(home, lines, scenarios = "CFG") {
  return(write_lines(
    home,
    "v01_run.R",
    c(
      paste0(
        "pbn::initialize_project(version = \"v01\", home = \".\", ",
        "folders = c(main = \"x\"))"
      ),
      if (!is.null(scenarios)) paste0("pbn::scenarios(", scenarios, ")"),
      lines
    )
  ))
}

# R code that writes the lines `lines` to check.csv of the scenario
# `scenario`. The default is a check.csv with one assertion that passes.
write_check_lines <- function(
  scenario,
  lines = c("assertion,expected,observed,pass", "a,1,1,TRUE")
) {
  folder <- paste0("v01_results/", scenario)
  return(c(
    paste0(
      "dir.create(\"",
      folder,
      "\", recursive = TRUE, showWarnings = FALSE)"
    ),
    paste0(
      "writeLines(",
      paste(deparse(lines, width.cutoff = 500L), collapse = ""),
      ", \"",
      folder,
      "/check.csv\")"
    )
  ))
}

# verify_result() of v01 without its output.
quiet_verify <- function(home) {
  utils::capture.output(res <- verify_result("v01", home))
  return(res)
}

last_line <- function(res) {
  return(utils::tail(attr(res, "lines"), 1))
}

test_that("verify() fails when the run leaves out a fake scenario that has an expect function, and names it", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  write_lines(
    p$home,
    "v01_run.R",
    run_script_lines("v01", p$data_default, only = "c(\"real\", \"known\")")
  )
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_false(any(res$findings$status == "FAIL"))
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run wrote no valid check of the scenario null."
  )
  expect_true(all(
    c(
      "Scenarios checked: known.",
      "Scenarios missing: null.",
      "  null: v01_results/null/check.csv: the run did not write it"
    ) %in%
      attr(res, "lines")
  ))
})

test_that("verify() fails a check.csv of an earlier run as missing", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  old <- write_lines(
    p$home,
    "v01_results/null/check.csv",
    c("assertion,expected,observed,pass", "a,1,1,TRUE")
  )
  Sys.setFileTime(old, Sys.time() - 3600)
  write_short_run(p$home, write_check_lines("known"))
  res <- quiet_verify(p$home)
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_true("Scenarios missing: null." %in% attr(res, "lines"))
})

test_that("verify() fails a check.csv without a column pass at each level of scenario_checks", {
  skip_if_pbn_not_installed()
  for (level in c("off", "warn", "fail")) {
    p <- local_project_level(level)
    write_short_run(
      p$home,
      c(
        write_check_lines("known", c("assertion,expected,observed", "a,1,2")),
        write_check_lines("null")
      )
    )
    res <- quiet_verify(p$home)
    expect_identical(res$status, 0L, info = level)
    expect_identical(attr(res, "verdict"), "FAIL", info = level)
    expect_match(
      last_line(res),
      "the run wrote no valid check of the scenario known",
      fixed = TRUE,
      info = level
    )
    expect_true(
      paste(
        "  known: v01_results/known/check.csv: R cannot read a column pass",
        "in it"
      ) %in%
        attr(res, "lines"),
      info = level
    )
  }
})

test_that("verify() fails a check.csv with no row at each level of scenario_checks", {
  skip_if_pbn_not_installed()
  for (level in c("off", "warn", "fail")) {
    p <- local_project_level(level)
    write_short_run(
      p$home,
      c(
        write_check_lines("known", "assertion,expected,observed,pass"),
        write_check_lines("null")
      )
    )
    res <- quiet_verify(p$home)
    expect_identical(res$status, 0L, info = level)
    expect_identical(attr(res, "verdict"), "FAIL", info = level)
    expect_match(
      last_line(res),
      "the run wrote no valid check of the scenario known",
      fixed = TRUE,
      info = level
    )
    expect_true(
      "  known: v01_results/known/check.csv: it holds no assertion" %in%
        attr(res, "lines"),
      info = level
    )
  }
})

test_that("verify() fails a check.csv that R cannot read, also of a scenario outside CFG$scenarios", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  write_short_run(
    p$home,
    c(
      write_check_lines("known"),
      write_check_lines("null"),
      write_check_lines("other", character(0))
    )
  )
  res <- quiet_verify(p$home)
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run wrote no valid check of the scenario other."
  )
})

test_that("verify() passes a run with a valid check of each fake scenario, and names each", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  write_short_run(
    p$home,
    c(write_check_lines("known"), write_check_lines("null"))
  )
  res <- quiet_verify(p$home)
  expect_identical(attr(res, "verdict"), "PASS")
  expect_identical(
    res$scenarios,
    data.frame(
      scenario = c("known", "null"),
      result = "checked",
      detail = ""
    )
  )
  expect_identical(
    attr(res, "lines")[3:4],
    c("Scenarios checked: known, null.", "Scenarios missing: none.")
  )
})

test_that("verify() names a fake scenario without an expect function, and does not fail for it", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  unlink(file.path(p$home, "v01_functions", "expect_null.R"))
  write_short_run(p$home, write_check_lines("known"))
  res <- quiet_verify(p$home)
  expect_identical(attr(res, "verdict"), "PASS")
  expect_true(
    "Scenarios without expect_<scenario>(), so without a check: null." %in%
      attr(res, "lines")
  )
})

test_that("verify() fails when the run ends with status 0 before scenarios()", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  write_short_run(
    p$home,
    c(write_check_lines("known"), write_check_lines("null")),
    scenarios = NULL
  )
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run did not reach pbn::scenarios()."
  )
  expect_true(
    paste(
      "  pbn does not know each scenario of CFG$scenarios, because the run did",
      "not reach pbn::scenarios()."
    ) %in%
      attr(res, "lines")
  )
})

test_that("verify() names scenarios() when the run stops with an error before it", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  write_short_run(p$home, "stop(\"no data\")", scenarios = NULL)
  res <- quiet_verify(p$home)
  expect_identical(res$status, 1L)
  expect_match(
    last_line(res),
    "the run did not reach pbn::scenarios()",
    fixed = TRUE
  )
})

test_that("verify() does not read the scenarios.csv of an earlier run", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  old <- write_lines(
    p$home,
    "v01_results/scenarios.csv",
    c("scenario,selected,expect", "real,TRUE,FALSE", "known,TRUE,TRUE")
  )
  Sys.setFileTime(old, Sys.time() - 3600)
  write_short_run(p$home, write_check_lines("known"), scenarios = NULL)
  res <- quiet_verify(p$home)
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run did not reach pbn::scenarios()."
  )
})

test_that("verify() fails when it cannot read the scenarios.csv of the run", {
  skip_if_pbn_not_installed()
  for (bad in list(
    character(0),
    "scenario,selected,expect",
    c("scenario,selected", "known,TRUE"),
    c("scenario,selected,expect", "known,TRUE,")
  )) {
    p <- local_project()
    write_lines(p$home, "v01_results/scenarios.csv", bad)
    found <- configured_checks(
      p$home,
      "v01",
      as.POSIXct(0, origin = "1970-01-01")
    )
    expect_identical(
      found$fault,
      "pbn cannot read v01_results/scenarios.csv",
      info = paste(bad, collapse = "|")
    )
  }
})

test_that("verify() uses the scenarios that the run saw when the run changes the configuration", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  # CFG has the scenario null only while v01_results/marker.txt is absent,
  # and the run writes that file.
  write_lines(
    p$home,
    "v01_functions/_cfg.R",
    c(
      "CFG <- list(scenarios = data.frame(",
      "  scenario = c(",
      "    \"real\",",
      "    \"known\",",
      "    if (!file.exists(\"v01_results/marker.txt\")) \"null\"",
      "  ),",
      "  sims = 1",
      "))"
    )
  )
  write_short_run(
    p$home,
    c(
      write_check_lines("known"),
      "writeLines(\"x\", \"v01_results/marker.txt\")"
    ),
    scenarios = "CFG, only = \"known\""
  )
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_true(file.exists(file.path(p$home, "v01_results", "marker.txt")))
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run wrote no valid check of the scenario null."
  )
})

test_that("verify() fails when the scenario real ran without the check of its expect_real()", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  write_lines(
    p$home,
    "v01_functions/expect_real.R",
    c(
      "expect_real <- function(results) {",
      "  data.frame(assertion = \"a\", expected = 1, observed = 1, pass = TRUE)",
      "}"
    )
  )
  run <- c(
    run_script_lines("v01", p$data_default),
    "unlink(\"v01_results/real/check.csv\")"
  )
  write_lines(p$home, "v01_run.R", run)
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run wrote no valid check of the scenario real."
  )
})

test_that("verify() does not count a run on fake real data as a run on real data", {
  skip_if_pbn_not_installed()
  p <- local_project()
  run <- run_script_lines("v01", p$data_default)
  i <- init_line(run)
  run[i] <- sub("\\)$", ", fake_real_data = TRUE)", run[i])
  write_lines(p$home, "v01_run.R", without_copy(run))
  write_pbn_yml(p$home, "rules:", "  built_outputs_current: off")
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_identical(attr(res, "verdict"), "PASS")
  expect_identical(
    last_line(res),
    paste(
      "Verdict: PASS on fake data only. The scenario `real` ran on fake real",
      "data."
    )
  )
})

test_that("verify() does not count real results without a readable fake_real_data as real", {
  p <- local_project()
  since <- as.POSIXct(0, origin = "1970-01-01")
  state_of <- function() return(real_run_state(p$home, "v01", since))
  expect_identical(state_of(), "none")
  file <- write_lines(p$home, "v01_results/real/results.qs2", "not a qs2 file")
  expect_identical(state_of(), "unclear")
  qs2::qs_save(list(manifest = list()), file)
  expect_identical(state_of(), "unclear")
  qs2::qs_save(list(manifest = list(fake_real_data = TRUE)), file)
  expect_identical(state_of(), "fake")
  qs2::qs_save(list(manifest = list(fake_real_data = FALSE)), file)
  expect_identical(state_of(), "real")
})
