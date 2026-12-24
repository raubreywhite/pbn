# A complete project: a real scenario, a fake one, a fake one with 3 simulations, blocks,
# output, a checklist and a rendered draft. Its data are made up.

complete_blocks <- c(
  "effect <- function(results) {",
  "  x <- results$risk_difference",
  "  return(data.frame(",
  "    term = x$term,",
  "    est = x$estimate,",
  "    lo = x$estimate - 1.96 * x$se,",
  "    hi = x$estimate + 1.96 * x$se",
  "  ))",
  "}",
  "",
  "draw_effect <- function(x) {",
  "  return(ggplot2::ggplot(x, ggplot2::aes(x = est, y = term)) + ggplot2::geom_point())",
  "}",
  "",
  "blocks <- list(",
  "  effect_plot = writeit::block(",
  "    effect,",
  "    figure = writeit::figure(\"fig_1_effect\", draw_effect, formats = \"png\")",
  "  ),",
  "  effect_estimate = writeit::block(",
  "    effect,",
  "    format = \"effect_table\",",
  "    items = \"guide:1a\",",
  "    table = writeit::table_sheet(\"tab_1_effect\")",
  "  ),",
  "  effect_again = writeit::block(",
  "    effect,",
  "    format = \"effect_table\",",
  "    table = writeit::table_sheet(\"tab_s1_effect\")",
  "  )",
  ")"
)

qmd_header <- c(
  "---",
  "title: A made-up paper",
  "engine: knitr",
  "format: {docx: default, gfm: {wrap: none}}",
  "---",
  ""
)

# The first chunk of a draft, as in manuscript.qmd of writeit: the two paths, once.
draft_paths <- function(scenario) {
  return(c(
    "```{r}",
    "#| include: false",
    paste0(
      "values_file <- \"../../../../results/v001/",
      scenario,
      "/blocks.qs2\""
    ),
    "blocks_file <- \"../../../blocks.R\"",
    "```",
    ""
  ))
}

# The chunk with the table of the sheet `sheet`.
draft_table <- function(sheet, caption) {
  return(c(
    "```{r}",
    "#| echo: false",
    "writeit::word_table(",
    paste0("  \"", sheet, "\","),
    paste0("  caption = \"", caption, "\","),
    "  path = values_file,",
    "  blocks_file = blocks_file",
    ")",
    "```"
  ))
}

# The sections of a draft before and after its Results, with the headings of the list that
# create_project() writes into pbn.yml.
draft_opening <- c(
  "# Abstract",
  "",
  "We compared two groups.",
  "",
  "# Introduction",
  "",
  "The risk can differ between the groups.",
  "",
  "# Methods",
  "",
  "## Study population",
  "",
  "We compared the risks of two groups.",
  "",
  "Each person was in one group.",
  "",
  "## Statistical analysis",
  "",
  "We estimated the difference of the risks.",
  ""
)

draft_closing <- c(
  "# Discussion",
  "",
  "The groups differ.",
  "",
  "## Strengths and limitations",
  "",
  "The data are made up."
)

# The lines of the paper and of its supplement, on the scenario `scenario`.
complete_paper <- function(scenario, prefix = "") {
  return(c(
    qmd_header,
    draft_paths(scenario),
    draft_opening,
    "# Results",
    "",
    paste0(
      "The difference was `r writeit::txt(\"effect_estimate\", ",
      "col = \"Difference\", path = values_file, blocks_file = blocks_file)`. ",
      "Figure 1 shows it. Table 1 gives it."
    ),
    "",
    paste0("![Figure 1. The difference.](../", prefix, "fig_1_effect.png)"),
    "",
    draft_table("tab_1_effect", "**Table 1.** The difference."),
    "",
    draft_closing
  ))
}

complete_supplement <- function(scenario) {
  return(c(
    qmd_header,
    draft_paths(scenario),
    "# Supplement",
    "",
    "Table S1 gives the difference again.",
    "",
    draft_table("tab_s1_effect", "**Table S1.** The difference.")
  ))
}

complete_draft <- "manuscript/built/v001_m01"

# Writes the sources of the project in `home`, before its run.
write_complete_sources <- function(home) {
  suppressMessages(create_project(home, folders = c(main = "../data")))
  write_lines(
    home,
    "../data/d.csv",
    c(
      "Group,Age,Outcome",
      paste0(rep(c("a", "b"), each = 10), ",", 41:50, ",", c(0, 0, 0, 1))
    )
  )
  write_lines(
    home,
    "v001_functions/_cfg.R",
    c(
      "CFG <- list(scenarios = data.frame(",
      "  scenario = c(\"real\", \"known\", \"known_3\"),",
      "  sims = c(1, 1, 3),",
      "  output = c(FALSE, TRUE, FALSE)",
      "))"
    )
  )
  write_lines(
    home,
    "v001_functions/data_raw.R",
    c(
      "data_raw <- function(scenario, sim) {",
      "  if (scenario == \"real\") {",
      "    return(data.table::fread(pbn::folder(\"main\", \"d.csv\")))",
      "  }",
      "  return(data.table::data.table(",
      "    Group = rep(c(\"a\", \"b\"), each = 5),",
      "    Age = c(40, 50, 60, 50, 50, 40, 50, 60, 45, 55),",
      "    Outcome = c(1, 0, 0, 0, NA, 1, 1, 1, 0, 0)",
      "  ))",
      "}"
    )
  )
  write_lines(
    home,
    "v001_functions/expect_known_3.R",
    c(
      "expect_known_3 <- function(results) {",
      "  n <- nrow(results$risk_difference)",
      "  return(data.frame(assertion = \"rows\", expected = 3, observed = n, pass = n == 3))",
      "}"
    )
  )
  run <- file.path(home, "v001_run.R")
  lines <- readLines(run)
  lines[startsWith(lines, "scenarios <-")] <- "scenarios <- pbn::scenarios(CFG)"
  writeLines(lines, run)
  write_lines(home, "manuscript/blocks.R", complete_blocks)
  write_lines(
    home,
    "guidelines/guide.yml",
    c(
      "id: guide",
      "title: A guide",
      "items:",
      "  - item: \"1a\"",
      "    section: Results",
      "    topic: Main results",
      "    kind: result",
      "    text: Give the estimate"
    )
  )
  cat(
    "\n## v001_m01\n\n- The first draft.\n",
    file = file.path(home, "CHANGELOG.md"),
    append = TRUE
  )
  return(invisible(home))
}

# TRUE when this computer has each program that word_pages and word_pages_font need.
has_page_programs <- function() {
  programs <- c("soffice", "pdftotext", "pdffonts", "pdftoppm")
  return(all(nzchar(Sys.which(programs))))
}

# Runs the R code `code` in a new R session with the folder `home` as its working
# directory, and stops when it fails.
run_in_project <- function(home, code) {
  file <- withr::local_tempfile(lines = code, fileext = ".R")
  res <- callr::rscript(
    file,
    wd = home,
    show = FALSE,
    stderr = "2>&1",
    fail_on_status = FALSE
  )
  if (res$status != 0) {
    stop("The code failed in ", home, ":\n", res$stdout, call. = FALSE)
  }
  return(res$stdout)
}

# NULL when `code` ends without an error, and else the message of the error. So a test
# asserts that a step works, and does not stop before its assertion.
error_of <- function(code) {
  return(tryCatch(
    {
      force(code)
      NULL
    },
    error = function(e) return(conditionMessage(e))
  ))
}

# Expects that `code` stops with the text `text` in its message. Another message, or no
# error, fails the assertion.
expect_stops <- function(code, text, label = NULL) {
  said <- error_of(code)
  if (is.null(said)) {
    said <- "no error"
  }
  expect_match(said, text, fixed = TRUE, label = label)
  return(invisible(NULL))
}

# Renders the draft `draft` of `home` on the scenario `scenario`, with Quarto.
render_draft <- function(home, scenario, draft = complete_draft) {
  prefix <- if (scenario == "real") "" else "fake_data_"
  resources <- file.path(draft, "resources")
  write_lines(
    home,
    file.path(resources, "manuscript.qmd"),
    complete_paper(scenario, prefix)
  )
  write_lines(
    home,
    file.path(resources, "supplement.qmd"),
    complete_supplement(scenario)
  )
  folder <- paste0("results/v001/", scenario)
  return(run_in_project(
    home,
    sprintf(
      paste0(
        "writeit::render_built(\"%s\", \"manuscript/blocks.R\", ",
        "\"%s/blocks.qs2\", \"%s/output\", \"manuscript/formatters.R\")"
      ),
      draft,
      folder,
      folder
    )
  ))
}

# The complete project in a new folder. It needs pbn in the library, and Quarto. With
# `render = FALSE`, it has no draft.
complete_project <- function(render = TRUE, env = parent.frame()) {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  skip_if_not(nzchar(Sys.which("quarto")), "quarto is not on the PATH")
  root <- normalizePath(
    withr::local_tempdir(.local_envir = env),
    winslash = "/"
  )
  withr::local_envvar(GIT_CEILING_DIRECTORIES = root, .local_envir = env)
  home <- file.path(root, "study")
  dir.create(home)
  write_complete_sources(home)
  run_in_project(home, readLines(file.path(home, "v001_run.R")))
  if (render) {
    render_draft(home, "real")
  }
  return(home)
}

# A copy of the project in `home`, for one damage. Each file keeps its time.
copy_project <- function(home, env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  file.copy(home, root, recursive = TRUE, copy.date = TRUE)
  return(normalizePath(file.path(root, basename(home)), winslash = "/"))
}
