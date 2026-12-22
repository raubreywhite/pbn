# The section of each manual version that readme_and_changelog needs.

# The rules of writeit that fail a Word file without text, whatever CHANGELOG.md holds.
empty_word_rules <- c(
  "display_numbering",
  "methods_no_results",
  "limitations_heading"
)

# The findings of the rule `rule` in the project in `home`.
rows_20 <- function(home, rule) {
  found <- project_findings(home)
  return(found[found$rule == rule, c("status", "path", "detail")])
}

# A run version `version` of the project in `home`: vNNN_run.R, the functions
# file vNNN_functions/f.R and the section "## vNNN" of CHANGELOG.md. Each
# older version gets frozen, because frozen_versions_unchanged needs it.
add_run <- function(home, version) {
  for (old in project_versions(home)) {
    freeze_version(old, home)
  }
  write_lines(
    home,
    paste0(version, "_run.R"),
    c(
      paste0(
        "pbn::initialize_project(version = \"",
        version,
        "\", home = \".\", folders = c(main = \"x\"))"
      ),
      "pbn::make_outputs(scenarios)"
    )
  )
  write_lines(
    home,
    file.path(paste0(version, "_functions"), "f.R"),
    "f <- function() return(1)"
  )
  cat(
    "\n## ",
    version,
    "\n",
    file = file.path(home, "CHANGELOG.md"),
    append = TRUE,
    sep = ""
  )
  return(invisible(home))
}

test_that("readme_and_changelog fails a manual version without its section in CHANGELOG.md", {
  p <- local_project()
  add_run(p$home, "v003")
  write_lines(p$home, "manuscript/manual/v002_m01_AB.docx", "")
  found <- project_findings(p$home)
  expect_identical(
    failed_rules(found),
    c("readme_and_changelog", empty_word_rules)
  )
  expect_rule_red("readme_and_changelog", found)
  expect_identical(
    rows_20(p$home, "readme_and_changelog"),
    data.frame(
      status = "FAIL",
      path = "CHANGELOG.md",
      detail = with_fix(
        "readme_and_changelog",
        "CHANGELOG.md: no section \"## v002\""
      )
    ),
    ignore_attr = TRUE
  )
})

test_that("readme_and_changelog passes a manual version with its section in CHANGELOG.md", {
  p <- local_project()
  add_run(p$home, "v003")
  write_lines(p$home, "manuscript/manual/v002_m01_AB.docx", "")
  cat(
    "\n## v002 (2026-11-20)\n\n- v002_m01_AB.docx: the edits of AB.\n",
    file = file.path(p$home, "CHANGELOG.md"),
    append = TRUE
  )
  found <- project_findings(p$home)
  expect_identical(
    failed_rules(found),
    empty_word_rules
  )
  expect_rule_green("readme_and_changelog", found)
  expect_identical(rows_20(p$home, "readme_and_changelog")$status, "PASS")
})
