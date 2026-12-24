# create_project() and new_version().

# An empty folder for a new project, deleted when the calling test ends. git
# does not look above it.
local_empty_home <- function(env = parent.frame()) {
  root <- tempfile("pbnnew")
  dir.create(root)
  withr::defer(unlink(root, recursive = TRUE), envir = env)
  root <- normalizePath(root, winslash = "/")
  withr::local_envvar(GIT_CEILING_DIRECTORIES = root, .local_envir = env)
  home <- file.path(root, "my_study")
  dir.create(home)
  return(home)
}

# The files that create_project() writes, sorted in the C locale.
new_project_files <- c(
  ".gitignore",
  "AGENTS.md",
  "CHANGELOG.md",
  "README.md",
  "manuscript/blocks.R",
  "manuscript/display.md",
  "manuscript/formatters.R",
  "pbn.yml",
  "v001_functions/_cfg.R",
  "v001_functions/data_clean.R",
  "v001_functions/data_cohort.R",
  "v001_functions/data_raw.R",
  "v001_functions/expect_confounded.R",
  "v001_functions/expect_known.R",
  "v001_functions/expect_null.R",
  "v001_functions/fit_risk_difference.R",
  "v001_run.R"
)

test_that("create_project writes the files of a project that passes every rule without a WARN", {
  home <- local_empty_home()
  written <- suppressMessages(create_project(
    home = home,
    folders = c(main = "../data", lookup = "../codes")
  ))
  expect_setequal(written, new_project_files)
  expect_identical(
    sort(
      list.files(home, recursive = TRUE, all.files = TRUE),
      method = "radix"
    ),
    new_project_files
  )
  found <- project_findings(home)
  # A project before its first run has no results and no draft.
  expect_identical(open_findings(found), character(0))
  expect_rule_green("lower_case_names", found)
  expect_rule_green("version_items_complete", found)
  expect_identical(
    unique(found$rule),
    names(all_rules())
  )
  expect_rule_green("pbn_yml_committed", found)
  expect_rule_green("real_folder_from_server", found)
  expect_identical(readLines(file.path(home, "pbn.yml"))[1], house_line)
  expect_identical(readLines(file.path(home, ".gitignore")), gitignore_lines)
  expect_identical(
    readLines(file.path(home, "AGENTS.md")),
    readLines(system.file("templates", "AGENTS.md", package = "pbn"))
  )
  expect_identical(
    readLines(file.path(home, "v001_run.R"))[1],
    paste0(
      "pbn::initialize_project(version = \"v001\", home = \".\", ",
      "folders = c(main = \"../data\", lookup = \"../codes\"))"
    )
  )
  expect_identical(readLines(file.path(home, "README.md"))[1], "# my_study")
  expect_true("## v001" %in% readLines(file.path(home, "CHANGELOG.md")))
  for (f in c("v001_run.R", grep("^v001_functions/", written, value = TRUE))) {
    tokens <- file_tokens(file.path(home, f))
    expect_false("COMMENT" %in% tokens$token, info = f)
  }
  bytes <- readBin(file.path(home, "v001_run.R"), "raw", 10000)
  expect_false(as.raw(13) %in% bytes)
})

test_that("git tracks the real results of a new project and the log beside them, and no result of fake data, also in archive/", {
  skip_if_not(nzchar(Sys.which("git")), "git is not on the PATH")
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  tracked <- c(
    "results/v001/run.md",
    "results/v001/scenarios.csv",
    "results/v001/real/results.qs2",
    "results/v001/real/output/tables.xlsx",
    "archive/results/v001/real/blocks.qs2"
  )
  left_out <- c(
    "results/v001/known/results.qs2",
    "results/v001/known/output/fake_data_tables.xlsx",
    "results/v002/fake/blocks.qs2",
    "results/v001/real/results_gitexclude.qs2",
    "results/v001/real/sims_gitexclude/sim_0001.qs2",
    "results/v001/run_errors_gitexclude.md",
    "archive/results/v001/known/results.qs2"
  )
  for (f in c(tracked, left_out)) {
    write_lines(home, f, "x")
  }
  git_in(home, "init", "-q")
  git_in(home, "add", "-A")
  expect_setequal(git_in(home, "ls-files"), c(new_project_files, tracked))
})

test_that("the AGENTS.md template holds the pointer to pbn::rules(), the decisions of a person, the fake scenarios and the empty section of settled decisions, and no MUST or SHOULD", {
  template <- readLines(system.file("templates", "AGENTS.md", package = "pbn"))
  expect_true(any(startsWith(template, agents_rules_sentence)))
  expect_identical(
    grep("^## ", template, value = TRUE),
    c(
      "## What a person decides",
      "## The fake scenarios",
      "## Data and files",
      "## The manuscript",
      "## Settled, do not reopen"
    )
  )
  # It stays short.
  expect_lte(sum(lengths(strsplit(template, "\\s+"))), 900)
  # It names the files and the calls of the layout.
  for (part in c(
    "`manuscript/blocks.R`",
    "`manuscript/formatters.R`",
    "`manuscript/display.md`",
    "`manuscript/built/vNNN_mKK/`",
    "`manuscript/manual/vNNN_mKK_<INITIALS>.docx`",
    "`results/vNNN/real/`",
    "`pbn::make_outputs()`",
    "`writeit::render_built()`",
    "`pbn::folder()`",
    "`git pull`",
    "`TODO.md`",
    "`archive/`",
    "Labels are identifiers",
    "`output = TRUE` in `CFG$scenarios`"
  )) {
    expect_true(any(grepl(part, template, fixed = TRUE)), label = part)
  }
  # AGENTS.md holds no rule of check_all(): those are in pbn.yml and its set.
  expect_false(any(grepl("\\b(MUST|SHOULD)\\b", template)))
})

test_that("create_project stops before it writes anything, and names every file that is already there", {
  home <- local_empty_home()
  write_lines(home, "README.md", "# My own README")
  write_lines(home, "v001_functions/data_raw.R", "x <- 1")
  write_lines(home, "pbn.yml", house_line)
  before <- file_states(home)
  expect_error(
    create_project(home = home),
    paste0(
      "create_project() writes no file that is already there. These files ",
      "of the new project exist in ",
      home,
      ": pbn.yml, README.md, v001_functions/data_raw.R. Move them, or give ",
      "another folder as `home`."
    ),
    fixed = TRUE
  )
  expect_identical(file_states(home), before)
  expect_error(
    create_project(home = file.path(home, "absent")),
    paste0(
      "The folder ",
      file.path(home, "absent"),
      " does not exist. Create it, and run create_project() again."
    ),
    fixed = TRUE
  )
  expect_error(
    create_project(home = home, folders = c(main = "")),
    "`folders` must be one or more paths of folders",
    fixed = TRUE
  )
  expect_identical(file_states(home), before)
})

test_that("verify() gives the verdict PASS on a new project without real data, and the run with real fails with the message to read the data", {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  out <- utils::capture.output(res <- verify_result("v001", home))
  expect_identical(res$status, 0L)
  expect_identical(attr(res, "verdict"), "PASS")
  expect_identical(
    attr(res, "lines"),
    c(
      "verify(v001): v001_run.R ended with status 0.",
      "check.csv files of this run: 3.",
      "Scenarios checked: confounded, known, null.",
      "Scenarios missing: none.",
      "Failed assertions: 0.",
      "check_all(): 0 FAIL, 0 WARN.",
      paste(
        "Verdict: PASS on the fake scenarios only. The scenario `real` did",
        "not run."
      )
    )
  )
  # No rule has a finding for the record of scenarios(), and results_current
  # does not depend on it.
  record <- file.path(home, "results/v001", "scenarios.csv")
  expect_identical(
    utils::read.csv(record),
    data.frame(
      scenario = c("real", "known", "null", "confounded"),
      selected = c(FALSE, TRUE, TRUE, TRUE),
      expect = c(FALSE, TRUE, TRUE, TRUE)
    )
  )
  expect_identical(open_findings(project_findings(home)), character(0))
  writeLines("changed", record)
  found <- project_findings(home)
  expect_identical(found$status[found$rule == "results_current"], "PASS")
  expect_identical(open_findings(found), character(0))
  check <- utils::read.csv(file.path(
    home,
    "results/v001",
    "known",
    "check.csv"
  ))
  expect_identical(check$expected, c(1, 0.35))
  expect_identical(check$pass, c(TRUE, TRUE))
  expect_false(dir.exists(file.path(home, "results/v001", "real")))

  # Without `only`, the run includes real, and data_raw() stops for it.
  run <- file.path(home, "v001_run.R")
  writeLines(
    sub(
      "pbn::scenarios(CFG, only = setdiff(CFG$scenarios$scenario, \"real\"))",
      "pbn::scenarios(CFG)",
      readLines(run),
      fixed = TRUE
    ),
    run
  )
  expect_true("scenarios <- pbn::scenarios(CFG)" %in% readLines(run))
  out <- utils::capture.output(res <- verify_result("v001", home))
  expect_identical(res$status, 1L)
  expect_identical(attr(res, "verdict"), "FAIL")
  expect_true(any(grepl(
    "Replace this stop() in data_raw() with code that reads the real data",
    out,
    fixed = TRUE
  )))
})

test_that("the fake scenarios of a new project find an analysis without its adjustment, and recover the planted effects without that error", {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  passes <- function() {
    utils::capture.output(verify_result("v001", home))
    scenarios <- c("known", "null", "confounded")
    files <- file.path(home, "results/v001", scenarios, "check.csv")
    out <- lapply(files, function(f) return(utils::read.csv(f)$pass))
    return(stats::setNames(out, scenarios))
  }
  # In confounded, the last assertion is that the crude control is biased.
  expect_identical(
    passes(),
    list(
      known = c(TRUE, TRUE),
      null = c(TRUE, TRUE),
      confounded = c(TRUE, TRUE, TRUE)
    )
  )
  expect_identical(
    results_manifest(file.path(
      home,
      "results/v001/confounded"
    ))$estimates_checked,
    c(risk_difference = "checked")
  )
  fit <- file.path(home, "v001_functions/fit_risk_difference.R")
  writeLines(
    sub(
      "outcome ~ group + age",
      "outcome ~ group",
      readLines(fit),
      fixed = TRUE
    ),
    fit
  )
  wrong <- passes()
  # known has the same mean age in both groups, so only confounded shows the error.
  expect_identical(wrong$known, c(TRUE, TRUE))
  expect_identical(wrong$null, c(TRUE, TRUE))
  expect_identical(wrong$confounded[1], FALSE)
})

test_that("new_version freezes the old version, copies it, changes the version of the run script, adds the section of CHANGELOG.md, and the project passes", {
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  write_lines(home, "v001_functions/sub/.hidden", "x")
  expect_message(
    to <- new_version("v001", home = home),
    paste0(
      "new_version(): v001 is now frozen in v001.frozen.md5. Wrote v002_run.R ",
      "and v002_functions/. Added the section ## v002 to CHANGELOG.md."
    ),
    fixed = TRUE
  )
  expect_identical(to, "v002")
  v001 <- list.files(
    file.path(home, "v001_functions"),
    recursive = TRUE,
    all.files = TRUE
  )
  expect_identical(
    list.files(
      file.path(home, "v002_functions"),
      recursive = TRUE,
      all.files = TRUE
    ),
    v001
  )
  expect_identical(
    unname(tools::md5sum(file.path(home, "v002_functions", v001))),
    unname(tools::md5sum(file.path(home, "v001_functions", v001)))
  )
  old_run <- readLines(file.path(home, "v001_run.R"))
  new_run <- readLines(file.path(home, "v002_run.R"))
  expect_identical(
    new_run[1],
    sub("\"v001\"", "\"v002\"", old_run[1], fixed = TRUE)
  )
  expect_identical(new_run[-1], old_run[-1])
  expect_identical(
    readLines(file.path(home, "CHANGELOG.md")),
    c(
      "# Changelog",
      "",
      "## v002",
      "",
      "- Started from v001 with `pbn::new_version()`.",
      "",
      "## v001",
      "",
      "- Created the project with `pbn::create_project()`."
    )
  )
  found <- project_findings(home)
  expect_identical(open_findings(found), character(0))

  # A frozen version without a change stays as it is.
  md5_v001 <- md5_of(file.path(home, "v001.frozen.md5"))
  freeze_version("v002", home)
  md5_v002 <- md5_of(file.path(home, "v002.frozen.md5"))
  expect_message(
    new_version("v002", home = home),
    "v002 stays frozen in v002.frozen.md5",
    fixed = TRUE
  )
  expect_identical(md5_of(file.path(home, "v001.frozen.md5")), md5_v001)
  expect_identical(md5_of(file.path(home, "v002.frozen.md5")), md5_v002)
  expect_identical(
    readLines(file.path(home, "v003_run.R"))[1],
    sub("\"v001\"", "\"v003\"", old_run[1], fixed = TRUE)
  )
  expect_identical(open_findings(project_findings(home)), character(0))
  # A new version starts from the newest version only.
  expect_error(
    new_version("v002", "v005", home = home),
    paste0(
      "new_version() starts a new version from the newest version, v003, ",
      "and v002 is older. Give from = \"v003\"."
    ),
    fixed = TRUE
  )
  expect_false(file.exists(file.path(home, "v005_run.R")))
})

test_that("new_version stops before it writes anything on a target that exists, a changed frozen version, an older target and a run script without the call", {
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  suppressMessages(new_version("v001", home = home))
  before <- file_states(home)
  expect_error(
    new_version("v001", home = home),
    paste0(
      "new_version() writes no file that is already there. These files and ",
      "folders of v002 exist in ",
      home,
      ": v002_run.R, v002_functions. Give another version as `to`."
    ),
    fixed = TRUE
  )
  expect_error(
    new_version("v002", "v001", home = home),
    "These files and folders of v001 exist in ",
    fixed = TRUE
  )
  write_lines(home, "v002.frozen.md5", "x")
  expect_error(
    new_version("v001", "v002", home = home),
    ": v002_run.R, v002_functions, v002.frozen.md5. Give",
    fixed = TRUE
  )
  unlink(file.path(home, "v002.frozen.md5"))
  expect_error(
    new_version("v005", home = home),
    paste0(
      "new_version() needs v005_run.R and v005_functions/ in ",
      home,
      ". Give the folder of the project as `home`, or give a version that ",
      "exists as `from`."
    ),
    fixed = TRUE
  )

  # v002 is the newest version. A new version starts from it, and it MUST be
  # newer.
  expect_error(
    new_version("v001", "v003", home = home),
    paste0(
      "new_version() starts a new version from the newest version, v002, ",
      "and v001 is older. Give from = \"v002\"."
    ),
    fixed = TRUE
  )
  expect_error(
    new_version("v002", "v000", home = home),
    paste0(
      "new_version() makes the newest version, and v000 is not newer than ",
      "v002. Give a newer version as `to`."
    ),
    fixed = TRUE
  )

  freeze_version("v002", home)
  # The bytes, because writeLines() gives CR LF line ends on Windows.
  run_bytes <- readBin(file.path(home, "v002_run.R"), "raw", 100000)
  cat("x <- 2\n", file = file.path(home, "v002_run.R"), append = TRUE)
  write_lines(home, "v002_functions/new.R", "n <- function() return(1)")
  expect_error(
    new_version("v002", home = home),
    paste0(
      "v002 is frozen, and v002.frozen.md5 does not match the files of v002:\n",
      "  v002_functions/new.R: added\n",
      "  v002_run.R: changed\n",
      "Put the files back as they were, or run pbn::freeze_version(\"v002\") ",
      "to record the change as intended."
    ),
    fixed = TRUE
  )
  unlink(file.path(home, c("v002_functions/new.R", "v002.frozen.md5")))
  writeBin(run_bytes, file.path(home, "v002_run.R"))

  write_lines(home, "v005_run.R", "x <- 1")
  write_lines(home, "v005_functions/f.R", "f <- function() return(1)")
  expect_error(
    new_version("v005", home = home),
    paste0(
      "new_version() needs one call pbn::initialize_project(version = ",
      "\"v005\") in v005_run.R, and it found 0."
    ),
    fixed = TRUE
  )
  unlink(file.path(home, c("v005_run.R", "v005_functions")), recursive = TRUE)
  # The test changed v002_run.R and put it back, so its time changed.
  expect_identical(
    file_states(home)[, c("file", "md5")],
    before[, c("file", "md5")]
  )
  expect_error(new_version("v1", home = home), "`version` must be")
  expect_error(
    new_version("v999", home = home),
    "There is no version after v999.",
    fixed = TRUE
  )
})

test_that("new_version changes the version argument by its name or its place, and no other string", {
  home <- local_empty_home()
  write_lines(
    home,
    "v001_run.R",
    c(
      "pbn::initialize_project(",
      "  home = \".\",",
      "  folders = c(main = \"../v001\"),",
      "  version = 'v001'",
      ")",
      "x <- \"v001\""
    )
  )
  write_lines(home, "v001_functions/f.R", "f <- function() return(1)")
  suppressMessages(new_version("v001", home = home))
  expect_identical(
    readLines(file.path(home, "v002_run.R")),
    c(
      "pbn::initialize_project(",
      "  home = \".\",",
      "  folders = c(main = \"../v001\"),",
      "  version = \"v002\"",
      ")",
      "x <- \"v001\""
    )
  )
  write_lines(
    home,
    "v003_run.R",
    "pbn::initialize_project(\"v003\", home = \".\", folders = c(main = \"x\"))"
  )
  write_lines(home, "v003_functions/f.R", "f <- function() return(1)")
  freeze_version("v002", home)
  suppressMessages(new_version("v003", home = home))
  expect_identical(
    readLines(file.path(home, "v004_run.R")),
    "pbn::initialize_project(\"v004\", home = \".\", folders = c(main = \"x\"))"
  )
  # The CHANGELOG.md that new_version() created has a section for each new
  # version.
  expect_identical(
    readLines(file.path(home, "CHANGELOG.md")),
    c(
      "# Changelog",
      "",
      "## v004",
      "",
      "- Started from v003 with `pbn::new_version()`.",
      "",
      "## v002",
      "",
      "- Started from v001 with `pbn::new_version()`."
    )
  )
})

test_that("new_version and verify() run the new version of a new project", {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  suppressMessages(new_version("v001", home = home))
  out <- utils::capture.output(res <- verify_result("v002", home))
  expect_identical(attr(res, "verdict"), "PASS")
  expect_true(file.exists(file.path(
    home,
    "results/v002",
    "known",
    "check.csv"
  )))
})

test_that("create_project stops before it writes anything when the package cohort is not installed, with the line that installs it", {
  home <- local_empty_home()
  local_mocked_bindings(cohort_installed = function() return(FALSE))
  expect_error(
    create_project(home = home),
    paste0(
      "create_project() writes a project whose data step cohort needs the ",
      "package cohort, and cohort is not installed. Install it with ",
      "pak::pak(c(\"raubreywhite/pbn\", \"raubreywhite/cohort\")), and run ",
      "create_project() again."
    ),
    fixed = TRUE
  )
  expect_identical(
    list.files(home, all.files = TRUE, no.. = TRUE),
    character(0)
  )
})

test_that("create_project removes each file and folder that it created when a write stops, and a second call works", {
  home <- local_empty_home()
  write_lines(home, "adhoc/notes.txt", "mine")
  dir.create(file.path(home, "v001_functions"))
  real_write <- write_text
  seen <- new.env()
  failing_write <- function(file, lines) {
    if (basename(file) == "fit_risk_difference.R") {
      seen$files <- list.files(home, recursive = TRUE, all.files = TRUE)
      stop("the disk is full")
    }
    return(real_write(file, lines))
  }
  with_mocked_bindings(
    expect_error(create_project(home = home), "the disk is full", fixed = TRUE),
    write_text = failing_write
  )
  # The call wrote files before the error.
  expect_true(all(
    c("pbn.yml", "AGENTS.md", "v001_functions/data_raw.R") %in% seen$files
  ))
  # It removed them, and kept the file and the folder that were there.
  expect_identical(
    sort(list.files(
      home,
      recursive = TRUE,
      all.files = TRUE,
      include.dirs = TRUE
    )),
    c("adhoc", "adhoc/notes.txt", "v001_functions")
  )
  suppressMessages(create_project(home = home))
  expect_identical(open_findings(project_findings(home)), character(0))
})

test_that("new_version removes each file and folder that it created, also the vNNN.frozen.md5, and puts CHANGELOG.md back when a step stops", {
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  before <- file_states(home)[, c("file", "md5")]
  half_copy <- function(from, to) {
    dir.create(to)
    file.copy(file.path(from, "_cfg.R"), to)
    stop("the disk is full")
  }
  with_mocked_bindings(
    expect_error(
      new_version("v001", home = home),
      "the disk is full",
      fixed = TRUE
    ),
    copy_folder = half_copy
  )
  expect_identical(file_states(home)[, c("file", "md5")], before)

  half_changelog <- function(file, from, to) {
    writeLines("half", file)
    stop("the disk is full")
  }
  with_mocked_bindings(
    expect_error(
      new_version("v001", home = home),
      "the disk is full",
      fixed = TRUE
    ),
    add_changelog_section = half_changelog
  )
  expect_identical(file_states(home)[, c("file", "md5")], before)

  # A vNNN.frozen.md5 that was there before the call stays.
  freeze_version("v001", home)
  frozen <- file_states(home)[, c("file", "md5")]
  with_mocked_bindings(
    expect_error(
      new_version("v001", home = home),
      "the disk is full",
      fixed = TRUE
    ),
    copy_folder = half_copy
  )
  expect_identical(file_states(home)[, c("file", "md5")], frozen)

  expect_message(
    new_version("v001", home = home),
    "v001 stays frozen in v001.frozen.md5",
    fixed = TRUE
  )
  expect_identical(open_findings(project_findings(home)), character(0))
})

test_that("new_version says that CHANGELOG.md already has the section of the new version, and leaves the file as it is", {
  home <- local_empty_home()
  suppressMessages(create_project(home = home))
  log <- file.path(home, "CHANGELOG.md")
  writeLines(c(readLines(log), "", "## v002", "", "- Planned."), log)
  before <- md5_of(log)
  expect_message(
    new_version("v001", home = home),
    paste0(
      "new_version(): v001 is now frozen in v001.frozen.md5. Wrote v002_run.R ",
      "and v002_functions/. CHANGELOG.md already has the section ## v002."
    ),
    fixed = TRUE
  )
  expect_identical(md5_of(log), before)
})
