# The rules readme_and_changelog and changelog_with_code.

# The findings of the rule `rule` in the project in `home`.
changelog_rows <- function(home, rule) {
  found <- project_findings(home)
  return(found[found$rule == rule, c("status", "path", "detail")])
}

# Makes the project in `home` a git repository with one commit of every
# file.
git_commit_all <- function(home) {
  git_in(home, "init", "-q")
  git_in(home, "add", "-A")
  git_in(
    home,
    "-c",
    "user.name=pbn",
    "-c",
    "user.email=test@example.org",
    "-c",
    "commit.gpgsign=false",
    "commit",
    "-q",
    "-m",
    "first"
  )
  return(invisible(home))
}

test_that("readme_and_changelog passes README.md and CHANGELOG.md with a section for every version", {
  p <- local_project()
  write_lines(
    p$home,
    "CHANGELOG.md",
    c("# Changelog", "", "## v002 (2026-11-20)", "", "## v001", "- First.")
  )
  write_lines(
    p$home,
    "v002_run.R",
    c(
      "pbn::initialize_project(version = \"v002\", home = \".\", folders = c(main = \"x\"))",
      "pbn::make_outputs(scenarios)"
    )
  )
  write_lines(p$home, "v002_functions/f.R", "f <- function() return(1)")
  freeze_version("v001", p$home)
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(
    changelog_rows(p$home, "readme_and_changelog")$detail,
    all_rules()$readme_and_changelog$pass_detail
  )
})

test_that("readme_and_changelog fails a missing README.md, a missing CHANGELOG.md and a version without its section", {
  p <- local_project()
  unlink(file.path(p$home, "README.md"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "readme_and_changelog")
  expect_rule_red("readme_and_changelog", found)
  expect_identical(
    changelog_rows(p$home, "readme_and_changelog"),
    data.frame(
      status = "FAIL",
      path = "README.md",
      detail = with_fix("readme_and_changelog", "README.md: missing")
    ),
    ignore_attr = TRUE
  )

  write_lines(p$home, "README.md", "# A synthetic project")
  write_lines(
    p$home,
    "CHANGELOG.md",
    c("# Changelog", "", "## v011", "### v001", "- v001 is the first.")
  )
  write_lines(p$home, "v002_functions/f.R", "f <- function() return(1)")
  rows <- changelog_rows(p$home, "readme_and_changelog")
  expect_identical(rows$path, c("CHANGELOG.md", "CHANGELOG.md"))
  expect_identical(
    rows$detail,
    with_fix(
      "readme_and_changelog",
      c(
        "CHANGELOG.md: no section \"## v001\"",
        "CHANGELOG.md: no section \"## v002\""
      )
    )
  )

  unlink(file.path(p$home, "CHANGELOG.md"))
  expect_identical(
    changelog_rows(p$home, "readme_and_changelog")$detail,
    with_fix("readme_and_changelog", "CHANGELOG.md: missing")
  )
})

test_that("changelog_with_code passes in git without a change, and with a change to CHANGELOG.md", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- local_project()
  git_commit_all(p$home)
  pass <- general_texts()$changelog_with_code$pass_detail
  expect_identical(
    changelog_rows(p$home, "changelog_with_code")$detail,
    pass
  )
  cat("x <- 2\n", file = file.path(p$home, "v001_run.R"), append = TRUE)
  write_lines(p$home, "v001_functions/new.R", "n <- function() return(1)")
  write_lines(p$home, "adhoc/notes.R", "x <- 1")
  cat("- Added n().\n", file = file.path(p$home, "CHANGELOG.md"), append = TRUE)
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(
    found[found$rule == "changelog_with_code", "detail"],
    pass
  )
  expect_rule_green("changelog_with_code", found)
})

test_that("changelog_with_code warns on each changed, staged, untracked or deleted code file when CHANGELOG.md did not change", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- local_project()
  git_commit_all(p$home)
  cat("x <- 2\n", file = file.path(p$home, "v001_run.R"), append = TRUE)
  cat(
    "# a change\n",
    file = file.path(p$home, "v001_functions", "_cfg.R"),
    append = TRUE
  )
  git_in(p$home, "add", "v001_functions/_cfg.R")
  write_lines(p$home, "v001_functions/new.R", "n <- function() return(1)")
  unlink(file.path(p$home, "v001_functions", "double_it.R"))
  write_lines(p$home, "manuscript/formatters.R", c(plain_formatters, "a <- 1"))
  # A change outside the versions and manuscript/ needs no line in CHANGELOG.md.
  write_lines(p$home, "adhoc/notes.R", "x <- 1")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  rows <- found[found$rule == "changelog_with_code", ]
  expect_identical(rows$status, rep("WARN", 5))
  expect_rule_red("changelog_with_code", found, level = "warn")
  files <- c(
    "manuscript/formatters.R",
    "v001_functions/_cfg.R",
    "v001_functions/double_it.R",
    "v001_functions/new.R",
    "v001_run.R"
  )
  expect_identical(rows$path, files)
  expect_identical(
    rows$detail,
    with_fix(
      "changelog_with_code",
      paste0(
        files,
        ": changed since the last commit, and CHANGELOG.md did not change"
      )
    )
  )
})

test_that("changelog_with_code reads the project folder only, when it is a folder inside a git repository", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- local_project()
  # git looks for the repository in p$root, the folder above the project.
  withr::local_envvar(GIT_CEILING_DIRECTORIES = dirname(p$root))
  git_commit_all(p$root)
  cat("x <- 2\n", file = file.path(p$home, "v001_run.R"), append = TRUE)
  # A CHANGELOG.md outside the project folder does not count.
  write_lines(p$root, "CHANGELOG.md", "# Another changelog")
  write_lines(p$root, "other_run.R", "x <- 1")
  expect_identical(
    changelog_rows(p$home, "changelog_with_code"),
    data.frame(
      status = "WARN",
      path = "v001_run.R",
      detail = with_fix(
        "changelog_with_code",
        "v001_run.R: changed since the last commit, and CHANGELOG.md did not change"
      )
    ),
    ignore_attr = TRUE
  )
  cat("- Changed.\n", file = file.path(p$home, "CHANGELOG.md"), append = TRUE)
  expect_identical(
    changelog_rows(p$home, "changelog_with_code")$status,
    "PASS"
  )
})
