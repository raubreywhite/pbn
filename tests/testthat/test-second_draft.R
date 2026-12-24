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
      pointers = res$findings$status[rules == "pointers_kept"],
      pages = res$findings$status[rules %in% c("word_pages", "word_pages_font")]
    ))
  }
  expect_identical(
    state(),
    list(
      open = character(0),
      names = "PASS",
      pointers = "SKIP",
      pages = c("SKIP", "SKIP")
    )
  )
  pages <- rep(if (has_page_programs()) "PASS" else "SKIP", 2)
  # The numbers of each draft are fake, and nothing else is open.
  fake <- "draft_is_real manuscript/built/"
  expect_null(write_draft(home, "v001_m01"))
  expect_identical(
    state(),
    list(
      open = paste0(fake, "v001_m01"),
      names = "PASS",
      pointers = "SKIP",
      pages = pages
    )
  )
  expect_null(write_draft(home, "v001_m02"))
  expect_identical(
    state(),
    list(
      open = paste0(fake, "v001_m02"),
      names = "PASS",
      pointers = "PASS",
      pages = pages
    )
  )
  expect_match(
    rule_findings(home, "pointers_kept")$detail,
    "v001_m01: 2 of 2",
    fixed = TRUE
  )
  # A computer without LibreOffice: SKIP, which names the program, and nothing else changes.
  local_mocked_bindings(
    page_programs = "no_such_program",
    .package = "writeit"
  )
  expect_identical(
    state(),
    list(
      open = paste0(fake, "v001_m02"),
      names = "PASS",
      pointers = "PASS",
      pages = c("SKIP", "SKIP")
    )
  )
  expect_match(
    rule_findings(home, "word_pages")$detail,
    "no_such_program is not on the PATH",
    fixed = TRUE
  )
})

test_that("a fault of a page fails, and one that can come from a missing font is a warning", {
  p <- local_project()
  file <- "manuscript/built/v001_m01/manuscript.docx"
  # The value of draft_pages() of writeit, with a fault for each value of `font`.
  pages <- function(font) {
    local_mocked_bindings(
      draft_pages = function(path, drafts, draft_pattern, seconds) {
        expect_identical(drafts, "manuscript/built/*")
        expect_identical(as.numeric(seconds), 120)
        found <- data.frame(
          file = rep(file, length(font)),
          detail = rep(paste0(file, ": page 2 is blank"), length(font)),
          font = font
        )
        one <- list(count = 2, found = found, note = character(0))
        return(list(pages = stats::setNames(list(one), file), found = found))
      },
      .package = "writeit"
    )
    return(project_findings(p$home))
  }
  found <- pages(FALSE)
  expect_rule_red("word_pages", found)
  expect_rule_green("word_pages_font", found)
  found <- pages(TRUE)
  expect_rule_green("word_pages", found)
  expect_rule_red("word_pages_font", found, level = "warn")
  found <- pages(logical(0))
  expect_rule_green("word_pages", found)
  expect_rule_green("word_pages_font", found)
})

test_that("no_list_lines passes a list in sap.md and in a supplement, and fails one in manuscript.md", {
  p <- local_project()
  folder <- "manuscript/built/v001_m01/resources"
  listed <- function(name) {
    # A .md file counts only beside its .qmd file.
    write_lines(p$home, file.path(folder, paste0(name, ".qmd")), "x")
    write_lines(
      p$home,
      file.path(folder, paste0(name, ".md")),
      c("# Data sources", "", "- The first register.", "- The second register.")
    )
    return(project_findings(p$home))
  }
  expect_rule_green("no_list_lines", listed("sap"))
  expect_rule_green("no_list_lines", listed("manuscript_si"))
  found <- listed("manuscript")
  expect_rule_red("no_list_lines", found)
  expect_identical(
    unique(found$path[found$rule == "no_list_lines"]),
    file.path(folder, "manuscript.md")
  )
  # Another file with sap in its name is main text.
  unlink(file.path(p$home, folder, c("manuscript.md", "manuscript.qmd")))
  expect_rule_red("no_list_lines", listed("old_sap"))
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
