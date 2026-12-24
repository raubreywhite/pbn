# The files that the rules of check_all() read, pbn_scope().

# A project with the frozen version v001 and the newest version v002, a copy of v001.
two_versions <- function(env = parent.frame()) {
  p <- local_project(env = env)
  suppressMessages(new_version("v001", home = p$home))
  return(p)
}

# One fault for each rule that reads code, by the rule.
code_faults <- c(
  loc_per_file = "f <- function( {",
  cyclomatic_complexity = paste(branchy_lines("f", 16), collapse = "\n"),
  comment_share = "# a\nx <- 1",
  no_environment_variables = "x <- Sys.getenv(\"HOME\")",
  no_local_assign = "f <- function() x <<- 1",
  no_escape_hatches = "x <- try(1)",
  no_absolute_paths = "x <- \"/home/a/x.csv\"",
  no_plot_title = "x <- ggplot2::ggtitle(\"a\")",
  no_plot_subtitle = "x <- ggplot2::labs(subtitle = \"a\")",
  no_plot_caption = "x <- ggplot2::labs(caption = \"a\")"
)

test_that("each code rule reads the newest version and the .R files directly in manuscript/, hidden files too, and no older version, adhoc/ or archive/", {
  p <- two_versions()
  freeze_after <- function() {
    return(suppressMessages(freeze_version("v001", p$home)))
  }
  read <- c(
    "v002_functions/.hidden.R",
    "v002_functions/fault.r",
    "manuscript/.setup.R",
    "manuscript/extra.R"
  )
  left <- c(
    "v001_functions/fault.R",
    "adhoc/fault.R",
    "archive/v001_functions/fault.R",
    "manuscript/built/fault.R",
    "v002_one_file.R"
  )
  for (rule in names(code_faults)) {
    for (f in c(read, left)) {
      write_lines(p$home, f, code_faults[[rule]])
    }
    freeze_after()
    expect_setequal(rule_findings(p$home, rule)$path, read)
  }
})

test_that("loc_per_file fails a file with 1,001 code lines, and passes manuscript/blocks.R", {
  p <- local_project()
  lines <- paste0("x", 1:1001, " <- 1")
  write_lines(p$home, "manuscript/blocks.R", lines)
  expect_identical(rule_findings(p$home, "loc_per_file")$status, "PASS")
  write_lines(p$home, "manuscript/more.R", lines)
  expect_identical(
    rule_findings(p$home, "loc_per_file")$path,
    "manuscript/more.R"
  )
})

test_that("no_absolute_paths passes the arguments of pbn::initialize_project() only", {
  p <- local_project()
  # The run script of the project names a folder of this computer.
  expect_true(
    grepl(
      "folders = c(main = \"/",
      readLines(
        file.path(p$home, "v001_run.R")
      )[1],
      fixed = TRUE
    ) ||
      .Platform$OS.type == "windows"
  )
  expect_identical(rule_findings(p$home, "no_absolute_paths")$status, "PASS")
  write_lines(
    p$home,
    "v001_functions/a.R",
    "x <- other::initialize_project(home = \"/home/a/x\")"
  )
  expect_identical(
    rule_findings(p$home, "no_absolute_paths")$path,
    "v001_functions/a.R"
  )
})

test_that("no rule reads archive/, also a locked rule, but git MUST NOT track a gitexclude file there", {
  p <- local_project()
  before <- project_findings(p$home)
  write_lines(p$home, "archive/Old Notes.R", "x <- \"/home/a/x.csv\"")
  write_lines(p$home, "archive/v000_run.R", "x <- try(1)")
  write_lines(p$home, "archive/results/v000/known/output/fake_data_a.png", "x")
  write_lines(p$home, "archive/v000.frozen.md5", "not a line")
  expect_identical(project_findings(p$home), before)
  # A pbn.yml that still ignores the folder is valid.
  write_pbn_yml(p$home, "ignore: [archive/]")
  expect_identical(project_findings(p$home), before)
  # A folder with a longer name is no archive.
  write_lines(p$home, "archive2/Notes.txt", "x")
  expect_identical(
    open_findings(project_findings(p$home)),
    c("unknown_path archive2", "lower_case_names archive2/Notes.txt")
  )

  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  write_lines(p$home, "archive/x_gitexclude.qs2", "x")
  git_in(p$home, "init", "-q")
  git_in(p$home, "add", "-f", "archive/x_gitexclude.qs2")
  expect_identical(
    rule_findings(p$home, "gitexclude_not_tracked")$path,
    "archive/x_gitexclude.qs2"
  )
})

test_that("a manifest vNNN.frozen.md5 covers its version and not the whole project", {
  p <- two_versions()
  expect_identical(
    sort(sub("^[^ ]*  ", "", readLines(file.path(p$home, "v001.frozen.md5")))),
    sort(version_code(p$home, "v001"))
  )
  before <- project_findings(p$home)
  expect_rule_green("frozen_versions_unchanged", before)
  write_lines(p$home, "background/New Paper.pdf", "x")
  write_lines(p$home, "adhoc/new.R", "x <- 1")
  write_lines(p$home, "v002_functions/new.R", "x <- 1")
  expect_identical(project_findings(p$home), before)
  # A new file of the version is one of the manifest.
  write_lines(p$home, "v001_functions/.new.txt", "x")
  expect_identical(
    rule_findings(p$home, "frozen_versions_unchanged")$path,
    "v001_functions/.new.txt"
  )
})

test_that("frozen_versions_unchanged also reads the manifest of a frozen draft", {
  p <- local_project()
  draft <- "manuscript/built/v001_m01"
  write_lines(p$home, file.path(draft, "resources/a.qmd"), "x")
  writeit::freeze_built(draft, home = p$home)
  expect_identical(
    rule_findings(p$home, "frozen_versions_unchanged")$status,
    "PASS"
  )
  write_lines(p$home, file.path(draft, "resources/a.qmd"), "y")
  expect_identical(
    rule_findings(p$home, "frozen_versions_unchanged")$path,
    file.path(draft, "resources/a.qmd")
  )
})

test_that("lower_case_names passes background/, the standard files and a hand edit, and fails each other name", {
  p <- local_project()
  for (f in c(
    "background/Some Folder/A.PDF",
    "adhoc/README.md",
    "Study.Rproj",
    "manuscript/manual/v001_m01_AB.docx",
    "manuscript/manual/v001_m01_ABC2_si.docx"
  )) {
    write_lines(p$home, f, "x")
  }
  expect_identical(rule_findings(p$home, "lower_case_names")$status, "PASS")
  bad <- c(
    "adhoc/NEWS.md",
    "adhoc/v001_m01_AB.docx",
    "manuscript/manual/v001_m01_AB_letter.docx",
    "adhoc/R/a.txt"
  )
  for (f in bad) {
    write_lines(p$home, f, "x")
  }
  expect_setequal(
    rule_findings(p$home, "lower_case_names")$path,
    c(bad[1:3], "adhoc/R")
  )
})

test_that("unknown_path names what the layout does not have in the project, results/ and manuscript/", {
  p <- local_project()
  for (f in c(
    "v001_one_file.R",
    "v001_check_functions.R",
    "v001_cache_gitexclude/a.qs2",
    "results/v001/run.md",
    "results/v001/scenarios.csv",
    "results/v001/known/anything.txt",
    "manuscript/references.bib",
    "manuscript/manual/v001_m01_AB.docx",
    "manuscript/built/v001_m01/resources/a.qmd"
  )) {
    write_lines(p$home, f, "x")
  }
  expect_identical(rule_findings(p$home, "unknown_path")$status, "PASS")
  unknown <- c(
    "check_project.R",
    "v001_frozen.md5",
    "results/old",
    "results/v001/notes.txt",
    "manuscript/draft",
    "manuscript/manual/comments.txt"
  )
  for (f in unknown) {
    write_lines(
      p$home,
      if (basename(f) %in% c("old", "draft")) file.path(f, "a") else f,
      "x"
    )
  }
  found <- rule_findings(p$home, "unknown_path")
  expect_setequal(found$path, unknown)
  expect_identical(unique(found$status), "WARN")
})

test_that("readme_and_changelog needs a section for each draft, and takes the name of a hand edit from the section of its version or of its draft", {
  p <- local_project()
  dir.create(file.path(p$home, "manuscript/built/v001_m01"), recursive = TRUE)
  write_lines(p$home, "manuscript/manual/v001_m01_AB.docx", "x")
  changelog <- function(...) {
    write_lines(p$home, "CHANGELOG.md", c("# Changelog", "", "## v001", ...))
    return(rule_findings(p$home, "readme_and_changelog")$detail)
  }
  text <- function(x) return(with_fix("readme_and_changelog", x))
  edit <- paste(
    "CHANGELOG.md: the section \"## v001\" does not name",
    "manuscript/manual/v001_m01_AB.docx"
  )
  expect_identical(
    changelog("- v001_m01_AB.docx"),
    text("CHANGELOG.md: no section \"## v001_m01\"")
  )
  # A section of a longer name, or of a lower level, is no section of the draft.
  for (heading in c("## v001_m011", "### v001_m01", "## xv001_m01")) {
    expect_identical(
      changelog("- v001_m01_AB.docx", heading),
      text("CHANGELOG.md: no section \"## v001_m01\""),
      info = heading
    )
  }
  expect_identical(changelog("## v001_m01"), text(edit))
  pass <- all_rules()$readme_and_changelog$pass_detail
  expect_identical(changelog("## v001_m01", "- v001_m01_AB.docx"), pass)
  expect_identical(changelog("- v001_m01_AB.docx", "## v001_m01"), pass)
  # The section of another draft does not count.
  expect_identical(
    changelog("## v001_m01", "## v001_m02", "- v001_m01_AB.docx"),
    text(edit)
  )
})
