# The rules that read the code or the results of a version read only the
# newest version. A frozen version cannot change, so a fault there gives no
# finding. The fault in the newest version gives the finding as before, and
# frozen_versions_unchanged still fails a changed frozen version.

# The rules that read the newest version only, with the fault of each, for
# the version `v` and another version `other`. Each fault is a file of
# `lines` at the path `rel`. A NULL `lines` is a fault that the test writes
# itself.
newest_only_faults <- function(v, other) {
  fn <- function(name) return(paste0(v, "_functions/", name, ".R"))
  return(list(
    no_local_copy_of_pbn_function = list(
      fn("copy"),
      "read_results <- function(x) return(x)"
    ),
    run_script_initialises = list(paste0(v, "_run.R"), NULL),
    no_environment_variables = list(fn("env"), "x <- Sys.getenv(\"HOME\")"),
    comment_share = list(fn("comments"), c(paste0("# c", 1:5), "x <- 1")),
    no_escape_hatches = list(fn("hatch"), "x <- try(1)"),
    no_cross_version_reads = list(
      fn("cross"),
      paste0("x <- \"results/", other, "/real\"")
    ),
    loc_per_file = list(fn("long"), paste0("x", 1:1001, " <- 1")),
    cyclomatic_complexity = list(
      fn("complex"),
      c(
        "f <- function(x) {",
        paste0("  if (x == ", 1:16, ") return(", 1:16, ")"),
        "  return(0)",
        "}"
      )
    ),
    no_local_assign = list(fn("assign"), "x <- local(1)"),
    no_absolute_paths = list(fn("absolute"), "x <- \"/home/a/x.csv\""),
    no_plot_title = list(fn("title"), "x <- ggplot2::ggtitle(\"a\")"),
    no_plot_subtitle = list(
      fn("subtitle"),
      "x <- ggplot2::labs(subtitle = \"a\")"
    ),
    no_plot_caption = list(
      fn("caption"),
      "x <- ggplot2::labs(caption = \"a\")"
    ),
    results_contract = list(paste0("results/", v, "/one/results.qs2"), NULL),
    scenario_checks = list(
      paste0("results/", v, "/null/check.csv"),
      c("assertion,pass", "a,FALSE")
    ),
    real_results_are_fake = list(
      paste0("results/", v, "/real/results.qs2"),
      NULL
    ),
    unknown_path = list(paste0("results/", v, "/stray.txt"), "x")
  ))
}

# A project of local_project() with the frozen version v001 and the newest
# version v002, a copy of v001.
local_two_versions <- function(env = parent.frame()) {
  p <- local_project(env = env)
  home <- p$home
  for (f in c(
    "v001_run.R",
    file.path("v001_functions", dir(file.path(home, "v001_functions")))
  )) {
    to <- sub("^v001", "v002", f)
    write_lines(home, to, gsub("v001", "v002", readLines(file.path(home, f))))
  }
  write_lines(
    home,
    "CHANGELOG.md",
    c(
      "# Changelog",
      "",
      "## v001",
      "",
      "- First.",
      "",
      "## v002",
      "",
      "- Second."
    )
  )
  suppressMessages(utils::capture.output(freeze_version("v001", home)))
  return(p)
}

# Writes each fault of newest_only_faults() for the version `v`.
write_faults <- function(home, v, other) {
  faults <- newest_only_faults(v, other)
  for (rule in names(faults)) {
    rel <- faults[[rule]][[1]]
    lines <- faults[[rule]][[2]]
    if (!is.null(lines)) {
      write_lines(home, rel, lines)
    }
  }
  run <- file.path(home, paste0(v, "_run.R"))
  writeLines(sub(paste0("\"", v, "\""), "\"v009\"", readLines(run)), run)
  dir.create(file.path(home, "results", v, "one"), recursive = TRUE)
  qs2::qs_save(
    list(manifest = list()),
    file.path(home, faults$results_contract[[1]])
  )
  x <- valid_results()
  x$manifest$fake <- TRUE
  dir.create(dirname(file.path(home, faults$real_results_are_fake[[1]])))
  qs2::qs_save(x, file.path(home, faults$real_results_are_fake[[1]]))
  return(invisible(faults))
}

# The findings of the rule `rule` that are not PASS.
non_pass <- function(found, rule) {
  return(found[found$rule == rule & found$status != "PASS", , drop = FALSE])
}

test_that("the rule set has each rule that reads the newest version only", {
  p <- local_two_versions()
  found <- project_findings(p$home)
  expect_true(all(names(newest_only_faults("v002", "v001")) %in% found$rule))
  expect_identical(failed_rules(found), character(0))
})

test_that("a fault in the frozen v001 gives no finding of the rules of the newest version", {
  p <- local_two_versions()
  write_faults(p$home, "v001", "v002")
  found <- project_findings(p$home)
  for (rule in names(newest_only_faults("v001", "v002"))) {
    expect_identical(non_pass(found, rule)$path, character(0), label = rule)
  }
  expect_identical(failed_rules(found), "frozen_versions_unchanged")
})

test_that("the same fault in the newest v002 gives the finding of each rule", {
  p <- local_two_versions()
  faults <- write_faults(p$home, "v002", "v001")
  found <- project_findings(p$home)
  for (rule in names(faults)) {
    paths <- non_pass(found, rule)$path
    expect_true(faults[[rule]][[1]] %in% paths, label = rule)
  }
  expect_false("frozen_versions_unchanged" %in% failed_rules(found))
})

test_that("a code rule still reads an .R file outside the version folders", {
  p <- local_two_versions()
  write_lines(p$home, "adhoc/x.R", "x <- \"/home/a/x.csv\"")
  found <- project_findings(p$home)
  expect_identical(non_pass(found, "no_absolute_paths")$path, "adhoc/x.R")
})
