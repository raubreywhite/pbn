# The rules scenario_checks and manuscript_reads_real of check_project(),
# moved from test-check_project.R to keep each file under 1000 code lines.

write_check_csv <- function(home, scenario, pass) {
  folder <- file.path(home, "v01_results", scenario)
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
      "v01_results/null/check.csv"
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
  write_lines(p$home, "v01_results/null/check.csv", c("assertion", "a"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "scenario_checks")
})

test_that("scenario_checks fails on a check.csv with a header and no assertion", {
  p <- local_project()
  write_lines(
    p$home,
    "v01_results/null/check.csv",
    "\"assertion\",\"expected\",\"observed\",\"pass\""
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "scenario_checks")
  expect_identical(
    found$detail[found$status == "FAIL"],
    with_fix(
      "scenario_checks",
      "v01_results/null/check.csv: it holds no assertion"
    )
  )
})

test_that("manuscript_reads_real passes a call without scenario or with \"real\"", {
  p <- local_project()
  write_lines(
    p$home,
    "manuscript/built/v01/resources/tables.R",
    c(
      "a <- pbn::read_results(\"v01\")",
      "b <- read_results(\"v01\", scenario = \"real\")",
      "c <- pbn::read_results(\"v01\", \"real\")",
      "# pbn::read_results(\"v01\", scenario = \"null\")"
    )
  )
  write_lines(
    p$home,
    "manuscript/built/v01/resources/paper.qmd",
    c(
      "There are `r nrow(pbn::read_results(\"v01\")$estimates)` rows.",
      "",
      "```{r}",
      "x <- pbn::read_results(\"v01\", scenario = \"real\")",
      "```"
    )
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$status[found$rule == "manuscript_reads_real"], "PASS")
  expect_rule_green("manuscript_reads_real", found)
})

test_that("manuscript_reads_real fails on another scenario in an .R file", {
  calls <- c(
    "x <- pbn::read_results(\"v01\", scenario = \"null\")",
    "x <- read_results(\"v01\", \"known\")",
    "x <- pbn:::read_results(\"v01\", scenario = \"null\")",
    "s <- \"real\"; x <- pbn::read_results(\"v01\", scenario = s)",
    "f <- function() return(pbn::read_results(\"v01\", sim = 1, scenario = \"null\"))"
  )
  for (cl in calls) {
    p <- local_project()
    write_lines(p$home, "manuscript/built/v01/resources/tables.R", cl)
    found <- project_findings(p$home)
    expect_identical(failed_rules(found), "manuscript_reads_real", info = cl)
    expect_rule_red("manuscript_reads_real", found)
    expect_identical(
      found$path[found$status == "FAIL"],
      "manuscript/built/v01/resources/tables.R",
      info = cl
    )
  }
})

test_that("manuscript_reads_real fails on another scenario in a .qmd chunk or inline code", {
  docs <- list(
    chunk = c(
      "```{r}",
      "x <- pbn::read_results(\"v01\", scenario = \"null\")",
      "```"
    ),
    options = c(
      "```{r}",
      "#| label: tbl-one",
      "x <- read_results(\"v01\", scenario = \"known\")",
      "```"
    ),
    inline = "The mean is `r pbn::read_results(\"v01\", scenario = \"null\")$estimates`.",
    quarto_inline = "The mean is `{r} read_results(\"v01\", scenario = \"null\")`."
  )
  for (nm in names(docs)) {
    p <- local_project()
    write_lines(p$home, "manuscript/built/v01/resources/paper.qmd", docs[[nm]])
    found <- project_findings(p$home)
    expect_identical(failed_rules(found), "manuscript_reads_real", info = nm)
    expect_match(
      found$detail[found$status == "FAIL"],
      "scenario = ",
      fixed = TRUE,
      info = nm
    )
  }
})

test_that("manuscript_reads_real fails on an .R file that R cannot parse", {
  p <- local_project()
  write_lines(p$home, "manuscript/built/v01/resources/tables.R", "x <- (")
  found <- project_findings(p$home)
  # The other rules that read the file cannot parse it either.
  expect_setequal(
    failed_rules(found),
    c(
      "manuscript_reads_real",
      "built_reads_own_version",
      "built_reads_source",
      "loc_per_file"
    )
  )
  expect_identical(
    found$detail[found$rule == "manuscript_reads_real"],
    with_fix(
      "manuscript_reads_real",
      "manuscript/built/v01/resources/tables.R: R cannot parse it",
      parse_fix
    )
  )

  write_lines(
    p$home,
    "manuscript/built/v01/resources/paper.qmd",
    c("```{r}", "x <- (", "```")
  )
  write_lines(p$home, "manuscript/built/v01/resources/tables.R", "x <- 1")
  found <- project_findings(p$home)
  expect_identical(
    found$path[found$rule == "manuscript_reads_real"],
    "manuscript/built/v01/resources/paper.qmd"
  )
})
