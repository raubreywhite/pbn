# The rules built_has_run and manual_not_ahead, and the section of each manual
# version that readme_and_changelog needs.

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

test_that("built_has_run fails a folder manuscript/built/vNNN_m01/ without vNNN_run.R, on the disk and in git", {
  p <- local_project()
  write_lines(
    p$home,
    "manuscript/built/v002_m01/resources/numbers.R",
    "r <- read_results(\"v002\")"
  )
  dir.create(file.path(p$home, "manuscript", "built", "v003_m02"))
  want <- data.frame(
    status = c("FAIL", "FAIL"),
    path = c("manuscript/built/v002_m01", "manuscript/built/v003_m02"),
    detail = with_fix(
      "built_has_run",
      c(
        "manuscript/built/v002_m01: there is no v002_run.R",
        "manuscript/built/v003_m02: there is no v003_run.R"
      )
    )
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "built_has_run")
  expect_rule_red("built_has_run", found)
  expect_identical(
    rows_20(p$home, "built_has_run"),
    want,
    ignore_attr = TRUE
  )
  # git tracks no empty folder, so in git only v002 is a folder of the list.
  git_in(p$home, "init", "-q")
  expect_identical(
    rows_20(p$home, "built_has_run"),
    want[1, ],
    ignore_attr = TRUE
  )
})

test_that("built_has_run passes each folder manuscript/built/vNNN_m01/ with its vNNN_run.R", {
  p <- local_project()
  write_lines(
    p$home,
    "manuscript/built/v001_m01/resources/numbers.R",
    "r <- read_results(\"v001\")"
  )
  add_run(p$home, "v002")
  write_lines(
    p$home,
    "manuscript/built/v002_m01/resources/numbers.R",
    "r <- read_results(\"v002\")"
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_rule_green("built_has_run", found)
  expect_identical(rows_20(p$home, "built_has_run")$status, "PASS")

  # A project without manuscript/built/ has no folder to check.
  unlink(file.path(p$home, "manuscript", "built"), recursive = TRUE)
  expect_identical(
    rows_20(p$home, "built_has_run"),
    data.frame(
      status = "PASS",
      path = "",
      detail = "every draft folder manuscript/built/vNNN_mKK/ has a vNNN_run.R"
    ),
    ignore_attr = TRUE
  )
})

test_that("manual_not_ahead fails a manual version above the newest run version", {
  p <- local_project()
  add_run(p$home, "v002")
  write_lines(p$home, "manuscript/manual/v001_m01_AB.docx", "")
  write_lines(p$home, "manuscript/manual/v002_m01_AB.docx", "")
  write_lines(p$home, "manuscript/manual/v003_m01_CD.docx", "")
  cat(
    "\n## v003\n",
    file = file.path(p$home, "CHANGELOG.md"),
    append = TRUE
  )
  found <- project_findings(p$home)
  expect_identical(
    failed_rules(found),
    c("readme_and_changelog", "manual_not_ahead", "manual_has_supplement")
  )
  expect_rule_red("manual_not_ahead", found)
  expect_identical(
    rows_20(p$home, "manual_not_ahead"),
    data.frame(
      status = "FAIL",
      path = "manuscript/manual/v003_m01_CD.docx",
      detail = with_fix(
        "manual_not_ahead",
        paste0(
          "manual v003 is ahead of the newest run v002: there is no ",
          "v003_run.R"
        )
      )
    ),
    ignore_attr = TRUE
  )
})

test_that("manual_not_ahead passes manual versions up to the newest run, a name of another pattern, and a project without a run script", {
  p <- local_project()
  add_run(p$home, "v003")
  write_lines(p$home, "manuscript/manual/v002_m01_AB.docx", "")
  write_lines(p$home, "manuscript/manual/v001_m01_AB.docx", "")
  cat(
    "\n## v002\n",
    file = file.path(p$home, "CHANGELOG.md"),
    append = TRUE
  )
  found <- project_findings(p$home)
  expect_identical(
    failed_rules(found),
    c("readme_and_changelog", "manual_has_supplement")
  )
  expect_rule_green("manual_not_ahead", found)
  expect_identical(rows_20(p$home, "manual_not_ahead")$status, "PASS")

  # manual_manuscript_names fails the name, and manual_not_ahead skips it.
  write_lines(p$home, "manuscript/manual/v9_AB.docx", "")
  expect_identical(rows_20(p$home, "manual_not_ahead")$status, "PASS")
  unlink(file.path(p$home, "manuscript", "manual", "v9_AB.docx"))

  q <- local_project()
  unlink(file.path(q$home, "v001_run.R"))
  write_lines(q$home, "manuscript/manual/v005_m01_AB.docx", "")
  expect_identical(
    rows_20(q$home, "manual_not_ahead"),
    data.frame(
      status = "PASS",
      path = "",
      detail = "there is no vNNN_run.R, so nothing to compare"
    ),
    ignore_attr = TRUE
  )
})

test_that("readme_and_changelog fails a manual version without its section in CHANGELOG.md", {
  p <- local_project()
  add_run(p$home, "v003")
  write_lines(p$home, "manuscript/manual/v002_m01_AB.docx", "")
  found <- project_findings(p$home)
  expect_identical(
    failed_rules(found),
    c("readme_and_changelog", "manual_has_supplement")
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
    c("manual_has_supplement")
  )
  expect_rule_green("readme_and_changelog", found)
  expect_identical(rows_20(p$home, "readme_and_changelog")$status, "PASS")
})

test_that("a manual manuscript MAY have a lower-case suffix, such as v002_m01_AB_si.docx, and it counts as its version", {
  p <- local_project()
  add_run(p$home, "v003")
  write_lines(p$home, "manuscript/manual/v002_m01_AB.docx", "")
  write_lines(p$home, "manuscript/manual/v002_m01_AB_si.docx", "")
  write_lines(p$home, "manuscript/manual/v002_m01_CD2_letter2.docx", "")
  cat(
    "\n## v002\n\n- v002_m01_AB.docx, v002_m01_AB_si.docx and v002_m01_CD2_letter2.docx.\n",
    file = file.path(p$home, "CHANGELOG.md"),
    append = TRUE
  )
  found <- project_findings(p$home)
  # The empty .docx files cite no figure.
  expect_identical(failed_rules(found), character(0))
  expect_rule_green("manual_manuscript_names", found)

  q <- local_project()
  write_lines(q$home, "manuscript/manual/v002_m01_AB.docx", "")
  write_lines(q$home, "manuscript/manual/v002_m01_AB_si.docx", "")
  found <- project_findings(q$home)
  expect_identical(
    sort(found$path[found$rule == "manual_not_ahead" & found$status == "FAIL"]),
    c(
      "manuscript/manual/v002_m01_AB.docx",
      "manuscript/manual/v002_m01_AB_si.docx"
    )
  )
  expect_true(any(
    found$rule == "readme_and_changelog" &
      grepl("## v002", found$detail, fixed = TRUE)
  ))
})

test_that("a manual manuscript with a suffix that is not one lower-case word fails its name", {
  for (name in c(
    "v002_AB_SI.docx",
    "v002_m01_AB_.docx",
    "v002_AB_s-i.docx",
    "v002_AB_si_2.docx",
    "v002_AB-si.docx"
  )) {
    p <- local_project()
    write_lines(p$home, file.path("manuscript", "manual", name), "")
    found <- project_findings(p$home)
    expect_true(
      file.path("manuscript", "manual", name) %in%
        found$path[
          found$rule == "manual_manuscript_names" & found$status == "FAIL"
        ],
      info = name
    )
  }
})
