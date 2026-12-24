# One project from create_project() to a draft of writeit: the run script, the
# results, the blocks, the figures and tables, and the render.

# Runs the R code `code` in a new R session with the folder `home` as its
# working directory.
run_code <- function(home, code) {
  file <- withr::local_tempfile(lines = code, fileext = ".R")
  return(callr::rscript(
    file,
    wd = home,
    show = FALSE,
    stderr = "2>&1",
    fail_on_status = FALSE
  ))
}

# The findings of writeit::check_results() that are not PASS for the results
# file `file` of the project in `home`.
open_results_rows <- function(file, home) {
  found <- writeit::check_results(qs2::qs_read(file.path(home, file)), home)
  return(found[found$status != "PASS", ])
}

test_that("a project of create_project() runs from the run script to writeit::render_built(), and writeit accepts each results and blocks file", {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  root <- withr::local_tempdir()
  home <- file.path(root, "study")
  dir.create(home)
  suppressMessages(create_project(home = home))
  # The scenario known, and its data in a second one with 3 simulations.
  cfg <- file.path(home, "v001_functions/_cfg.R")
  writeLines(
    c(
      readLines(cfg),
      "CFG$scenarios <- rbind(",
      "  CFG$scenarios[1:2, ],",
      "  data.frame(scenario = \"known_3\", sims = 3, output = TRUE)",
      ")"
    ),
    cfg
  )
  raw <- file.path(home, "v001_functions/data_raw.R")
  code <- readLines(raw)
  writeLines(
    sub(
      "scenario == \"known\"",
      "startsWith(scenario, \"known\")",
      code,
      fixed = TRUE
    ),
    raw
  )
  write_lines(
    home,
    "v001_functions/expect_known_3.R",
    c(
      "expect_known_3 <- function(results) {",
      "  x <- results$risk_difference",
      "  return(data.frame(",
      "    assertion = \"simulations\",",
      "    expected = 3,",
      "    observed = nrow(x),",
      "    pass = identical(x$sim, 1:3)",
      "  ))",
      "}"
    )
  )

  res <- callr::rscript(
    file.path(home, "v001_run.R"),
    wd = home,
    show = FALSE,
    stderr = "2>&1",
    fail_on_status = FALSE
  )
  expect_identical(res$status, 0L, info = res$stdout)

  # Each file is where the layout says.
  output <- paste0(
    "output/fake_data_",
    c("data_behind_figures.xlsx", "fig_1_effect.png", "tables.xlsx")
  )
  each <- c(
    "blocks.qs2",
    "check.csv",
    "output.drawn.tsv",
    output,
    "results.qs2"
  )
  sims <- sprintf("sims_gitexclude/sim_%04d.qs2", 1:3)
  expect_setequal(
    list.files(file.path(home, "results"), recursive = TRUE),
    c(
      "v001/run.md",
      "v001/scenarios.csv",
      file.path("v001/known", each),
      file.path("v001/known_3", c(each, sims))
    )
  )

  # writeit accepts each results file on the disk, with the files that its
  # manifest names.
  results <- file.path(
    "results/v001",
    c("known/results.qs2", "known_3/results.qs2", file.path("known_3", sims))
  )
  for (file in results) {
    open <- open_results_rows(file, home)
    expect_identical(open$rule, character(0), info = file)
    expect_identical(open$detail, character(0), info = file)
  }

  # The stamp of each blocks file names the file of simulation 1, and the
  # reader of writeit accepts it.
  code <- file.path(home, "manuscript/blocks.R")
  wants <- c(known = "results.qs2", known_3 = "sims_gitexclude/sim_0001.qs2")
  for (s in names(wants)) {
    file <- file.path(home, "results/v001", s, "blocks.qs2")
    values <- writeit::read_blocks(file, code)
    expect_identical(names(values), c("effect_plot", "effect_estimate"))
    expect_identical(nrow(values$effect_estimate), 1L)
    expect_equal(values$effect_estimate$est, 0.35)
    stamp <- attr(values, "writeit_blocks")
    expect_identical(stamp$results_file, wants[[s]], info = s)
    expect_identical(stamp$scenario, s)
    expect_identical(stamp$sim, 1L)
    expect_identical(stamp$version, "v001")
    expect_true(stamp$fake)
    expect_true("run_script_md5" %in% names(stamp$manifest_extra))
  }
  found <- project_findings(home)
  expect_identical(open_findings(found), character(0))
  expect_rule_green("estimates_checked", found)
  expect_rule_green("fake_displays", found)

  # A draft of writeit from these files.
  skip_if_not(nzchar(Sys.which("quarto")), "quarto is not on the PATH")
  draft <- "manuscript/built/v001_m01"
  write_lines(
    home,
    file.path(draft, "resources/manuscript.qmd"),
    c(
      "---",
      "title: A paper",
      "engine: knitr",
      "format: {docx: default, gfm: {wrap: none}}",
      "---",
      "",
      draft_paths("known_3"),
      draft_opening,
      "# Results",
      "",
      paste0(
        "The table has the difference `r writeit::txt(\"effect_estimate\", ",
        "col = \"Difference\", path = values_file, blocks_file = blocks_file)`. ",
        "Figure 1 and Table 1 show it."
      ),
      "",
      "![Figure 1. The difference.](../fake_data_fig_1_effect.png)",
      "",
      draft_table("tab_1_effect", "**Table 1.** The difference."),
      "",
      draft_closing
    )
  )
  cat(
    "\n## v001_m01\n\n- The first draft.\n",
    file = file.path(home, "CHANGELOG.md"),
    append = TRUE
  )
  built <- run_code(
    home,
    c(
      "writeit::render_built(",
      paste0("  \"", draft, "\","),
      "  blocks_file = \"manuscript/blocks.R\",",
      "  blocks_values = \"results/v001/known_3/blocks.qs2\",",
      "  output = \"results/v001/known_3/output\"",
      ")"
    )
  )
  expect_identical(built$status, 0L, info = built$stdout)
  expect_setequal(
    list.files(file.path(home, draft)),
    c("manuscript.docx", "resources", basename(output))
  )
  file <- file.path(home, draft, "resources/manuscript.md")
  md <- if (file.exists(file)) readLines(file) else "no manuscript.md"
  expect_true(any(grepl(
    "The table has the difference 0.35 (",
    md,
    fixed = TRUE
  )))
  expect_true("**FAKE DATA**" %in% md)
  # check_all() finds only that the numbers of the draft are fake.
  found <- project_findings(home)
  expect_identical(open_findings(found), paste("draft_is_real", draft))
  # The first draft has the sections of the pbn.yml of create_project().
  expect_match(
    found$detail[found$rule == "document_sections"],
    "^manuscript: Abstract 4 of 250, .*; no sap in the draft$"
  )
})
