# The rules display_names and pointers_kept of writeit in a pbn project, and a new project
# before and after its first and its second draft.

# The lines of manuscript.qmd of a project of create_project(), on the scenario known. Each
# display has a title of its own, because pointers_kept does not compare a title that is
# there twice.
new_paper <- function() {
  return(c(
    qmd_header,
    draft_paths("known"),
    draft_opening,
    "# Results",
    "",
    "Figure 1 shows the difference. Table 1 gives it.",
    "",
    "![Figure 1. The difference with its interval.](../fake_data_fig_1_effect.png)",
    "",
    draft_table("tab_1_effect", "**Table 1.** The difference as a number."),
    "",
    draft_closing
  ))
}

# Writes and renders the draft `draft` of the project in `home`, with its section in
# CHANGELOG.md. Returns the error, or NULL.
write_draft <- function(home, draft) {
  folder <- file.path("manuscript/built", draft)
  write_lines(home, file.path(folder, "resources/manuscript.qmd"), new_paper())
  cat(
    paste0("\n## ", draft, "\n\n- A draft.\n"),
    file = file.path(home, "CHANGELOG.md"),
    append = TRUE
  )
  return(error_of(run_in_project(
    home,
    sprintf(
      paste0(
        "writeit::render_built(\"%s\", \"manuscript/blocks.R\", ",
        "\"results/v001/known/blocks.qs2\", \"results/v001/known/output\", ",
        "\"manuscript/formatters.R\")"
      ),
      folder
    )
  )))
}

test_that("a new project passes check_all() and verify() with both rules, before and after its first and its second draft", {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  skip_if_not(nzchar(Sys.which("quarto")), "quarto is not on the PATH")
  root <- withr::local_tempdir()
  withr::local_envvar(GIT_CEILING_DIRECTORIES = root)
  home <- file.path(root, "study")
  dir.create(home)
  suppressMessages(create_project(home))
  plan <- readLines(file.path(home, "manuscript/display.md"))
  expect_true(any(grepl("Table 1 (`tab_1_effect`)", plan, fixed = TRUE)))

  # The verdict of verify(), and the findings that are not PASS.
  state <- function() {
    utils::capture.output(res <- verify_result("v001", home))
    expect_identical(attr(res, "verdict"), "PASS")
    expect_identical(
      open_findings(res$findings),
      open_findings(project_findings(home))
    )
    rules <- res$findings$rule
    return(list(
      open = open_findings(res$findings),
      names = res$findings$status[rules == "display_names"],
      pointers = res$findings$status[rules == "pointers_kept"]
    ))
  }
  expect_identical(
    state(),
    list(open = character(0), names = "PASS", pointers = "SKIP")
  )
  # The numbers of each draft are fake, and nothing else is open.
  fake <- "draft_is_real manuscript/built/"
  expect_null(write_draft(home, "v001_m01"))
  expect_identical(
    state(),
    list(open = paste0(fake, "v001_m01"), names = "PASS", pointers = "SKIP")
  )
  expect_null(write_draft(home, "v001_m02"))
  expect_identical(
    state(),
    list(open = paste0(fake, "v001_m02"), names = "PASS", pointers = "PASS")
  )
  expect_match(
    rule_findings(home, "pointers_kept")$detail,
    "v001_m01: 2 of 2",
    fixed = TRUE
  )
})

test_that("display_names reads the tables of each scenario folder, with the names of pbn.yml", {
  p <- local_project_with_block()
  run <- save_run(p)
  utils::capture.output(make_outputs(run$scenarios))
  names <- function(set) {
    write_pbn_yml(
      p$home,
      paste0("rules: {display_names: {names: {cols: ", set, "}}}")
    )
    return(project_findings(p$home))
  }
  expect_rule_green("display_names", names("[var, events]"))
  found <- names("[events, var]")
  expect_rule_red("display_names", found)
  expect_setequal(
    found$path[found$rule == "display_names"],
    file.path(
      "results/v001",
      c("known/output/fake_data_tables.xlsx", "real/output/tables.xlsx")
    )
  )
})

test_that("pointers_kept compares the newest draft with the one before", {
  p <- local_project()
  paper <- function(draft, first, second) {
    folder <- file.path("manuscript/built", draft, "resources")
    # A .md file counts only beside its .qmd file.
    write_lines(p$home, file.path(folder, "manuscript.qmd"), "x")
    write_lines(
      p$home,
      file.path(folder, "manuscript.md"),
      c(
        "# Results",
        "",
        "The weekly risk is in Table 1. The yearly risk is in Table 2.",
        "",
        paste0("**Table 1.** ", first),
        "",
        paste0("**Table 2.** ", second)
      )
    )
  }
  paper("v001_m01", "The weekly risk.", "The yearly risk.")
  expect_identical(rule_findings(p$home, "pointers_kept")$status, "SKIP")
  paper("v001_m02", "The weekly risk.", "The yearly risk.")
  expect_rule_green("pointers_kept", project_findings(p$home))
  paper("v001_m02", "The yearly risk.", "The weekly risk.")
  expect_rule_red("pointers_kept", project_findings(p$home))
})
