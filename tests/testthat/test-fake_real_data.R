# initialize_project(fake_real_data = TRUE): the folders of this computer
# hold fake files in the formats of the real data.

test_that("the manifest of a run on fake real data has fake TRUE and no fake_real_data, and each reader tells such a run from a real one", {
  for (flag in c(TRUE, FALSE)) {
    p <- local_project()
    write_blocks_file(p$home, "Table 1" = sheet_block)
    before <- Sys.time() - 60
    run <- save_run(p, only = "real", fake_real_data = flag)
    folder <- file.path(p$home, "results/v001/real")
    m <- results_manifest(folder)
    expect_identical(m[["fake"]], flag)
    expect_false("fake_real_data" %in% names(m))
    # This R session gets the other flag, so only the files can tell.
    init(p, fake_real_data = !flag)
    label <- "FAKE REAL DATA"
    said <- utils::capture.output(show_block(1))
    expect_identical(label %in% said, flag)
    said <- utils::capture.output(show_blocks())
    expect_identical(label %in% said, flag)
    pages <- utils::capture.output(export_blocks())
    expect_identical(endsWith(pages[1], " fake"), flag)
    utils::capture.output(make_outputs(run$scenarios))
    expect_identical(
      list.files(file.path(folder, "output")),
      if (flag) "fake_data_tables.xlsx" else "tables.xlsx"
    )
    expect_identical(
      real_run_state(p$home, "v001", before),
      if (flag) "fake" else "real"
    )
    found <- project_findings(p$home)
    status <- function(rule) return(found$status[found$rule == rule])
    expect_identical(
      status("real_results_are_fake"),
      if (flag) "WARN" else "PASS"
    )
    expect_identical(status("fake_data_names"), "PASS")
  }
})

test_that("fake_real_data must be TRUE or FALSE", {
  p <- local_project()
  expect_error(
    initialize_project("v001", p$home, p$data_default, fake_real_data = NA),
    "`fake_real_data` must be TRUE or FALSE.",
    fixed = TRUE
  )
})

test_that("the manifest of each results file has fake: TRUE for a fake scenario and for real on fake data, and FALSE for real on real data", {
  # manifest_pbn stops a run with a wrong value before the write. Without that
  # check, the files show the value itself.
  local_mocked_bindings(contract_failures = function(objects) {
    return(character(0))
  })
  for (flag in c(TRUE, FALSE)) {
    p <- local_project()
    save_run(p, only = c("real", "null"), fake_real_data = flag)
    fake_of <- function(...) {
      file <- file.path(p$home, "results/v001", ...)
      if (!file.exists(file)) {
        return("no file")
      }
      return(qs2::qs_read(file)$manifest[["fake"]])
    }
    expect_identical(fake_of("real/results.qs2"), flag)
    expect_identical(fake_of("null/results.qs2"), TRUE)
    expect_identical(fake_of("null/sims_gitexclude/sim_0002.qs2"), TRUE)
  }
})

test_that("run.md says that real ran on fake real data in the sections Run, Data and History", {
  p <- local_project()
  save_run(p, only = c("real", "known"), fake_real_data = TRUE)
  md <- readLines(file.path(p$home, "results/v001", "run.md"))
  expect_true(any(
    md ==
      paste0(
        "- The scenario `real` ran on fake real data: the folders of this ",
        "computer hold fake files in the formats of the real data."
      )
  ))
  expect_true(any(grepl("^\\| d +\\| real \\(fake real data\\) +\\|", md)))
  expect_true(any(grepl("^\\| d +\\| known +\\|", md)))
  history <- md[seq(match("## History", md), length(md))]
  expect_true(any(grepl(
    "| All 2 assertions passed, fake real data |",
    history,
    fixed = TRUE
  )))
  save_run(p, only = c("real", "known"))
  md <- readLines(file.path(p$home, "results/v001", "run.md"))
  expect_false(any(grepl(
    "fake real data",
    md[seq_len(match("## History", md))],
    fixed = TRUE
  )))
  # The exclusions of real get the same label.
  log <- list(
    fake_real_data = TRUE,
    scenarios = data.frame(scenario = "real", sims = 1L),
    run = list(
      exclusions = list(
        real = list(
          d = data.frame(
            data = "d",
            step = "age 18 or more",
            n_before = 10L,
            n_excluded = 1L,
            n_after = 9L
          )
        )
      )
    )
  )
  expect_identical(md_exclusions(log)[3], "### real (fake real data)")
  log$fake_real_data <- FALSE
  expect_identical(md_exclusions(log)[3], "### real")
})

test_that("check_all() warns in real_results_are_fake while the real results come from fake real data, and passes otherwise", {
  p <- local_project_with_block()
  run <- save_run(p, only = c("real", "known"), fake_real_data = TRUE)
  utils::capture.output(make_outputs(run$scenarios))
  found <- project_findings(p$home)
  row <- found[found$rule == "real_results_are_fake", ]
  expect_identical(row$status, "WARN")
  expect_rule_red("real_results_are_fake", found, level = "warn")
  expect_identical(row$path, "results/v001/real/results.qs2")
  expect_identical(failed_rules(found), character(0))
  save_run(p, only = c("real", "known"))
  found <- project_findings(p$home)
  expect_identical(found$status[found$rule == "real_results_are_fake"], "PASS")
  expect_rule_green("real_results_are_fake", found)
})

test_that("run_script_initialises accepts fake_real_data, and the file of to_one_file never holds it", {
  p <- local_project()
  run <- readLines(file.path(p$home, "v001_run.R"))
  i <- init_line(run)
  run[i] <- sub("))$", "), fake_real_data = TRUE)", run[i])
  writeLines(run, file.path(p$home, "v001_run.R"))
  found <- project_findings(p$home)
  expect_identical(found$status[found$rule == "run_script_initialises"], "PASS")
  # A call with one_file_home takes no fake_real_data = TRUE.
  init_server(p)
  utils::capture.output(file <- to_one_file())
  gen <- parse(file, keep.source = FALSE)
  call <- Filter(
    function(e) {
      return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
    },
    as.list(gen)
  )[[1]]
  expect_false("fake_real_data" %in% names(call))
  expect_false(any(grepl("fake_real_data", readLines(file), fixed = TRUE)))
  one <- eval(call$generated)
  expect_error(
    initialize_project(
      "v001",
      file.path(p$root),
      p$data_default,
      generated = one,
      fake_real_data = TRUE
    ),
    "The file of pbn::to_one_file() runs on real data, so it takes no fake_real_data = TRUE.",
    fixed = TRUE
  )
})
