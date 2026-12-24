# The rules on results, blocks and output in each scenario folder of the newest version.

# The project of local_project() with the blocks of `...`, run and saved in this R session
# for the scenarios `only`.
run_project <- function(
  only = NULL,
  env = parent.frame(),
  fake_real_data = FALSE
) {
  p <- local_project(env = env)
  known_has_output(p$home)
  write_blocks_file(p$home, sheet = sheet_block, plot = figure_block())
  run <- save_run(p, only = only, env = env, fake_real_data = fake_real_data)
  if (inherits(run$err, "error")) {
    stop(conditionMessage(run$err))
  }
  utils::capture.output(make_outputs(run$scenarios))
  return(p)
}

results_rules <- c("results_contract", "results_current", "results_pbn")

# The paths of the FAIL findings of the rule `rule`.
failed_paths <- function(found, rule) {
  return(found$path[found$rule == rule & found$status == "FAIL"])
}

test_that("the rules on results, blocks and output pass each scenario folder of a run with real, fake and stacked results", {
  p <- run_project()
  found <- project_findings(p$home)
  expect_identical(open_findings(found), character(0))
  for (rule in c(
    results_rules,
    "blocks_list",
    "check_blocks",
    "drawings_current"
  )) {
    expect_rule_green(rule, found)
  }
  # Each scenario folder gives its own findings.
  for (s in c("known", "null", "real")) {
    file.remove(file.path(p$home, "results/v001", s, "results.qs2"))
  }
  found <- project_findings(p$home)
  for (rule in results_rules) {
    expect_identical(
      failed_paths(found, rule),
      paste0("results/v001/", c("known", "null", "real"), "/results.qs2")
    )
  }
})

test_that("each scenario folder with results needs its blocks.qs2, also in a project without manuscript/blocks.R", {
  p <- run_project()
  files <- paste0("results/v001/", c("known", "null", "real"), "/blocks.qs2")
  file.remove(file.path(p$home, files))
  expect_identical(
    failed_paths(project_findings(p$home), "check_blocks"),
    files
  )
  file.remove(file.path(p$home, "manuscript/blocks.R"))
  found <- rule_findings(p$home, "check_blocks")
  expect_identical(found$status, rep("FAIL", 3))
  expect_identical(found$path, files)
})

test_that("check_blocks compares a stack with simulation 1, which its stamp names", {
  p <- run_project()
  file <- file.path(p$home, "results/v001/null/sims_gitexclude/sim_0001.qs2")
  x <- qs2::qs_read(file)
  x$table1$events[1] <- x$table1$events[1] + 1
  qs2::qs_save(x, file)
  expect_identical(
    failed_paths(project_findings(p$home), "check_blocks"),
    "results/v001/null/blocks.qs2"
  )
})

test_that("save_results() records in the manifest and in the stamp of the blocks whether make_outputs() draws the scenario", {
  p <- run_project()
  want <- c(known = TRUE, null = FALSE, real = TRUE)
  for (s in names(want)) {
    folder <- file.path(p$home, "results/v001", s)
    expect_identical(results_manifest(folder)[["output"]], want[[s]], info = s)
    stamp <- stamp_in_file(file.path(folder, "blocks.qs2"))
    expect_identical(stamp$manifest_extra[["output"]], want[[s]], info = s)
  }
})

test_that("drawings_current reads each scenario whose manifest has output TRUE, also when the folder and its record are gone", {
  p <- run_project()
  expect_false(dir.exists(file.path(p$home, "results/v001/null/output")))
  folder <- file.path(p$home, "results/v001", c("known", "real"))
  unlink(file.path(folder, "output"), recursive = TRUE)
  expect_true(all(file.remove(file.path(folder, "output.drawn.tsv"))))
  names <- c("data_behind_figures.xlsx", "fig_1_a.png", "tables.xlsx")
  expect_setequal(
    failed_paths(project_findings(p$home), "drawings_current"),
    c(
      paste0("results/v001/known/output/fake_data_", names),
      paste0("results/v001/real/output/", names)
    )
  )
})

test_that("the rules on results fail when run.md names a run on real data and there are no real results", {
  p <- run_project()
  unlink(file.path(p$home, "results/v001/real"), recursive = TRUE)
  why <- paste0(
    "results/v001/real/results.qs2: there is no such file, and ",
    "results/v001/run.md names a run on real data"
  )
  found <- project_findings(p$home)
  for (rule in results_rules) {
    expect_identical(failed_paths(found, rule), "results/v001/real/results.qs2")
    expect_identical(
      found$detail[found$rule == rule],
      with_fix(rule, why)
    )
  }
  # A later run without real does not hide the earlier one in the section History.
  save_run(p, only = "known")
  expect_identical(
    failed_paths(project_findings(p$home), "results_contract"),
    "results/v001/real/results.qs2"
  )
  # A clone has the run log and the real results only.
  q <- run_project()
  unlink(
    file.path(q$home, "results/v001", c("known", "null")),
    recursive = TRUE
  )
  expect_identical(open_findings(project_findings(q$home)), character(0))
})

test_that("results from fake real data are no real results when run.md names a run on real data", {
  p <- run_project()
  run <- save_run(p, only = "real", fake_real_data = TRUE)
  utils::capture.output(make_outputs(run$scenarios))
  file <- "results/v001/real/results.qs2"
  expect_true(file.exists(file.path(p$home, file)))
  found <- project_findings(p$home)
  for (rule in results_rules) {
    expect_identical(failed_paths(found, rule), file)
    expect_identical(
      found$detail[found$rule == rule],
      with_fix(
        rule,
        paste0(
          file,
          ": its values are not real, and results/v001/run.md names a run on ",
          "real data"
        )
      )
    )
  }
  # Real results again.
  run <- save_run(p, only = "real")
  utils::capture.output(make_outputs(run$scenarios))
  expect_identical(open_findings(project_findings(p$home)), character(0))
})

test_that("a project with fake runs only passes, also with real on fake real data", {
  p <- run_project(only = c("known", "null"))
  expect_identical(open_findings(project_findings(p$home)), character(0))

  # make_outputs() does not draw the scenario null, so it has no output folder.
  p <- run_project(only = "null")
  expect_identical(
    list.dirs(file.path(p$home, "results/v001"), recursive = FALSE),
    file.path(p$home, "results/v001/null")
  )
  expect_false(dir.exists(file.path(p$home, "results/v001/null/output")))
  # expect_null() checks no kind, and its limit is wide. No other rule fails.
  expect_identical(
    open_findings(project_findings(p$home)),
    c(rep("estimates_checked ", 2), "fake_displays results/v001")
  )

  q <- run_project(fake_real_data = TRUE)
  unlink(file.path(q$home, "results/v001/real"), recursive = TRUE)
  expect_identical(open_findings(project_findings(q$home)), character(0))
})

test_that("log_names_real() reads the last run and the history", {
  home <- withr::local_tempdir()
  names_real <- function(...) {
    write_lines(home, "results/v001/run.md", c(...))
    return(log_names_real(home, "v001"))
  }
  history <- function(result, scenarios) {
    return(c(
      "## History",
      "",
      paste0(
        "| 2026-01-01 10:00:00 | ",
        result,
        " | ",
        scenarios,
        " | 1 | 1 | 1 | 1 | 1 |"
      )
    ))
  }
  expect_false(log_names_real(home, "v001"))
  expect_true(names_real("- Scenarios of this run: known and real."))
  expect_true(names_real("- Scenarios of this run: real."))
  expect_false(names_real("- Scenarios of this run: known and real_2."))
  expect_false(names_real(
    "- Scenarios of this run: known and real.",
    "- The scenario `real` ran on fake real data: the folders."
  ))
  expect_true(names_real(history("All 2 assertions passed", "real, known")))
  expect_false(names_real(history("All 2 assertions passed", "known, unreal")))
  expect_false(names_real(history(
    "No assertion, fake real data",
    "real, known"
  )))
  # A number stands for each scenario of CFG$scenarios.
  expect_false(names_real(history("All 2 assertions passed", "3")))
  write_lines(
    home,
    "results/v001/scenarios.csv",
    c("scenario,selected,expect", "real,TRUE,FALSE")
  )
  expect_true(names_real(history("All 2 assertions passed", "3")))
})

test_that("results_pbn reads the disk, names the run script and each file that came or went, and passes a change in manuscript/", {
  p <- run_project()
  write_lines(
    p$home,
    "manuscript/formatters.R",
    c(plain_formatters, "more <- 1")
  )
  expect_identical(rule_findings(p$home, "results_pbn")$status, "PASS")
  write_lines(p$home, "v001_functions/.new.txt", "x")
  file.remove(file.path(p$home, "v001_functions/double_it.R"))
  cat("x <- 1\n", file = file.path(p$home, "v001_run.R"), append = TRUE)
  # git ignores the results.
  if (nzchar(Sys.which("git"))) {
    git_in(p$home, "init", "-q")
  }
  found <- rule_findings(p$home, "results_pbn")
  file <- paste0("results/v001/", c("known", "null", "real"), "/results.qs2")
  expect_identical(
    found$detail,
    with_fix(
      "results_pbn",
      paste0(
        file,
        ": it comes from other code than the files on the disk now: v001_run.R ",
        "changed or went, v001_functions/.new.txt is new, ",
        "v001_functions/double_it.R went"
      )
    )
  )
})

test_that("results_pbn fails a table with one value for each person of one simulation of a stack", {
  p <- run_project()
  file <- file.path(p$home, "results/v001/null/results.qs2")
  x <- qs2::qs_read(file)
  n <- x$manifest$n_rows_by_sim$n_rows_data[1]
  x$people <- data.frame(sim = rep(1:3, each = n), value = 1)
  qs2::qs_save(x, file)
  found <- project_findings(p$home)
  expect_identical(
    failed_paths(found, "results_pbn"),
    "results/v001/null/results.qs2"
  )
  expect_match(
    found$detail[found$rule == "results_pbn"],
    "person_rows_by_sim: x$people in simulation 1",
    fixed = TRUE
  )
  # writeit reads the stack as one table, so only pbn finds it.
  expect_identical(failed_paths(found, "results_contract"), character(0))
})

test_that("only the newest version counts, and a new version without a run gives a SKIP", {
  p <- run_project()
  file.remove(file.path(p$home, "results/v001/known/results.qs2"))
  suppressMessages(new_version("v001", home = p$home))
  found <- project_findings(p$home)
  for (rule in c(results_rules, "check_blocks", "drawings_current")) {
    expect_identical(
      found$detail[found$rule == rule],
      "there is no folder results/v002/<scenario>/ yet"
    )
  }
})

# A one-file project whose real/ holds the values and the stamp of the blocks of fake/, as
# real values, as import_blocks() writes them.
imported_project <- function(env = parent.frame()) {
  p <- local_project(env = env)
  write_blocks_file(p$home, sheet = sheet_block)
  make_one_file_script(p)
  run <- save_run(
    p,
    env = env,
    one_file_home = "N:/x",
    one_file_folders = c(main = "N:/d")
  )
  if (inherits(run$err, "error")) {
    stop(conditionMessage(run$err))
  }
  values <- qs2::qs_read(file.path(p$home, "results/v001/fake/blocks.qs2"))
  stamp <- attr(values, "writeit_blocks")
  attr(values, "writeit_blocks") <- NULL
  stamp$fake <- FALSE
  write_lines(p$home, "results/v001/real/export_blocks.txt", "pages")
  utils::capture.output(
    writeit::write_blocks(
      values,
      file.path(p$home, "results/v001/real/blocks.qs2"),
      stamp
    ),
    make_outputs()
  )
  return(p)
}

test_that("the imported real blocks of a one-file version need no results file, and the rules check their stamp", {
  p <- imported_project()
  found <- project_findings(p$home)
  expect_identical(open_findings(found), character(0))
  # results_contract has no real results file to read, and says so.
  expect_identical(
    found$path[found$rule == "results_contract"],
    "results/v001/real/results.qs2"
  )
  expect_identical(found$status[found$rule == "results_contract"], "SKIP")
  expect_rule_green("check_blocks", found)
  expect_rule_green("results_pbn", found)

  # The folder fake/ is an own scenario, which needs its results.
  file.remove(file.path(p$home, "results/v001/fake/results.qs2"))
  found <- project_findings(p$home)
  expect_identical(
    failed_paths(found, "results_contract"),
    "results/v001/fake/results.qs2"
  )

  # The stamp is compared with the code on the disk.
  q <- imported_project()
  write_lines(q$home, "v001_functions/double_it.R", "double_it <- 2")
  real <- "results/v001/real/blocks.qs2"
  expect_true(
    real %in% failed_paths(project_findings(q$home), "results_current")
  )
  q <- imported_project()
  cat("x <- 1\n", file = file.path(q$home, "v001_run.R"), append = TRUE)
  expect_true(real %in% failed_paths(project_findings(q$home), "results_pbn"))
})

test_that("estimates_checked compares the names of without_check with the kinds in the stamp of imported real blocks", {
  p <- imported_project()
  folders <- scenario_folders(p$home, "v001")
  unlink(
    file.path(p$home, "results/v001", setdiff(folders, "real")),
    recursive = TRUE
  )
  status <- function(kind) {
    write_pbn_yml(
      p$home,
      paste0("rules: {estimates_checked: {without_check: {", kind, ": a}}}")
    )
    return(rule_findings(p$home, "estimates_checked")$status)
  }
  expect_identical(status("table1"), "SKIP")
  expect_identical(status("table2"), c("FAIL", "SKIP"))
})

# Changes the element `name` of manifest_extra of the stamp of the imported blocks of `p`.
change_stamp <- function(p, name, value) {
  file <- file.path(p$home, "results/v001/real/blocks.qs2")
  values <- qs2::qs_read(file)
  stamp <- attr(values, "writeit_blocks")
  stamp$manifest_extra[name] <- list(value)
  if (is.null(value)) {
    stamp$manifest_extra[[name]] <- NULL
  }
  attr(values, "writeit_blocks") <- stamp
  return(qs2::qs_save(values, file))
}

test_that("results_pbn fails imported blocks whose stamp has no valid run_script_md5", {
  real <- "results/v001/real/blocks.qs2"
  for (bad in list(NULL, NA_character_, "x")) {
    p <- imported_project()
    change_stamp(p, "run_script_md5", bad)
    found <- rule_findings(p$home, "results_pbn")
    expect_identical(found$path, real)
    expect_identical(
      found$detail,
      with_fix(
        "results_pbn",
        paste0(real, ": its stamp has no valid run_script_md5")
      )
    )
  }
})

test_that("real/ of a one-file version without blocks.qs2, or with results.qs2, is an ordinary scenario", {
  results <- "results/v001/real/results.qs2"
  # Only the pages of the server, which nobody imported.
  p <- imported_project()
  file.remove(file.path(p$home, "results/v001/real/blocks.qs2"))
  found <- project_findings(p$home)
  for (rule in results_rules) {
    expect_identical(failed_paths(found, rule), results)
  }
  # No folder, and a run log that names a run on real data.
  unlink(file.path(p$home, "results/v001/real"), recursive = TRUE)
  expect_identical(open_findings(project_findings(p$home)), character(0))
  write_lines(
    p$home,
    "results/v001/run.md",
    "- Scenarios of this run: known, null and real."
  )
  found <- project_findings(p$home)
  for (rule in results_rules) {
    expect_identical(failed_paths(found, rule), results)
  }
  # A results file beside the blocks gets the checks of a results file.
  q <- imported_project()
  qs2::qs_save(list(manifest = list()), file.path(q$home, results))
  found <- project_findings(q$home)
  expect_identical(failed_paths(found, "results_contract"), results)
  expect_identical(failed_paths(found, "results_pbn"), results)
})

test_that("blocks_only comes from the scenario folder and not from the parameters, in both directions", {
  # The file that the stamp of null names is gone. blocks_only TRUE would not compare it.
  p <- run_project()
  file.remove(file.path(
    p$home,
    "results/v001/null/sims_gitexclude/sim_0001.qs2"
  ))
  set <- yaml::read_yaml(system.file(
    "rules",
    paste0(pbn_set, ".yml"),
    package = "pbn"
  ))
  status_with <- function(blocks_only) {
    params <- set$check_blocks[names(set$check_blocks) != "level"]
    params$blocks_only <- blocks_only
    found <- do.call(
      all_rules()$check_blocks$fn,
      c(list(p$home, pbn_scope(p$home)), params)
    )
    return(found$path[found$status == "FAIL"])
  }
  file <- "results/v001/null/blocks.qs2"
  expect_identical(status_with(FALSE), file)
  expect_identical(
    status_with(TRUE),
    file,
    label = "check_blocks with blocks_only TRUE"
  )
  for (given in c(TRUE, FALSE)) {
    for (computed in c(TRUE, FALSE)) {
      got <- scenario_args(list(blocks_only = given), "real", computed)
      expect_identical(got$blocks_only, computed)
    }
  }
})

test_that("a folder real/ with blocks and no results fails in a project that is not one-file", {
  p <- run_project()
  file.remove(file.path(p$home, "results/v001/real/results.qs2"))
  found <- project_findings(p$home)
  for (rule in c(results_rules, "check_blocks")) {
    expect_length(failed_paths(found, rule), 1)
  }
})

test_that("each rule that reads output reads what git ignores", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- run_project()
  write_lines(p$home, ".gitignore", c("*gitexclude*", "results/"))
  git_in(p$home, "init", "-q")
  out <- "results/v001/known/output/"
  write_lines(p$home, paste0(out, "fig_2_b.png"), "x")
  write_lines(p$home, paste0(out, ".fake_data_nonum_a.csv"), "x")
  write_lines(p$home, paste0(out, "deep/nonum_b.csv"), "x")
  write_lines(p$home, "results/v001/known/check.csv", c("pass", "FALSE"))
  found <- project_findings(p$home)
  expect_true(
    paste0(out, "fig_2_b.png") %in% failed_paths(found, "fake_data_names")
  )
  expect_identical(
    failed_paths(found, "no_nonum_outputs"),
    paste0(out, "deep/nonum_b.csv")
  )
  expect_identical(
    failed_paths(found, "scenario_checks"),
    "results/v001/known/check.csv"
  )
  expect_true(
    paste0(out, "fig_2_b.png") %in% failed_paths(found, "display_numbering")
  )
})

test_that("drawings_current fails the old output of a scenario that make_outputs() no longer draws, until it is deleted", {
  p <- run_project()
  drawn <- function() {
    return(failed_paths(project_findings(p$home), "drawings_current"))
  }
  expect_identical(drawn(), character(0))
  # The scenario known now has no output.
  write_lines(p$home, "v001_functions/_cfg.R", cfg_lines())
  run <- save_run(p)
  expect_false(inherits(run$err, "error"))
  utils::capture.output(make_outputs(run$scenarios))
  output <- "results/v001/known/output"
  expect_setequal(
    drawn(),
    paste0(
      output,
      "/fake_data_",
      c("data_behind_figures.xlsx", "fig_1_a.png", "tables.xlsx")
    )
  )
  unlink(file.path(p$home, output), recursive = TRUE)
  expect_gt(length(drawn()), 0)
  unlink(file.path(p$home, paste0(output, ".drawn.tsv")))
  expect_identical(drawn(), character(0))
})
