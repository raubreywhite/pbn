# The rule fake_displays: a version with figures or tables has the output of one scenario
# with fake data or more.

displays_rows <- function(p) {
  found <- rule_findings(p$home, "fake_displays")
  return(paste(found$status, found$path, sub("\\. Fix: .*$", "", found$detail)))
}

# Runs, saves and draws `p`.
draw_run <- function(p, ...) {
  run <- save_run(p, ...)
  utils::capture.output(make_outputs(run$scenarios))
  return(invisible(run))
}

test_that("fake_displays fails a version that draws no fake scenario, and passes it when one is drawn", {
  p <- local_project()
  write_blocks_file(p$home, figure = figure_block())
  draw_run(p)
  expect_true(dir.exists(file.path(p$home, "results/v001/real/output")))
  expect_identical(
    displays_rows(p),
    paste0(
      "FAIL results/v001 results/v001: manuscript/blocks.R declares a figure or ",
      "a table, and no results folder of fake data has output. The folders are: ",
      "known, null"
    )
  )
  known_has_output(p$home)
  draw_run(p)
  expect_rule_green("fake_displays", project_findings(p$home))
  # A folder that make_outputs() did not draw does not count.
  unlink(file.path(p$home, "results/v001/known/output.drawn.tsv"))
  expect_rule_red("fake_displays", project_findings(p$home))
})

test_that("the folder fake/ of a one-file version counts for fake_displays", {
  p <- local_project()
  write_blocks_file(p$home, table = sheet_block)
  make_one_file_script(p)
  draw_run(p, one_file_home = "N:/x", one_file_folders = c(main = "N:/d"))
  expect_setequal(
    basename(dirname(newest_scenario_files(
      p$home,
      pbn_scope(p$home),
      "output.drawn.tsv"
    ))),
    "fake"
  )
  expect_rule_green("fake_displays", project_findings(p$home))
  unlink(file.path(p$home, "results/v001/fake/output"), recursive = TRUE)
  expect_rule_red("fake_displays", project_findings(p$home))
})

test_that("fake_displays gives SKIP without a declared display, and without results of fake data as in a clone", {
  p <- local_project()
  draw_run(p)
  expect_identical(
    displays_rows(p),
    "SKIP  manuscript/blocks.R declares no figure and no table"
  )
  write_blocks_file(p$home, table = sheet_block)
  draw_run(p, only = "real")
  unlink(
    file.path(p$home, "results/v001", c("known", "null")),
    recursive = TRUE
  )
  expect_identical(
    displays_rows(p),
    paste(
      "SKIP  there are no results of fake data, as in a clone or after a run of the",
      "scenario real alone"
    )
  )
  # A block of writeit::external() is a display too.
  write_blocks_file(
    p$home,
    flow = "writeit::block(figure = writeit::external(\"fig_1_flow\", \"a.png\"))"
  )
  expect_identical(declared_displays(p$home), 1L)
})
