# verify(): a missing, unreadable or empty check of a scenario fails the
# verdict, and a run on fake real data does not count as real. The other
# tests of verify() are in test-rules_2026_11_19.R. The synthetic project of
# local_project() has the scenarios real, known and null, with
# expect_known() and expect_null().

# local_project() with the rule scenario_checks at `level`, so that at "off"
# only verify() itself can fail a check.csv.
local_project_level <- function(level = "off", env = parent.frame()) {
  p <- local_project(env = env)
  write_pbn_yml(
    p$home,
    "rules:",
    paste0("  scenario_checks: ", level),
    "  real_results_are_fake: off"
  )
  return(p)
}

# A run script that starts the project, calls scenarios() with the arguments
# `scenarios`, as R code, and then runs the lines `lines`. With `scenarios`
# NULL it never calls scenarios().
write_short_run <- function(home, lines, scenarios = "CFG") {
  write_lines(
    home,
    "v001_run.R",
    c(
      paste0(
        "pbn::initialize_project(version = \"v001\", home = \".\", ",
        "folders = c(main = \"x\"))"
      ),
      if (!is.null(scenarios)) paste0("pbn::scenarios(", scenarios, ")"),
      lines
    )
  )
  # Valid results of this script, so that no rule on results fails.
  for (scenario in c("known", "null", "other")) {
    save_scenario(home, scenario, as_scenario(current_results(home), scenario))
  }
  return(invisible(home))
}

# R code that writes the lines `lines` to check.csv of the scenario
# `scenario`. The default is a check.csv with one assertion that passes.
write_check_lines <- function(
  scenario,
  lines = c("assertion,expected,observed,pass", "a,1,1,TRUE")
) {
  folder <- paste0("results/v001/", scenario)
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

# verify_result() of v001 without its output.
quiet_verify <- function(home) {
  utils::capture.output(res <- verify_result("v001", home))
  return(res)
}

last_line <- function(res) {
  return(utils::tail(attr(res, "lines"), 1))
}

test_that("verify() fails when the run leaves out a fake scenario that has an expect function, and names it", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  known_has_output(p$home)
  write_blocks_file(p$home, sheet = sheet_block)
  write_lines(
    p$home,
    "v001_run.R",
    run_script_lines("v001", p$data_default, only = "c(\"real\", \"known\")")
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
      "  null: results/v001/null/check.csv: the run did not write it"
    ) %in%
      attr(res, "lines")
  ))
})

test_that("verify() fails a check.csv of an earlier run as missing", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  old <- write_lines(
    p$home,
    "results/v001/null/check.csv",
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
        "  known: results/v001/known/check.csv: R cannot read a column pass",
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
      "  known: results/v001/known/check.csv: it holds no assertion" %in%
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
  unlink(file.path(p$home, "v001_functions", "expect_null.R"))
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
    "results/v001/scenarios.csv",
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
    write_lines(p$home, "results/v001/scenarios.csv", bad)
    found <- configured_checks(
      p$home,
      "v001",
      as.POSIXct(0, origin = "1970-01-01")
    )
    expect_identical(
      found$fault,
      "pbn cannot read results/v001/scenarios.csv",
      info = paste(bad, collapse = "|")
    )
  }
})

test_that("verify() uses the scenarios that the run saw when the run changes the configuration", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  # CFG has the scenario null only while results/v001/marker.txt is absent,
  # and the run writes that file.
  write_lines(
    p$home,
    "v001_functions/_cfg.R",
    c(
      "CFG <- list(scenarios = data.frame(",
      "  scenario = c(",
      "    \"real\",",
      "    \"known\",",
      "    if (!file.exists(\"results/v001/marker.txt\")) \"null\"",
      "  ),",
      "  sims = 1",
      "))"
    )
  )
  write_short_run(
    p$home,
    c(
      write_check_lines("known"),
      "writeLines(\"x\", \"results/v001/marker.txt\")"
    ),
    scenarios = "CFG, only = \"known\""
  )
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_true(file.exists(file.path(p$home, "results/v001", "marker.txt")))
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run wrote no valid check of the scenario null."
  )
})

test_that("verify() fails when the scenario real ran without the check of its expect_real()", {
  skip_if_pbn_not_installed()
  p <- local_project_level()
  known_has_output(p$home)
  write_blocks_file(p$home, sheet = sheet_block)
  write_lines(
    p$home,
    "v001_functions/expect_real.R",
    c(
      "expect_real <- function(results) {",
      "  data.frame(assertion = \"a\", expected = 1, observed = 1, pass = TRUE)",
      "}"
    )
  )
  run <- c(
    run_script_lines("v001", p$data_default),
    "unlink(\"results/v001/real/check.csv\")"
  )
  write_lines(p$home, "v001_run.R", run)
  res <- quiet_verify(p$home)
  expect_identical(res$status, 0L)
  expect_identical(
    last_line(res),
    "Verdict: FAIL, because the run wrote no valid check of the scenario real."
  )
})

test_that("verify() does not count a run on fake real data as a run on real data", {
  skip_if_pbn_not_installed()
  p <- local_project_with_block()
  run <- run_script_lines("v001", p$data_default)
  i <- init_line(run)
  run[i] <- sub("\\)$", ", fake_real_data = TRUE)", run[i])
  write_lines(p$home, "v001_run.R", run)
  write_pbn_yml(p$home, "rules:", "  real_results_are_fake: off")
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

test_that("verify() does not count real results without a readable fake as real", {
  p <- local_project()
  since <- as.POSIXct(0, origin = "1970-01-01")
  state_of <- function() return(real_run_state(p$home, "v001", since))
  expect_identical(state_of(), "none")
  file <- write_lines(p$home, "results/v001/real/results.qs2", "not a qs2 file")
  expect_identical(state_of(), "unclear")
  qs2::qs_save(list(manifest = list()), file)
  expect_identical(state_of(), "unclear")
  qs2::qs_save(list(manifest = list(fake = TRUE)), file)
  expect_identical(state_of(), "fake")
  qs2::qs_save(list(manifest = list(fake = FALSE)), file)
  expect_identical(state_of(), "real")
})

# The rules of the FAIL rows of the value `res` of verify_result().
failed_rules <- function(res) {
  return(sort(unique(res$findings$rule[res$findings$status == "FAIL"])))
}

test_that("verify() passes twice on a project with a rendered draft, although each run writes the results again", {
  home <- complete_project()
  file <- file.path(home, "results/v001/real/results.qs2")
  # The draft shows results of an earlier day: the same values with another date.
  x <- qs2::qs_read(file)
  x$manifest$run_date <- "2020-01-01"
  qs2::qs_save(x, file)
  run_in_project(home, "pbn::make_outputs()")
  render_draft(home, "real")
  blocks <- file.path(home, "results/v001/real/blocks.qs2")
  before <- tools::md5sum(blocks)
  old <- as.POSIXct("2020-01-01", tz = "UTC")
  for (i in 1:2) {
    Sys.setFileTime(blocks, old)
    res <- quiet_verify(home)
    expect_identical(failed_rules(res), character(0), info = paste("run", i))
    expect_identical(attr(res, "verdict"), "PASS", info = paste("run", i))
    # This run wrote the blocks file again, and its bytes are not those of the draft.
    expect_gt(
      as.numeric(file.mtime(blocks)),
      as.numeric(old),
      label = paste("run", i)
    )
    expect_false(tools::md5sum(blocks) == before)
  }
})

test_that("verify() fails the draft when one number of the data changes the analysis", {
  home <- complete_project()
  data <- file.path(home, "../data/d.csv")
  lines <- readLines(data)
  lines[2] <- sub(",0$", ",1", lines[2])
  writeLines(lines, data)
  res <- quiet_verify(home)
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_true("draft_current" %in% failed_rules(res))
})
