# The rule scenario_checks of check_project(), moved from test-check_project.R to keep each file under 1000 code lines.

write_check_csv <- function(home, scenario, pass) {
  folder <- file.path(home, "results/v001", scenario)
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(
    data.frame(
      assertion = paste("assertion", seq_along(pass)),
      expected = 1,
      observed = 1,
      pass = pass
    ),
    file.path(folder, "check.csv"),
    row.names = FALSE
  )
  return(invisible(NULL))
}

test_that("scenario_checks passes a check.csv where every pass is TRUE", {
  p <- local_project()
  write_check_csv(p$home, "null", c(TRUE, TRUE))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$status[found$rule == "scenario_checks"], "PASS")
  expect_rule_green("scenario_checks", found)
})

test_that("scenario_checks fails on a check.csv with a pass that is not TRUE", {
  for (bad in list(c(TRUE, FALSE), c(TRUE, NA))) {
    p <- local_project()
    write_check_csv(p$home, "null", bad)
    found <- project_findings(p$home)
    expect_identical(failed_rules(found), "scenario_checks")
    expect_rule_red("scenario_checks", found)
    expect_identical(
      found$path[found$status == "FAIL"],
      "results/v001/null/check.csv"
    )
    expect_match(
      found$detail[found$status == "FAIL"],
      "these assertions failed: assertion 2",
      fixed = TRUE
    )
  }
})

test_that("scenario_checks fails on a check.csv without a pass column", {
  p <- local_project()
  write_lines(p$home, "results/v001/null/check.csv", c("assertion", "a"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "scenario_checks")
})

test_that("scenario_checks fails on a check.csv with a header and no assertion", {
  p <- local_project()
  write_lines(
    p$home,
    "results/v001/null/check.csv",
    "\"assertion\",\"expected\",\"observed\",\"pass\""
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "scenario_checks")
  expect_identical(
    found$detail[found$status == "FAIL"],
    with_fix(
      "scenario_checks",
      "results/v001/null/check.csv: it holds no assertion"
    )
  )
})
