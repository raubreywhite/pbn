# The rules of pbn on the run script, the functions folder, the layout and the names of
# the output, and the exports of pbn.

test_that("none of the 18 functions that left pbn for writeit, or for good, is an export", {
  gone <- c(
    "block",
    "figure",
    "table_sheet",
    "bin_counts",
    "txt",
    "read_blocks",
    "check_results",
    "stamp_fake",
    "make_figures",
    "update_blocks",
    "end_unless_real",
    "copy_outputs",
    "render_built",
    "render_run",
    "make_checklists",
    "plot_dag",
    "plot_path_model",
    "panel_numbers"
  )
  expect_length(gone, 18)
  lines <- readLines(system.file("NAMESPACE", package = "pbn"))
  exported <- sub(
    "^export\\((.*)\\)$",
    "\\1",
    grep("^export", lines, value = TRUE)
  )
  expect_true("make_outputs" %in% exported)
  expect_identical(intersect(gone, exported), character(0))
})

test_that("pbn_exports is the export list of the NAMESPACE file", {
  ns <- readLines(system.file("NAMESPACE", package = "pbn"))
  exported <- sub(
    "^export\\((.*)\\)$",
    "\\1",
    grep("^export\\(", ns, value = TRUE)
  )
  expect_setequal(pbn_exports, exported)
})

test_that("run_script_initialises fails on the wrong version", {
  p <- local_project()
  lines <- readLines(file.path(p$home, "v001_run.R"))
  i <- init_line(lines)
  lines[i] <- sub("\"v001\"", "\"v002\"", lines[i], fixed = TRUE)
  writeLines(lines, file.path(p$home, "v001_run.R"))
  found <- project_findings(p$home)
  # "v002" in v001_run.R names another version too.
  expect_identical(
    failed_rules(found),
    c("run_script_initialises", "no_cross_version_reads")
  )
  expect_rule_red("run_script_initialises", found)
})

test_that("run_script_initialises fails when the call is only in a comment", {
  p <- local_project()
  lines <- readLines(file.path(p$home, "v001_run.R"))
  i <- init_line(lines)
  lines[i] <- paste("#", lines[i])
  lines <- append(lines, "p <- list(data_raw = \".\")", after = i)
  writeLines(lines, file.path(p$home, "v001_run.R"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "run_script_initialises")
})

test_that("run_script_initialises reads a version given by position", {
  p <- local_project()
  lines <- readLines(file.path(p$home, "v001_run.R"))
  writeLines(
    c("pbn::initialize_project(\"v001\", \".\", \"x\")", lines[-1]),
    file.path(p$home, "v001_run.R")
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_rule_green("run_script_initialises", found)
})

test_that("version_items_complete fails on a run script without functions", {
  p <- local_project()
  write_lines(p$home, "v002_run.R", run_script_lines("v002", p$data_default))
  found <- project_findings(p$home)
  expect_rule_red("version_items_complete", found)
  expect_identical(
    found$path[found$rule == "version_items_complete"],
    "v002_run.R"
  )
})

test_that("version_items_complete fails on functions without a run script", {
  p <- local_project()
  dir.create(file.path(p$home, "v002_functions"))
  found <- project_findings(p$home)
  expect_identical(
    found$path[found$rule == "version_items_complete"],
    "v002_functions"
  )
})

test_that("no_local_copy_of_pbn_function fails on a local table1", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/tables.R",
    "table1 <- function(d) return(d)"
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "no_local_copy_of_pbn_function")
  expect_rule_red("no_local_copy_of_pbn_function", found)
  expect_identical(
    found$path[found$status == "FAIL"],
    "v001_functions/tables.R"
  )
})

test_that("no_local_copy_of_pbn_function passes a call to a pbn export", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/tables.R",
    "my_table <- function(d) return(pbn::table1(d, \"g\", CFG$vars))"
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_rule_green("no_local_copy_of_pbn_function", found)
})

test_that("no_local_copy_of_pbn_function fails a local get_argset and passes the data function get_data of a project", {
  p <- local_project()
  # The project of local_project() defines get_data(scenario, sim).
  expect_true(any(grepl(
    "^get_data <- function",
    readLines(file.path(p$home, "v001_functions", "get_data.R"))
  )))
  expect_identical(failed_rules(project_findings(p$home)), character(0))
  write_lines(
    p$home,
    "v001_functions/step.R",
    "get_argset <- function(p) return(1)"
  )
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "no_local_copy_of_pbn_function")
  expect_match(
    found$detail[found$status == "FAIL"],
    "v001_functions/step.R: defines get_argset, a pbn export",
    fixed = TRUE
  )
})

# The lines of a function `name` with `ifs` branches. cyclocomp scores it
# ifs + 1.
branchy_function <- function(name, ifs) {
  return(c(
    paste0(name, " <- function(x) {"),
    "  y <- 0",
    paste0("  if (x == ", seq_len(ifs), ") y <- ", seq_len(ifs)),
    "  return(y)",
    "}"
  ))
}

test_that("unknown_path warns on a top-level path the layout does not name", {
  p <- local_project()
  write_lines(p$home, "notes.txt", "x")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$status[found$rule == "unknown_path"], "WARN")
  expect_rule_red("unknown_path", found, level = "warn")
  expect_identical(found$path[found$rule == "unknown_path"], "notes.txt")
})

test_that("unknown_path knows the check scripts and pbn.yml, and warns on run_scenarios.R", {
  p <- local_project()
  write_lines(p$home, "v001_check_functions.R", "x <- 1")
  expect_true(file.exists(file.path(p$home, "pbn.yml")))

  found <- project_findings(p$home)
  expect_identical(open_findings(found), character(0))

  # pbn 2026.11.23 has no run_scenarios(), so the layout no longer names
  # the script that called it.
  write_lines(p$home, "run_scenarios.R", "pbn::run_scenarios(\"v001\")")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$path[found$rule == "unknown_path"], "run_scenarios.R")
  expect_identical(found$status[found$rule == "unknown_path"], "WARN")
})

test_that("unknown_path warns on vNNN_check_scenarios.R", {
  p <- local_project()
  write_lines(p$home, "v001_check_scenarios.R", "x <- 1")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$status[found$rule == "unknown_path"], "WARN")
  expect_identical(
    found$path[found$rule == "unknown_path"],
    "v001_check_scenarios.R"
  )
})

test_that("run_script_initialises fails on a call with an argument initialize_project does not have", {
  p <- local_project()
  lines <- readLines(file.path(p$home, "v001_run.R"))
  i <- init_line(lines)
  lines[i] <- sub("home = ", "scenario = \"real\", home = ", lines[i])
  writeLines(lines, file.path(p$home, "v001_run.R"))
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), "run_script_initialises")
  expect_identical(
    found$detail[found$status == "FAIL"],
    with_fix(
      "run_script_initialises",
      paste0(
        "v001_run.R: no call pbn::initialize_project(version = \"v001\"). ",
        "pbn::initialize_project() has no argument scenario"
      )
    )
  )
})

test_that("unknown_path warns on vNNN_output.R", {
  p <- local_project()
  write_lines(p$home, "v001_output.R", "x <- 1")
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$status[found$rule == "unknown_path"], "WARN")
  expect_identical(found$path[found$rule == "unknown_path"], "v001_output.R")
})

test_that("fake_data_names passes the output of make_outputs(), and fails a name without or with the prefix in the wrong folder", {
  p <- local_project()
  out <- "results/v001/known/output/"
  write_lines(p$home, "results/v001/real/output/fig_1_a.png", "")
  write_lines(p$home, paste0(out, "fake_data_fig_1_a.png"), "")
  # An external item holds no value, so its files have no prefix.
  write_lines(p$home, paste0(out, "fig_2_flow_external.txt"), "")
  write_lines(p$home, paste0(out, "fig_2_flow.png"), "")
  # The copies of a draft.
  write_lines(p$home, "manuscript/built/v001_m01/fake_data_fig_1_a.png", "")
  found <- project_findings(p$home)
  expect_rule_green("fake_data_names", found)
  # unknown_path does not read the folders of a scenario.
  expect_rule_green("unknown_path", found)

  write_lines(p$home, paste0(out, "fig_3_b.png"), "")
  write_lines(p$home, "results/v001/real/output/fake_data_fig_1_a.png", "")
  write_lines(p$home, "adhoc/fake_data_numbers.txt", "")
  found <- project_findings(p$home)
  expect_rule_red("fake_data_names", found)
  failed <- found[found$rule == "fake_data_names", ]
  expect_identical(
    failed$path,
    c(
      paste0(out, "fig_3_b.png"),
      "adhoc/fake_data_numbers.txt",
      "results/v001/real/output/fake_data_fig_1_a.png"
    )
  )
  expect_match(failed$detail[1], "its name MUST start with fake_data_")
  expect_match(failed$detail[3], "for the output of a scenario with fake data")

  # Real results from fake real data are fake values.
  x <- current_results(p$home)
  x$manifest$fake <- TRUE
  qs2::qs_save(x, file.path(p$home, "results/v001/real/results.qs2"))
  found <- project_findings(p$home)
  expect_identical(
    found$path[found$rule == "fake_data_names"],
    c(
      paste0(out, "fig_3_b.png"),
      "results/v001/real/output/fig_1_a.png",
      "adhoc/fake_data_numbers.txt"
    )
  )
})
