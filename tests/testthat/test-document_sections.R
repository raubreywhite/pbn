# The sections and word limits that create_project() writes into pbn.yml, and the rule
# document_sections that applies them to the drafts.

# A new project of create_project(), in a folder that is no git repository.
new_project <- function(env = parent.frame()) {
  skip_if_not_installed("cohort")
  root <- withr::local_tempdir(.local_envir = env)
  withr::local_envvar(
    GIT_CEILING_DIRECTORIES = normalizePath(root, winslash = "/"),
    .local_envir = env
  )
  home <- file.path(root, "study")
  dir.create(home)
  suppressMessages(create_project(home))
  return(home)
}

# Writes the lines `lines` as the rendered .md file of the document `name` of the draft
# v001_m01, and the lines `qmd` as its .qmd file. Returns the findings of document_sections.
sections_of <- function(home, lines, name = "manuscript", qmd = lines) {
  file <- paste0("manuscript/built/v001_m01/resources/", name)
  write_lines(home, paste0(file, ".qmd"), qmd)
  write_lines(home, paste0(file, ".md"), lines)
  found <- project_findings(home)
  return(found[found$rule == "document_sections", ])
}

draft_lines <- c(
  draft_opening,
  "# Results",
  "",
  "The difference was 0.35.",
  "",
  draft_closing
)

draft_counts <- paste0(
  "manuscript: Abstract 4 of 250, Introduction 7 of 500, Methods 20 of 1000, ",
  "Methods > Study population 13, Methods > Statistical analysis 7, ",
  "Results 4 of 1000, Discussion 8 of 1200, ",
  "Discussion > Strengths and limitations 5"
)

test_that("the pbn.yml of a new project parses and holds the default sections and limits, with a comment that says how to change them", {
  file <- file.path(new_project(), "pbn.yml")
  none <- function(...) {
    names <- c(...)
    return(stats::setNames(vector("list", length(names)), names))
  }
  expect_identical(
    yaml::read_yaml(file),
    list(
      extends = pbn_set,
      rules = list(
        document_sections = list(
          documents = list(
            manuscript = list(
              sections = list(
                Abstract = list(max = 250L),
                Introduction = list(max = 500L),
                Methods = list(
                  max = 1000L,
                  sections = none("Study population", "Statistical analysis")
                ),
                Results = list(max = 1000L),
                Discussion = list(
                  max = 1200L,
                  sections = none("Strengths and limitations")
                )
              )
            ),
            sap = list(
              sections = c(
                none(
                  "Background and objectives",
                  "Data sources",
                  "Study population",
                  "Exposure",
                  "Outcomes",
                  "Covariates"
                ),
                list(
                  "Statistical analysis" = list(
                    sections = none(
                      "Missing data",
                      "Subgroups",
                      "Sensitivity analyses"
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
  comment <- grep("^ *#", readLines(file), value = TRUE)
  comment <- paste(sub("^ *# *", "", comment), collapse = " ")
  for (text in c(
    "pbn::check_all() checks that each document of the newest draft has these",
    "Headings do not count.",
    "The limits are a start: change them for the journal.",
    "A line without `max` has no limit.",
    "`total: 5000`"
  )) {
    expect_match(comment, text, fixed = TRUE)
  }
})

test_that("a new project passes check_all() before its first draft, and document_sections says that there is no draft", {
  found <- project_findings(new_project())
  expect_identical(open_findings(found), character(0))
  row <- found[found$rule == "document_sections", ]
  expect_identical(row$status, "SKIP")
  expect_match(row$detail, "there is no .md file of the newest draft")
})

test_that("a draft with the default headings passes, and the line holds the count and the limit of each section", {
  home <- new_project()
  row <- sections_of(home, draft_lines)
  expect_identical(row$status, "PASS")
  expect_identical(row$detail, paste0(draft_counts, "; no sap in the draft"))

  sap <- c(
    "# Background and objectives",
    "# Data sources",
    "# Study population",
    "# Exposure",
    "# Outcomes",
    "# Covariates",
    "# Statistical analysis",
    "## Missing data",
    "## Subgroups",
    "## Sensitivity analyses"
  )
  row <- sections_of(home, c(rbind(sap, "", "Some text.", "")), "sap")
  expect_identical(row$status, "PASS")
  expect_identical(
    row$detail,
    paste0(
      draft_counts,
      "; sap: Background and objectives 2, Data sources 2, ",
      "Study population 2, Exposure 2, Outcomes 2, Covariates 2, ",
      "Statistical analysis 8, Statistical analysis > Missing data 2, ",
      "Statistical analysis > Subgroups 2, ",
      "Statistical analysis > Sensitivity analyses 2"
    )
  )
})

test_that("the example manuscript.qmd of writeit has the default sections, so a draft that starts from it passes", {
  file <- system.file("example/manuscript.qmd", package = "writeit")
  expect_true(nzchar(file))
  qmd <- readLines(file, encoding = "UTF-8")
  # Quarto writes the title of the header as the first heading of the .md file.
  header <- seq_len(which(qmd == "---")[2])
  md <- c("# A made-up paper", qmd[-header])
  row <- sections_of(new_project(), md, qmd = qmd)
  expect_identical(row$status, "PASS")
  expect_match(row$detail, "^manuscript: Abstract [0-9]+ of 250, ")
})

test_that("a draft of a new project without a listed section fails", {
  at <- which(draft_lines == "## Statistical analysis")
  found <- sections_of(new_project(), draft_lines[-(at + 0:3)])
  row <- found[found$status == "FAIL", ]
  expect_identical(nrow(row), 1L)
  expect_identical(
    row$path,
    "manuscript/built/v001_m01/resources/manuscript.md"
  )
  expect_match(
    row$detail,
    "Methods > Statistical analysis 0 words, but the section is missing",
    fixed = TRUE
  )
})

test_that("a draft of a new project fails with one word over a limit, and passes at the limit", {
  home <- new_project()
  # The abstract of `n` words below its heading, which does not count.
  abstract <- function(n) {
    text <- paste(rep("word", n), collapse = " ")
    return(replace(draft_lines, 3, text))
  }
  expect_identical(sections_of(home, abstract(250))$status, "PASS")
  found <- sections_of(home, abstract(251))
  row <- found[found$status == "FAIL", ]
  expect_identical(nrow(row), 1L)
  expect_match(
    row$detail,
    "manuscript: Abstract 251 of 250 words, which is more than the limit",
    fixed = TRUE
  )
})

test_that("a project without a list in pbn.yml passes document_sections, whatever the headings of its draft", {
  home <- new_project()
  write_pbn_yml(home)
  row <- sections_of(home, c("# Something else", "", "Some text."))
  expect_identical(row$status, "PASS")
  expect_identical(row$detail, "no document has a list of sections")
})

test_that("the manual says where the list of sections is, how to change it, and what the line of check_all() shows", {
  expect_true(
    "### The sections and the word limits of a draft" %in%
      manual_section("Manuscripts")
  )
  for (text in c(
    "The `pbn.yml` of a new project lists the sections of the manuscript and of",
    "- To change a limit, change the number after `max`.",
    "- To add a section, write its heading on a line of its own",
    "- To remove a section, delete its line",
    "`check_all()` prints one line with the number of words of each listed section, and its limit. The words of a heading do not count."
  )) {
    expect_in_section("Manuscripts", text)
  }
})
