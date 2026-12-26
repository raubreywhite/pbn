# The manual, five articles in vignettes/: the sentences that a new user needs, and that each one is true.

# The first paragraph of the section Manuscripts.
manuscripts_text <- function() {
  return(manual_section("Manuscripts")[2])
}

test_that("the manual says what takes the place of the three names of the articles of writeit, and each name exists", {
  text <- manuscripts_text()
  expect_match(
    text,
    paste(
      "In a pbn project, `pbn.yml`, `pbn::check_all()` and `pbn::make_outputs()`",
      "take the place of `writeit.yml`, `writeit::check_all()` and",
      "`writeit::draw_blocks()` in those articles."
    ),
    fixed = TRUE
  )
  expect_true(all(
    c("check_all", "make_outputs") %in% getNamespaceExports("pbn")
  ))
  expect_true(all(
    c("check_all", "draw_blocks") %in% getNamespaceExports("writeit")
  ))
})

test_that("the manual names the path that the first chunk of manuscript.qmd of writeit has once, and the path that a draft of a pbn project reads", {
  text <- manuscripts_text()
  old <- "../../../../results/v001/blocks.qs2"
  new <- "../../../../results/v001/real/blocks.qs2"
  expect_match(
    text,
    paste0(
      "In the `manuscript.qmd` of [Set up the files of a manuscript]",
      "(https://www.rwhite.no/writeit/articles/set-up-the-files.html), ",
      "the first chunk holds the two paths once. ",
      "Change `",
      old,
      "` there to `",
      new,
      "`"
    ),
    fixed = TRUE
  )
  file <- system.file("example", "manuscript.qmd", package = "writeit")
  expect_true(nzchar(file))
  example <- readLines(file, encoding = "UTF-8")
  # The first chunk of `lines`, and the paths that match `pattern` in `lines`.
  first_chunk <- function(lines) {
    fences <- which(startsWith(lines, "```"))
    return(lines[seq(fences[1], fences[2])])
  }
  paths <- function(lines, pattern) {
    return(unlist(regmatches(lines, gregexpr(pattern, lines))))
  }
  # complete_project() renders a draft with these two paths.
  draft <- complete_paper("real")
  values <- "[^\"]+[.]qs2"
  blocks <- "[^\"]+blocks[.]R"
  expect_identical(paths(example, values), old)
  expect_identical(paths(first_chunk(example), values), old)
  expect_identical(paths(draft, values), new)
  expect_identical(paths(first_chunk(draft), values), new)
  expect_identical(paths(example, blocks), "../../../blocks.R")
  expect_identical(paths(first_chunk(example), blocks), "../../../blocks.R")
  expect_identical(paths(draft, blocks), "../../../blocks.R")
})

test_that("the manual says that the main file is manuscript.qmd, which alone gets double spacing and line numbers", {
  expect_in_section(
    "Manuscripts",
    paste(
      "The main file is `manuscript.qmd`: it gets double line spacing and",
      "line numbers in Word, and no other file does."
    )
  )
})

test_that("the manual writes a table of a draft with word_table(), and never with kable() or by hand", {
  section <- manual_section("Manuscripts")
  expect_in_section(
    "Manuscripts",
    "`writeit::word_table()` writes each table of the draft"
  )
  call <- call_with(section, "\"tab_1_characteristics\"")
  expect_identical(call[[1]], quote(writeit::word_table))
  expect_identical(call[[2]], "tab_1_characteristics")
  expect_true(all(
    names(call)[-(1:2)] %in% names(formals(writeit::word_table))
  ))
  fences <- cumsum(startsWith(section, "```"))
  expect_false(any(grepl("kable(", section[fences %% 2 == 1], fixed = TRUE)))
  expect_false(any(startsWith(trimws(section), "|")))
})

test_that("a complete project renders: its tables come from word_table(), and only manuscript.docx has line numbers and double spacing", {
  home <- complete_project(render = FALSE)
  failed <- error_of(render_draft(home, "real"))
  expect_null(failed)
  if (!is.null(failed)) {
    return(invisible(NULL))
  }
  draft <- file.path(home, complete_draft)
  xml <- function(file, part) {
    folder <- withr::local_tempdir()
    utils::unzip(file.path(draft, file), exdir = folder)
    return(paste(
      readLines(
        file.path(folder, "word", part),
        warn = FALSE,
        encoding = "UTF-8"
      ),
      collapse = "\n"
    ))
  }
  count <- function(pattern, text) {
    return(lengths(regmatches(text, gregexpr(pattern, text))))
  }
  expect_true(all(
    c("manuscript.docx", "supplement.docx") %in% list.files(draft)
  ))
  main <- xml("manuscript.docx", "document.xml")
  other <- xml("supplement.docx", "document.xml")
  expect_identical(count("<w:tbl>", main), 1L)
  expect_identical(count("<w:tbl>", other), 1L)
  expect_gt(count("<w:lnNumType", main), 0L)
  expect_identical(count("<w:lnNumType", other), 0L)
  # The style of the paragraph with the text `text` in the document `document`.
  style_of <- function(document, text) {
    paragraphs <- regmatches(
      document,
      gregexpr("(?s)<w:p[ >].*?</w:p>", document, perl = TRUE)
    )[[1]]
    paragraph <- paragraphs[grepl(text, paragraphs, fixed = TRUE)]
    stopifnot(length(paragraph) == 1)
    # The paragraph has no spacing of its own over that of the style.
    expect_no_match(paragraph, "w:line=")
    return(sub(
      "(?s).*<w:pStyle w:val=\"([^\"]+)\".*",
      "\\1",
      paragraph,
      perl = TRUE
    ))
  }
  # The line spacing of the style `id` in the styles `styles`.
  line_of <- function(styles, id) {
    all <- regmatches(
      styles,
      gregexpr("(?s)<w:style [^>]*>.*?</w:style>", styles, perl = TRUE)
    )[[1]]
    style <- all[grepl(paste0("w:styleId=\"", id, "\""), all, fixed = TRUE)]
    stopifnot(length(style) == 1)
    return(sub(
      "(?s).*<w:spacing[^>]*w:line=\"([0-9]+)\".*",
      "\\1",
      style,
      perl = TRUE
    ))
  }
  main_styles <- xml("manuscript.docx", "styles.xml")
  other_styles <- xml("supplement.docx", "styles.xml")
  # The first paragraph after a heading, and the one after it.
  first <- style_of(main, "We compared the risks of two groups.")
  body <- style_of(main, "Each person was in one group.")
  expect_false(first == body)
  expect_identical(line_of(main_styles, first), "480")
  expect_identical(line_of(main_styles, body), "480")
  expect_identical(
    line_of(other_styles, style_of(other, "Table S1 gives the difference")),
    "240"
  )
  double <- "<w:spacing[^>]*w:line=\"480\""
  expect_identical(count(double, other_styles), 0L)
  expect_identical(count(double, other), 0L)

  # make_checklists() works with the arguments of the call of render_built() in the manual.
  expect_in_section(
    "Manuscripts",
    paste(
      "`writeit::make_checklists()` takes the same folder, `blocks_file` and",
      "`blocks_values` as `render_built()`, so also the `real/` path."
    )
  )
  code <- chunk_with(manual_section("Manuscripts"), complete_draft)
  call <- call_with(manual_section("Manuscripts"), complete_draft)
  expect_identical(call[[1]], quote(writeit::render_built))
  args <- as.list(call)[-1]
  expect_identical(args[[1]], complete_draft)
  expect_identical(args$blocks_values, "results/v001/real/blocks.qs2")
  args$output <- NULL
  checklists <- as.call(c(list(quote(writeit::make_checklists)), args))
  expect_null(error_of(run_in_project(home, deparse(checklists))))
  expect_true("checklist_guide.docx" %in% list.files(draft))

  # txt() needs `col` for a formatter with two columns.
  expect_in_section(
    "Manuscripts",
    paste(
      "When the formatter of your own block returns more than one column,",
      "`txt()` also needs the name of the column, such as `col = \"value\"`."
    )
  )
  txt <- function(...) {
    return(writeit::txt(
      "effect_estimate",
      ...,
      path = file.path(home, "results/v001/real/blocks.qs2"),
      blocks_file = file.path(home, "manuscript/blocks.R")
    ))
  }
  expect_stops(txt(), "Give the column as col")
  expect_null(error_of(txt(col = "Difference")))

  # The draft uses the names of its first chunk, and not the paths of the manual.
  names_text <- "`path = values_file, blocks_file = blocks_file`"
  expect_in_section(
    "Manuscripts",
    paste0(
      "The chunks here read `fake/` of this article. In the draft, write ",
      names_text,
      ", the names of its first chunk."
    )
  )
  expect_true(any(grepl(
    gsub("`", "", names_text, fixed = TRUE),
    readLines(file.path(draft, "resources/manuscript.qmd")),
    fixed = TRUE
  )))

  # render_built() stops on each table that word_table() did not write.
  expect_in_section(
    "Manuscripts",
    paste(
      "`render_built()` stops on a table from `knitr::kable()` and on a table",
      "that you type in Markdown."
    )
  )
  others <- list(
    kable = c("```{r}", "knitr::kable(data.frame(a = \"1\"))", "```"),
    typed = c("| a |", "|---|", "| 1 |")
  )
  file <- file.path(draft, "resources/supplement.qmd")
  supplement <- readLines(file)
  for (k in names(others)) {
    writeLines(c(supplement, "", others[[k]]), file)
    expect_stops(run_in_project(home, code), "word_table()", label = k)
  }
  writeLines(supplement, file)
  expect_null(error_of(run_in_project(home, code)))
})

test_that("the manual says that word_table() needs text in each column, and its own formatter gives text", {
  expect_in_section(
    "Manuscripts",
    paste(
      "It takes the name of a `writeit::table_sheet()`, and each column of the",
      "formatted value MUST be text."
    )
  )
  expect_stops(
    writeit::word_table(data.frame(n = 1)),
    "Format it as text first"
  )
  env <- new.env()
  eval(
    parse(text = chunk_with(manual_lines(), "table1_cells <- function(x)")),
    env
  )
  x <- data.frame(
    variable = c("outcome", "x"),
    group = "a",
    n = 11L,
    events = c(2L, NA),
    pct = c(20, NA),
    mean = c(NA, 41.6),
    sd = c(NA, 6.6)
  )
  cells <- env$table1_cells(x)
  expect_true(all(vapply(cells, is.character, logical(1))))
  expect_null(error_of(writeit::word_table(cells, group = "variable")))
})

test_that("the manual says how to check an adjusted model by hand, and its fit_models() returns the odds ratio of the two strata", {
  expect_in_section(
    "The checks",
    paste(
      "To check an adjusted model by hand, give `known` two strata of the",
      "covariate with the same odds ratio in each: the model returns it."
    )
  )
  code <- chunk_with(manual_lines(), "fit_models <- function(data, argset)")
  env <- new.env()
  env$CFG <- list(data = list(n_imp = 2), level = 0.9)
  eval(parse(text = code), env)
  # The odds ratio is 4 in each stratum: (8 / 4) / (4 / 8) and (6 / 12) / (2 / 16).
  cells <- data.frame(
    group = rep(c("a", "b"), times = 4),
    x = rep(c(40, 60), each = 4),
    outcome = rep(c(1, 1, 0, 0), times = 2),
    n = c(4, 8, 8, 4, 2, 6, 16, 12)
  )
  d <- cells[rep(seq_len(8), cells$n), ]
  d$x_1 <- d$x
  d$x_2 <- d$x
  adjusted <- env$fit_models(list(d = d), list(adjust = "x"))
  expect_equal(exp(adjusted$estimate), 4, tolerance = 1e-6)
  # The crude model does not return it, so the adjustment is what the check tests.
  crude <- env$fit_models(list(d = d), list(adjust = "none"))
  expect_gt(abs(exp(crude$estimate) - 4), 0.1)
})

test_that("the manual says when to run git init, and names the rules that check nothing without a repository", {
  skip_if_not_installed("cohort")
  skip_if_not(nzchar(Sys.which("git")), "git is not on the PATH")
  root <- withr::local_tempdir()
  withr::local_envvar(GIT_CEILING_DIRECTORIES = normalizePath(root))
  home <- file.path(root, "study")
  dir.create(home)
  suppressMessages(create_project(home))
  idle <- function() {
    found <- project_findings(home)
    return(found$rule[
      found$status == "PASS" &
        grepl("not a git repository", found$detail, fixed = TRUE)
    ])
  }
  rules <- c(
    "pbn_yml_committed",
    "changelog_with_code",
    "gitexclude_not_tracked"
  )
  expect_setequal(idle(), rules)
  system2("git", c("-C", shQuote(home), "init", "-q"))
  expect_identical(idle(), character(0))
  expect_in_section(
    "Creating a project",
    paste0(
      "Run `git init` right after `create_project()`: without a repository, ",
      "the rules `pbn_yml_committed`, `changelog_with_code` and ",
      "`gitexclude_not_tracked` pass and check nothing."
    )
  )
})

test_that("the manual says what to do with the example files of create_project(), and where their analysis has its name", {
  expect_in_section(
    "Creating a project",
    paste(
      "Replace the example `fit_risk_difference.R` and the three files",
      "`expect_known.R`, `expect_null.R` and `expect_confounded.R` with your own",
      "analysis and checks. Name the analysis in `v001_run.R` and",
      "`manuscript/blocks.R`."
    )
  )
  folder <- system.file("templates", "project", package = "pbn")
  files <- list.files(folder, pattern = "[.]R$", recursive = TRUE)
  named <- vapply(
    files,
    function(f) {
      return(any(grepl("risk_difference", readLines(file.path(folder, f)))))
    },
    logical(1)
  )
  expect_setequal(
    files[named],
    c(
      "v001_functions/fit_risk_difference.R",
      "v001_functions/expect_known.R",
      "v001_functions/expect_null.R",
      "v001_functions/expect_confounded.R",
      "v001_run.R",
      "manuscript/blocks.R"
    )
  )
})
