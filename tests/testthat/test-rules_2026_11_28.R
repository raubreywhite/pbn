# The rule results_current.

# The status, the path and the detail of each finding of the rule `rule`.
rows_28 <- function(home, rule) {
  found <- project_findings(home)
  return(found[found$rule == rule, c("status", "path", "detail")])
}

# Writes results/`version`/`scenario`/results.qs2 in `home` with only a
# manifest. `md5` names the md5 of the run script and of the files of the
# functions folder, by default those on the disk now. The manifest holds that
# of the run script in run_script_md5, as save_results() writes it.
write_manifest_results <- function(
  home,
  version,
  scenario,
  md5 = source_md5(home, version)
) {
  folder <- file.path(home, "results", version, scenario)
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  script <- names(md5) == paste0(version, "_run.R")
  qs2::qs_save(
    list(
      manifest = list(
        version = version,
        source_md5 = md5[!script],
        run_script_md5 = unname(md5[script])
      )
    ),
    file.path(folder, "results.qs2")
  )
  return(invisible(file.path(folder, "results.qs2")))
}

# Copies the run script and the functions folder of v001 to v002, so that
# v002 is the newest version.
add_v002 <- function(home) {
  lines <- readLines(file.path(home, "v001_run.R"))
  write_lines(home, "v002_run.R", gsub("v001", "v002", lines, fixed = TRUE))
  dir.create(file.path(home, "v002_functions"))
  file.copy(
    list.files(file.path(home, "v001_functions"), full.names = TRUE),
    file.path(home, "v002_functions")
  )
  return(invisible(home))
}

results_current_pass <- paste(
  "in the newest version, every results/vNNN/<scenario>/results.qs2",
  "comes from the run script and the functions folder on the disk now"
)

# The detail of a FAIL of results_current for the file `f` and the first
# file `first` that differs.
stale_detail <- function(f, first) {
  return(with_fix(
    "results_current",
    paste0(
      f,
      ": the results of the scenario ",
      basename(dirname(f)),
      " come from other code than the files on the disk now. The first ",
      "file that differs is ",
      first
    )
  ))
}

test_that("the PASS line of results_current names the newest version", {
  q <- local_project()
  expect_identical(
    rows_28(q$home, "results_current"),
    data.frame(status = "PASS", path = "", detail = results_current_pass),
    ignore_attr = TRUE
  )
})

test_that("results_current passes results whose manifest holds the md5 of the code on the disk now", {
  p <- local_project()
  write_manifest_results(p$home, "v001", "real")
  write_manifest_results(p$home, "v001", "known")
  # A file of data for each person beside it that qs2 cannot read: the rule
  # never opens it.
  writeLines(
    "not qs2",
    file.path(p$home, "results/v001", "real", "results_gitexclude.qs2")
  )
  expect_identical(
    rows_28(p$home, "results_current"),
    data.frame(status = "PASS", path = "", detail = results_current_pass),
    ignore_attr = TRUE
  )
  expect_rule_green("results_current", project_findings(p$home))
})

test_that("results_current fails results whose manifest differs from the code on the disk now, and names the scenario and the first file that differs", {
  p <- local_project()
  write_manifest_results(p$home, "v001", "real")
  write_manifest_results(p$home, "v001", "known")
  write_lines(
    p$home,
    "v001_functions/double_it.R",
    "double_it <- function(x) return(3 * x)"
  )
  write_lines(p$home, "v001_functions/get_data.R", c(get_data_lines(), "# x"))
  f_known <- "results/v001/known/results.qs2"
  f_real <- "results/v001/real/results.qs2"
  expect_identical(
    rows_28(p$home, "results_current"),
    data.frame(
      status = c("FAIL", "FAIL"),
      path = c(f_known, f_real),
      detail = c(
        stale_detail(f_known, "v001_functions/double_it.R"),
        stale_detail(f_real, "v001_functions/double_it.R")
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_red("results_current", project_findings(p$home))
})

test_that("results_current names a changed run script, and a change in manuscript/ leaves the results current", {
  p <- local_project()
  write_blocks_file(p$home, "Table 1" = table1_block)
  write_manifest_results(p$home, "v001", "real")
  write_blocks_file(p$home, "Table 2" = table1_block)
  expect_identical(rows_28(p$home, "results_current")$status, "PASS")
  run <- file.path(p$home, "v001_run.R")
  writeLines(c(readLines(run), "x <- 1"), run)
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail("results/v001/real/results.qs2", "v001_run.R")
  )
})

test_that("results_current names a file that is only in the manifest, or only on the disk", {
  p <- local_project()
  md5 <- source_md5(p$home, "v001")
  write_manifest_results(
    p$home,
    "v001",
    "real",
    c(md5, "v001_functions/aaa_gone.R" = strrep("a", 32))
  )
  f <- "results/v001/real/results.qs2"
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail(f, "v001_functions/aaa_gone.R")
  )
  write_manifest_results(p$home, "v001", "real")
  write_lines(p$home, "v001_functions/aab_new.R", "f <- function() return(1)")
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail(f, "v001_functions/aab_new.R")
  )
})

test_that("results_current ignores the stale results of an older version", {
  p <- local_project()
  write_manifest_results(
    p$home,
    "v001",
    "real",
    c(v001_run.R = strrep("0", 32))
  )
  add_v002(p$home)
  write_manifest_results(p$home, "v002", "real")
  expect_identical(
    rows_28(p$home, "results_current"),
    data.frame(status = "PASS", path = "", detail = results_current_pass),
    ignore_attr = TRUE
  )
  # The same stale manifest in the newest version fails.
  write_manifest_results(
    p$home,
    "v002",
    "real",
    c(v002_run.R = strrep("0", 32))
  )
  expect_identical(
    rows_28(p$home, "results_current")$path,
    "results/v002/real/results.qs2"
  )
})

test_that("results_current reads the results of the disk, also when git ignores them", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- local_project()
  # .gitignore of local_project() ignores results/v001/.
  git_in(p$home, "init", "-q")
  f <- write_manifest_results(
    p$home,
    "v001",
    "real",
    c(v001_run.R = strrep("0", 32))
  )
  expect_false("results/v001/real/results.qs2" %in% project_entries(p$home))
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail("results/v001/real/results.qs2", "v001_functions/_cfg.R")
  )
})

test_that("results_current fails a manifest that names a file twice, also when its first md5 is current", {
  p <- local_project()
  md5 <- source_md5(p$home, "v001")
  twice <- c(md5, md5["v001_functions/double_it.R"])
  twice[length(twice)] <- strrep("b", 32)
  write_manifest_results(p$home, "v001", "real", twice)
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail("results/v001/real/results.qs2", "v001_functions/double_it.R")
  )
})
