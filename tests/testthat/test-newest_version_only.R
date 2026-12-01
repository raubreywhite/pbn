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
    blocks_list = list(fn("blocks"), "blocks <- list()"),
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
      paste0("x <- \"", other, "_results/real\"")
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
    results_contract = list(paste0(v, "_results/results.qs2"), NULL),
    scenario_checks = list(
      paste0(v, "_results/null/check.csv"),
      c("assertion,pass", "a,FALSE")
    ),
    real_results_are_fake = list(paste0(v, "_results/real/results.qs2"), NULL),
    unknown_path = list(paste0(v, "_results/stray.txt"), "x")
  ))
}

# A project of local_project() with the frozen version v01 and the newest
# version v02, a copy of v01, on the rule set `set`. A set older than
# house_2026_11_19 has no frozen_versions_unchanged and no vNN_frozen.md5 in
# its layout, so v01 there has no vNN_frozen.md5.
local_two_versions <- function(set, env = parent.frame()) {
  p <- local_project(env = env)
  home <- p$home
  write_lines(home, "pbn.yml", paste0("extends: ", set))
  unlink(file.path(home, "manuscript", "manual", "v01_AB.docx"))
  # AGENTS.md, and the call of copy_outputs() that v02_run.R gets as v02.
  if (set_is_from(set, "house_2026_12_01")) {
    meet_house_2026_12_01(home)
  }
  for (f in c(
    "v01_run.R",
    file.path("v01_functions", dir(file.path(home, "v01_functions")))
  )) {
    to <- sub("^v01", "v02", f)
    write_lines(home, to, gsub("v01", "v02", readLines(file.path(home, f))))
  }
  write_lines(
    home,
    "CHANGELOG.md",
    c(
      "# Changelog",
      "",
      "## v01",
      "",
      "- First.",
      "",
      "## v02",
      "",
      "- Second."
    )
  )
  if (set_is_from(set, "house_2026_11_19")) {
    suppressMessages(utils::capture.output(freeze_version("v01", home)))
  }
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
  writeLines(sub(paste0("\"", v, "\""), "\"v09\"", readLines(run)), run)
  dir.create(file.path(home, paste0(v, "_results")), showWarnings = FALSE)
  qs2::qs_save(
    valid_results(),
    file.path(home, faults$results_contract[[1]])
  )
  x <- valid_results()
  x$manifest$fake_real_data <- TRUE
  dir.create(dirname(file.path(home, faults$real_results_are_fake[[1]])))
  qs2::qs_save(x, file.path(home, faults$real_results_are_fake[[1]]))
  return(invisible(faults))
}

# The findings of the rule `rule` that are not PASS.
non_pass <- function(found, rule) {
  return(found[found$rule == rule & found$status != "PASS", , drop = FALSE])
}

newest_set <- utils::tail(house_sets(), 1)

test_that("the newest rule set has each rule that reads the newest version only", {
  p <- local_two_versions(newest_set)
  found <- project_findings(p$home)
  expect_true(all(names(newest_only_faults("v02", "v01")) %in% found$rule))
  expect_identical(failed_rules(found), character(0))
})

for (set in house_sets()) {
  test_that(
    paste(
      "under",
      set,
      "a fault in the frozen v01 gives no finding of the rules of the newest version"
    ),
    {
      p <- local_two_versions(set)
      write_faults(p$home, "v01", "v02")
      found <- project_findings(p$home)
      for (rule in names(newest_only_faults("v01", "v02"))) {
        expect_identical(non_pass(found, rule)$path, character(0), label = rule)
      }
      frozen <- if (set_is_from(set, "house_2026_11_19")) {
        "frozen_versions_unchanged"
      }
      expect_identical(failed_rules(found), as.character(frozen))
    }
  )

  test_that(
    paste(
      "under",
      set,
      "the same fault in the newest v02 gives the finding of each rule"
    ),
    {
      p <- local_two_versions(set)
      faults <- write_faults(p$home, "v02", "v01")
      found <- project_findings(p$home)
      for (rule in intersect(names(faults), found$rule)) {
        paths <- non_pass(found, rule)$path
        expect_true(faults[[rule]][[1]] %in% paths, label = rule)
      }
      expect_false("frozen_versions_unchanged" %in% failed_rules(found))
    }
  )
}

test_that("a code rule still reads an .R file outside the version folders", {
  p <- local_two_versions(newest_set)
  write_lines(p$home, "adhoc/x.R", "x <- \"/home/a/x.csv\"")
  found <- project_findings(p$home)
  expect_identical(non_pass(found, "no_absolute_paths")$path, "adhoc/x.R")
})
