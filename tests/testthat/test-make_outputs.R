# make_outputs(), with the scenarios of a run and alone.

out_path <- function(p, scenario, ...) {
  return(file.path(p$home, "results/v001", scenario, "output", ...))
}

# A project with the figure fig_1_a and the sheet tab_1_events, and output = TRUE for
# known. `shapes` counts the points of the figure.
output_project <- function(env = parent.frame()) {
  p <- local_project(env = env)
  known_has_output(p$home)
  write_blocks_file(
    p$home,
    "Figure 1" = figure_block(),
    "Table 1" = sheet_block
  )
  return(p)
}

real_files <- c("data_behind_figures.xlsx", "fig_1_a.png", "tables.xlsx")

# Runs make_outputs() without an argument in the folder of `p`, in an R session
# without a project. `err` is the message of its error, or "no error".
draw_alone <- function(p) {
  local_clean_state()
  withr::local_dir(p$home)
  out <- NULL
  err <- "no error"
  said <- utils::capture.output(suppressMessages(tryCatch(
    out <- make_outputs(),
    error = function(e) err <<- conditionMessage(e)
  )))
  return(list(out = out, said = said, err = err))
}

test_that("make_outputs(scenarios) draws the blocks of real and of each scenario with output = TRUE, and fake files have the prefix", {
  p <- output_project()
  run <- save_run(p)
  said <- utils::capture.output(out <- make_outputs(run$scenarios))
  expect_identical(list.files(out_path(p, "real")), real_files)
  expect_identical(
    list.files(out_path(p, "known")),
    paste0("fake_data_", real_files)
  )
  expect_false(dir.exists(out_path(p, "null")))
  expect_identical(
    out,
    data.frame(
      scenario = rep(c("real", "known"), each = 3),
      file = c(
        file.path("results/v001/real/output", real_files),
        file.path("results/v001/known/output", paste0("fake_data_", real_files))
      )
    )
  )
  expect_true(
    "pbn: the output of the scenario \"real\" is in results/v001/real/output/: 3 files." %in%
      said
  )
  expect_equal(
    openxlsx::read.xlsx(
      out_path(p, "real", "tables.xlsx"),
      "tab_1_events"
    )$events,
    read_results("v001", home = p$home)$table1$events
  )
})

test_that("make_outputs() takes no function, and needs initialize_project() for scenarios", {
  p <- output_project()
  run <- save_run(p, only = "known")
  fn <- function(results, dir) return(1)
  expect_identical(
    said_error(make_outputs(fn)),
    "`scenarios` must be a data.frame with the columns scenario and sims."
  )
  expect_match(said_error(make_outputs(fn, run$scenarios)), "unused argument")
  local_clean_state()
  expect_error(
    make_outputs(run$scenarios),
    "Call pbn::initialize_project() before pbn::make_outputs().",
    fixed = TRUE
  )
})

test_that("the manifest decides on fake output: real results from fake real data get the prefix, and a run on real data replaces it", {
  p <- output_project()
  run <- save_run(p, only = "real", fake_real_data = TRUE)
  init(p)
  utils::capture.output(make_outputs(run$scenarios))
  expect_identical(
    list.files(out_path(p, "real")),
    paste0("fake_data_", real_files)
  )
  run <- save_run(p, only = "real")
  init(p, fake_real_data = TRUE)
  utils::capture.output(make_outputs(run$scenarios))
  expect_identical(list.files(out_path(p, "real")), real_files)
})

test_that("make_outputs() alone draws again after a change of a drawing in manuscript/, without a run and without the state of a project", {
  p <- output_project()
  run <- save_run(p)
  utils::capture.output(make_outputs(run$scenarios))
  results <- md5_of(file.path(p$home, "results/v001/real/results.qs2"))
  blocks <- md5_of(file.path(p$home, "results/v001/real/blocks.qs2"))
  figure <- md5_of(out_path(p, "real", "fig_1_a.png"))
  table <- md5_of(out_path(p, "real", "tables.xlsx"))
  log <- md5_of(file.path(p$home, "results/v001/run.md"))

  file <- file.path(p$home, "manuscript/blocks.R")
  lines <- readLines(file)
  writeLines(
    sub("geom_point(", "geom_point(size = 9, ", lines, fixed = TRUE),
    file
  )
  got <- draw_alone(p)
  expect_identical(got$out$scenario, rep(c("real", "known"), each = 3))
  expect_false(md5_of(out_path(p, "real", "fig_1_a.png")) == figure)
  # Nothing else changed: no results, no value, no table and no run log.
  expect_identical(md5_of(out_path(p, "real", "tables.xlsx")), table)
  expect_identical(
    md5_of(file.path(p$home, "results/v001/real/results.qs2")),
    results
  )
  expect_identical(
    md5_of(file.path(p$home, "results/v001/real/blocks.qs2")),
    blocks
  )
  expect_identical(md5_of(file.path(p$home, "results/v001/run.md")), log)
  expect_length(ls(state, all.names = TRUE), 0)
})

test_that("make_outputs() alone makes the values again after a change of value code in manuscript/", {
  p <- output_project()
  run <- save_run(p)
  utils::capture.output(make_outputs(run$scenarios))
  file <- file.path(p$home, "manuscript/blocks.R")
  lines <- readLines(file)
  writeLines(
    sub("results$table1[,", "results$table1[1,", lines, fixed = TRUE),
    file
  )
  expect_identical(draw_alone(p)$err, "no error")
  sheet <- openxlsx::read.xlsx(
    out_path(p, "real", "tables.xlsx"),
    "tab_1_events"
  )
  expect_identical(nrow(sheet), 1L)
  expect_no_error(writeit::read_blocks(
    file.path(p$home, "results/v001/real/blocks.qs2"),
    file
  ))
})

test_that("make_outputs() alone stops when the analysis changed after the run, and keeps the project of the R session", {
  p <- output_project()
  run <- save_run(p, only = "real")
  utils::capture.output(make_outputs(run$scenarios))
  env <- state$env
  write_lines(
    p$home,
    "v001_functions/double_it.R",
    "double_it <- function(x) return(3 * x)"
  )
  utils::capture.output(suppressMessages(expect_error(
    make_outputs(),
    "changed after the analysis ran"
  )))
  expect_identical(state$env, env)
  expect_identical(state$version, "v001")
})

test_that("make_outputs() alone stops in a folder without a run script", {
  local_clean_state()
  withr::local_dir(withr::local_tempdir())
  expect_error(make_outputs(), "There is no run script vNNN_run.R in")
})

test_that("make_outputs() alone draws real/ of a one-file version from the imported blocks", {
  p <- output_project()
  file <- file.path(p$home, "v001_run.R")
  lines <- readLines(file)
  # A run on this computer gives the pages of real data.
  save_run(p, only = "real")
  pages <- utils::capture.output(export_blocks())
  unlink(file.path(p$home, "results"), recursive = TRUE)
  lines[1] <- sub(
    "))",
    "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))",
    lines[1],
    fixed = TRUE
  )
  writeLines(lines, file)
  write_lines(p$home, "results/v001/real/export_blocks.txt", pages)
  said <- utils::capture.output(import_blocks("v001", home = p$home))
  expect_match(said[2], "run pbn::make_outputs() in the", fixed = TRUE)
  got <- draw_alone(p)
  expect_identical(
    got$out$file,
    file.path("results/v001/real/output", real_files)
  )
  expect_rule_green("real_folder_from_server", project_findings(p$home))
})

test_that("make_outputs() alone keeps the files of a scenario named imported beside those of the imported real blocks", {
  p <- output_project()
  for (f in list.files(
    file.path(p$home, "v001_functions"),
    full.names = TRUE
  )) {
    writeLines(gsub("known", "imported", readLines(f)), f)
  }
  save_run(p, only = "real")
  pages <- utils::capture.output(export_blocks())
  unlink(file.path(p$home, "results"), recursive = TRUE)
  file <- file.path(p$home, "v001_run.R")
  lines <- readLines(file)
  lines[1] <- sub(
    "))",
    "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))",
    lines[1],
    fixed = TRUE
  )
  writeLines(lines, file)
  save_run(
    p,
    only = "imported",
    one_file_home = "N:/x",
    one_file_folders = c(main = "N:/d")
  )
  write_lines(p$home, "results/v001/real/export_blocks.txt", pages)
  utils::capture.output(import_blocks("v001", home = p$home))
  expect_identical(
    draw_alone(p)$out$file,
    c(
      file.path(
        "results/v001/imported/output",
        paste0("fake_data_", real_files)
      ),
      file.path("results/v001/real/output", real_files)
    )
  )
})

test_that("make_outputs() alone gives a drawing the constant and the helper of the functions folder that it calls", {
  p <- output_project()
  # vapply() makes the file one that writeit runs only with run_all = TRUE. The
  # value of the block needs nothing of it, so only the drawing can fail.
  write_lines(
    p$home,
    "v001_functions/points.R",
    c(
      "POINT_SIZES <- vapply(1:2, function(i) return(2 * i), numeric(1))",
      "point_size <- function(i) return(POINT_SIZES[[i]])"
    )
  )
  write_blocks_file(
    p$home,
    "Figure 1" = figure_block(
      "stopifnot(point_size(1) == 2, POINT_SIZES[[2]] == 4)"
    )
  )
  expect_s3_class(save_run(p, only = "real")$err, "data.frame")
  got <- draw_alone(p)
  expect_identical(got$err, "no error")
  expect_identical(
    list.files(out_path(p, "real")),
    c("data_behind_figures.xlsx", "fig_1_a.png")
  )
})

test_that("make_outputs() skips a scenario without results or with a failed check, says so, and deletes its old output", {
  p <- output_project()
  run <- save_run(p)
  utils::capture.output(make_outputs(run$scenarios))
  write_lines(
    p$home,
    "results/v001/known/check.csv",
    c("assertion,expected,observed,pass", "a,1,2,FALSE")
  )
  unlink(file.path(p$home, "results/v001/real/results.qs2"))
  said <- utils::capture.output(out <- make_outputs(run$scenarios))
  expect_identical(nrow(out), 0L)
  expect_identical(
    grep("^pbn: no output", said, value = TRUE),
    c(
      paste0(
        "pbn: no output for the scenario \"real\", because it has no ",
        "results.qs2. Run the scenario first. pbn deleted ",
        "results/v001/real/output/, so no earlier output stays."
      ),
      paste0(
        "pbn: no output for the scenario \"known\", because its check.csv ",
        "holds an assertion that did not pass. pbn deleted ",
        "results/v001/known/output/, so no earlier output stays."
      )
    )
  )
  for (s in c("real", "known")) {
    expect_false(dir.exists(out_path(p, s)))
    expect_false(file.exists(paste0(out_path(p, s), ".drawn.tsv")))
  }
})

test_that("make_outputs() skips real when its manifest names a failed fake scenario, and a project without blocks", {
  p <- output_project()
  write_lines(
    p$home,
    "v001_functions/expect_null.R",
    sub("abs(b) < 1", "abs(b) > 100", expect_null_lines(), fixed = TRUE)
  )
  run <- save_run(p)
  said <- utils::capture.output(make_outputs(run$scenarios[1, ]))
  expect_match(said[1], "failed_fake_checks names a fake scenario")

  p <- local_project()
  run <- save_run(p, only = "real")
  unlink(file.path(p$home, "manuscript/blocks.R"))
  said <- utils::capture.output(make_outputs(run$scenarios))
  expect_match(said[1], "the project has no manuscript/blocks.R")
})

test_that("make_outputs() names the scenario of a figure that stops", {
  p <- output_project()
  write_blocks_file(
    p$home,
    "Figure 1" = figure_block("stop(\"no such column\")")
  )
  run <- save_run(p, only = "real")
  utils::capture.output(expect_error(
    make_outputs(run$scenarios),
    "The output of the scenario \"real\" failed: The figure fig_1_a of the block \"Figure 1\" failed: no such column",
    fixed = TRUE
  ))
})

test_that("output is not a setting: it is not in the argsets, the manifest settings or the cache key", {
  table <- check_scenario_table(
    data.frame(scenario = c("real", "a"), sims = 1, output = c(FALSE, TRUE)),
    "x"
  )
  expect_identical(setting_columns(table), character(0))
  expect_identical(settings_of(table, "a"), list())
  expect_identical(output_scenarios(table), c("real", "a"))
})

test_that("a new number for two figures and two tables needs make_outputs() only: no results, no blocks and no run log change", {
  p <- local_project()
  known_has_output(p$home)
  other <- "results$table1[, c(\"var\", \"n\")]"
  same <- "results$table1[, c(\"var\", \"events\")]"
  figure <- function(name, colour) {
    x <- sub("fig_1_a", name, figure_block(), fixed = TRUE)
    return(sub("y = 1)", paste0("y = 1), size = ", colour), x, fixed = TRUE))
  }
  write_blocks_file(
    p$home,
    small = figure("fig_1_small", 2),
    large = figure("fig_2_large", 9),
    events = sheet_block,
    people = sub(
      "tab_1_events",
      "tab_2_people",
      sub(same, other, sheet_block, fixed = TRUE)
    )
  )
  run <- save_run(p)
  utils::capture.output(make_outputs(run$scenarios))
  results <- file.path(p$home, "results/v001")
  kept <- function() {
    found <- file_states(results)
    return(found[!grepl("/output", found$file), ])
  }
  before <- kept()
  expect_true(all(
    c("run.md", "real/results.qs2", "real/blocks.qs2", "known/blocks.qs2") %in%
      before$file
  ))
  sheet <- function(s, tab) {
    prefix <- if (s == "real") "" else "fake_data_"
    file <- out_path(p, s, paste0(prefix, "tables.xlsx"))
    return(names(openxlsx::read.xlsx(file, tab)))
  }
  expect_identical(sheet("real", "tab_1_events"), c("var", "events"))

  file <- file.path(p$home, "manuscript/blocks.R")
  swap <- c(
    fig_1_small = "fig_2_small",
    fig_2_large = "fig_1_large",
    tab_1_events = "tab_2_events",
    tab_2_people = "tab_1_people"
  )
  lines <- readLines(file)
  for (old in names(swap)) {
    lines <- gsub(old, swap[[old]], lines, fixed = TRUE)
  }
  writeLines(lines, file)
  expect_rule_red("drawings_current", project_findings(p$home))

  expect_identical(draw_alone(p)$err, "no error")
  expect_identical(kept(), before)
  figures <- c("fig_1_large.png", "fig_2_small.png")
  expect_identical(
    list.files(out_path(p, "real"), "^fig"),
    figures
  )
  expect_identical(
    list.files(out_path(p, "known"), "^fake_data_fig"),
    paste0("fake_data_", figures)
  )
  for (s in c("real", "known")) {
    expect_identical(sheet(s, "tab_1_people"), c("var", "n"))
    expect_identical(sheet(s, "tab_2_events"), c("var", "events"))
  }
  found <- project_findings(p$home)
  expect_rule_green("drawings_current", found)
  expect_rule_green("fake_displays", found)
})

test_that("make_outputs() with scenarios ends with the findings of check_all(), and does not stop", {
  p <- output_project()
  run <- save_run(p)
  counts <- "^pbn: check_all\\(\\): [0-9]+ PASS, [0-9]+ WARN, [0-9]+ FAIL, [0-9]+ SKIP, 0 OFF$"
  said <- utils::capture.output(out <- make_outputs(run$scenarios))
  expect_match(utils::tail(said, 1), counts)
  expect_false(any(grepl("^(FAIL|WARN)  ", said)))
  expect_identical(nrow(out), 6L)

  write_lines(p$home, "adhoc/Notes.txt", "x")
  write_lines(p$home, "notes.txt", "x")
  said <- utils::capture.output(out <- make_outputs(run$scenarios))
  expect_length(
    grep("^FAIL  lower_case_names  adhoc/Notes.txt: .* Fix: ", said),
    1
  )
  expect_length(grep("^WARN  unknown_path  notes.txt: .* Fix: ", said), 1)
  expect_match(utils::tail(said, 1), " 1 WARN, 1 FAIL, ")
  expect_identical(nrow(out), 6L)
  # Of one rule, it prints at most five WARN.
  for (i in 1:7) {
    write_lines(p$home, paste0("notes", i, ".txt"), "x")
  }
  said <- utils::capture.output(make_outputs(run$scenarios))
  expect_length(grep("^WARN  unknown_path  notes", said), 5)
  expect_length(grep("^WARN  unknown_path  3 more, see pbn::check_all\\(\\)$", said), 1)
  expect_match(utils::tail(said, 1), " 8 WARN, 1 FAIL, ")
  # By hand, without scenarios, there is no check.
  expect_false(any(grepl("check_all()", draw_alone(p)$said, fixed = TRUE)))

  # An error inside gives one message.
  init(p)
  write_pbn_yml(p$home, "rules: {no_such_rule: off}")
  said <- NULL
  told <- testthat::capture_messages(
    said <- utils::capture.output(expect_no_error(
      out <- make_outputs(run$scenarios)
    ))
  )
  expect_length(grep("^pbn: check_all\\(\\) did not run: pbn.yml", told), 1)
  expect_false(any(grepl(counts, said)))
  expect_identical(nrow(out), 6L)
})

test_that("a run with a finding ends with status 0 and shows it, and verify() shows it once", {
  skip_if_pbn_not_installed()
  p <- output_project()
  write_lines(p$home, "adhoc/Notes.txt", "x")
  shown <- function(text) {
    lines <- unlist(strsplit(text, "\r?\n"))
    return(sum(startsWith(lines, "FAIL  lower_case_names")))
  }
  res <- run_script(p$home)
  expect_identical(res$status, 0L)
  expect_identical(shown(res$stdout), 1L)
  out <- utils::capture.output(res <- verify_result("v001", p$home))
  expect_identical(shown(out), 0L)
  expect_identical(shown(attr(res, "lines")), 1L)
})
