# A draft on the blocks of import_blocks(), as the manual shows it: the folder real/ then has
# blocks.qs2 and no results.qs2.

title <- "Running on an air-gapped server"

# The first chunk of the draft in the manual, for the blocks of the scenario folder `folder`.
imported_chunk <- function(folder) {
  code <- chunk_with(manual_section(title), "number <- function(name, ...)")
  return(c(
    "```{r}",
    sub("v001/real/", paste0("v001/", folder, "/"), code, fixed = TRUE),
    "```",
    ""
  ))
}

# The lines of manuscript.qmd and supplement.qmd on the scenario folder `folder`.
imported_draft <- function(folder) {
  prefix <- if (folder == "real") "" else "fake_data_"
  table_chunk <- function(sheet, caption) {
    return(c(
      "```{r}",
      "#| echo: false",
      sprintf("paper_table(\"%s\", caption = \"%s\")", sheet, caption),
      "```"
    ))
  }
  return(list(
    manuscript.qmd = c(
      qmd_header,
      imported_chunk(folder),
      draft_opening,
      "# Results",
      "",
      paste(
        "The difference was `r number(\"effect_estimate\", col = \"Difference\")`.",
        "Figure 1 shows it. Table 1 gives it."
      ),
      "",
      paste0("![Figure 1. The difference.](../", prefix, "fig_1_effect.png)"),
      "",
      table_chunk("tab_1_effect", "**Table 1.** The difference."),
      "",
      draft_closing
    ),
    supplement.qmd = c(
      qmd_header,
      imported_chunk(folder),
      "# Supplement",
      "",
      "Table S1 gives the difference again.",
      "",
      table_chunk("tab_s1_effect", "**Table S1.** The difference.")
    )
  ))
}

# Writes the draft `lines` and builds it with the calls of the manual, on the scenario
# folder `folder`. Returns the error of each step as a list, `render` and `checklists`,
# with NULL for a step that works.
build_imported <- function(home, lines, folder) {
  for (f in names(lines)) {
    write_lines(home, file.path(complete_draft, "resources", f), lines[[f]])
  }
  step <- function(section) {
    code <- chunk_with(manual_section(section), complete_draft)
    code <- gsub("v001/real/", paste0("v001/", folder, "/"), code, fixed = TRUE)
    return(error_of(run_in_project(home, code)))
  }
  render <- step("Manuscripts")
  if (!is.null(render)) {
    return(list(render = render, checklists = "not run"))
  }
  return(list(render = NULL, checklists = step(title)))
}

# Expects that each step of build_imported() worked. FALSE when one did not.
expect_built <- function(result) {
  expect_null(result$render)
  expect_null(result$checklists)
  return(is.null(result$render) && is.null(result$checklists))
}

# A one-file project whose run on another folder, as on the server, gave the pages that
# import_blocks() read. This computer has the fake real results only.
imported_project <- function(env = parent.frame()) {
  skip_if_pbn_not_installed()
  skip_if_not_installed("cohort")
  skip_if_not(nzchar(Sys.which("quarto")), "quarto is not on the PATH")
  root <- normalizePath(
    withr::local_tempdir(.local_envir = env),
    winslash = "/"
  )
  withr::local_envvar(GIT_CEILING_DIRECTORIES = root, .local_envir = env)
  home <- file.path(root, "study")
  server <- file.path(root, "server")
  server_data <- file.path(root, "server_data")
  for (d in c(home, server, server_data)) {
    dir.create(d)
  }
  write_complete_sources(home)
  # The real data differ from the fake real data of this computer.
  writeLines(
    c(
      "Group,Age,Outcome",
      paste0(
        rep(c("a", "b"), each = 10),
        ",",
        41:50,
        ",",
        rep_len(c(0, 1, 0, 1, 1, 1, 0), 20)
      )
    ),
    file.path(server_data, "d.csv")
  )
  run <- file.path(home, "v001_run.R")
  lines <- readLines(run)
  lines[1] <- sub(
    ")$",
    sprintf(
      ", one_file_home = \"%s\", one_file_folders = c(main = \"%s\"))",
      server,
      server_data
    ),
    lines[1]
  )
  writeLines(lines, run)
  run_in_project(home, c(lines, "pbn::to_one_file()"))
  return(list(
    home = home,
    server = server,
    pages = file.path(home, "results/v001/real/export_blocks.txt")
  ))
}

# Runs the file of to_one_file() on the server, and imports its export.
import_from_server <- function(p) {
  dir.create(dirname(p$pages))
  run_in_project(
    p$server,
    c(
      sprintf("source(\"%s\")", file.path(p$home, "v001_one_file.R")),
      sprintf(
        "writeLines(utils::capture.output(pbn::export_blocks()), \"%s\")",
        p$pages
      )
    )
  )
  run_in_project(p$home, "pbn::import_blocks(\"v001\")")
  # As the manual says, in a new R session.
  run_in_project(p$home, "pbn::make_outputs()")
  return(invisible(p))
}

test_that("a draft of a one-file project builds on fake/, and on imported blocks without a results file after a change of the lines that the manual lists", {
  call <- call_with(manual_section(title), complete_draft)
  expect_identical(call[[1]], quote(writeit::make_checklists))
  p <- imported_project()
  home <- p$home
  fake <- imported_draft("fake")
  if (!expect_built(build_imported(home, fake, "fake"))) {
    return(invisible(NULL))
  }
  md <- file.path(home, complete_draft, "resources/manuscript.md")
  expect_true("**FAKE DATA**" %in% readLines(md))

  import_from_server(p)
  real <- file.path(home, "results/v001/real")
  expect_true(file.exists(file.path(real, "blocks.qs2")))
  expect_false(file.exists(file.path(real, "results.qs2")))

  # The list of the manual gives each line that changes, and no other.
  section <- manual_section(title)
  at <- grep(
    "run `pbn::make_outputs()` and change these lines:",
    section,
    fixed = TRUE
  )
  expect_length(at, 1)
  expect_identical(
    section[at + 2:4],
    c(
      "- In the first chunk of each `.qmd` file, `results/v001/fake/blocks.qs2` becomes `results/v001/real/blocks.qs2`.",
      "- In the path of each figure, `../fake_data_fig_1_outcome.png` becomes `../fig_1_outcome.png`.",
      "- In the calls of `render_built()` and `make_checklists()`, `results/v001/fake/` becomes `results/v001/real/`."
    )
  )
  changed <- lapply(fake, function(x) {
    x <- sub(
      "results/v001/fake/blocks.qs2",
      "results/v001/real/blocks.qs2",
      x,
      fixed = TRUE
    )
    return(sub("../fake_data_fig_", "../fig_", x, fixed = TRUE))
  })
  if (!expect_built(build_imported(home, changed, "real"))) {
    return(invisible(NULL))
  }

  blocks <- file.path(home, "manuscript/blocks.R")
  number <- writeit::txt(
    "effect_estimate",
    col = "Difference",
    path = file.path(real, "blocks.qs2"),
    blocks_file = blocks,
    blocks_only = TRUE
  )
  lines <- readLines(md)
  expect_false("**FAKE DATA**" %in% lines)
  expect_true(any(startsWith(
    lines,
    paste0("The difference was ", number, ".")
  )))
  expect_true(any(startsWith(lines, "|") & grepl(number, lines, fixed = TRUE)))
  expect_true(all(
    c("manuscript.docx", "supplement.docx", "checklist_guide.docx") %in%
      list.files(file.path(home, complete_draft))
  ))
  checklist <- readLines(file.path(
    home,
    complete_draft,
    "resources/checklist_guide.md"
  ))
  expect_true(any(grepl("numbers found", checklist, fixed = TRUE)))
  found <- project_findings(home)
  expect_identical(
    paste(found$rule, found$detail)[found$status == "FAIL"],
    character(0)
  )
})

test_that("the manual says which functions need blocks_only = TRUE on imported blocks, and when each one stops without it", {
  skip_if_not(nzchar(Sys.which("quarto")), "quarto is not on the PATH")
  expect_in_section(
    title,
    paste(
      "`writeit::txt()`, `writeit::word_table()` and `writeit::read_blocks()`",
      "then stop without `blocks_only = TRUE`. `writeit::make_checklists()`",
      "stops too, but only when it reads the value of a block whose `items`",
      "name a checklist item.",
      "`writeit::render_built()` has no such argument and needs none."
    )
  )
  expect_in_section(
    "Manuscripts",
    paste0(
      "After `pbn::import_blocks()`, the draft and `make_checklists()` also take ",
      "`blocks_only = TRUE`, see [\"The draft on imported blocks\"]",
      "(air-gapped-server.html#the-draft-on-imported-blocks)."
    )
  )
  expect_true("#### The draft on imported blocks" %in% manual_section(title))
  # Blocks without their results file.
  home <- complete_project()
  unlink(file.path(home, "results/v001/real/results.qs2"))
  values <- file.path(home, "results/v001/real/blocks.qs2")
  blocks <- file.path(home, "manuscript/blocks.R")
  uses <- list(
    txt = function(...) {
      return(writeit::txt(
        "effect_estimate",
        col = "Difference",
        path = values,
        blocks_file = blocks,
        ...
      ))
    },
    word_table = function(...) {
      return(writeit::word_table(
        "tab_1_effect",
        path = values,
        blocks_file = blocks,
        ...
      ))
    },
    read_blocks = function(...) {
      return(writeit::read_blocks(values, blocks, ...))
    },
    make_checklists = function(...) {
      return(writeit::make_checklists(
        complete_draft,
        blocks_file = "manuscript/blocks.R",
        blocks_values = "results/v001/real/blocks.qs2",
        home = home,
        ...
      ))
    }
  )
  for (k in names(uses)) {
    expect_stops(uses[[k]](), "set blocks_only to TRUE", label = k)
    expect_null(error_of(uses[[k]](blocks_only = TRUE)), label = k)
  }
  # Without a block that names an item, make_checklists() reads no value and does not stop.
  code <- readLines(blocks)
  untagged <- code[!grepl("items = \"guide:1a\"", code, fixed = TRUE)]
  expect_length(untagged, length(code) - 1)
  writeLines(untagged, blocks)
  expect_null(error_of(uses$make_checklists()))
  writeLines(code, blocks)
  # With the switch, a results file that is there is still compared.
  results <- file.path(home, "results/v001/real/results.qs2")
  writeLines("another file", results)
  expect_stops(uses$txt(blocks_only = TRUE), "results.qs2")
  unlink(results)
  # render_built() reads no value, so a draft without a number builds.
  expect_false("blocks_only" %in% names(formals(writeit::render_built)))
  write_lines(
    home,
    file.path(complete_draft, "resources/manuscript.qmd"),
    c(qmd_header, "# Methods", "", "We compared two groups.")
  )
  unlink(file.path(home, complete_draft, "resources/supplement.qmd"))
  render <- chunk_with(manual_section("Manuscripts"), complete_draft)
  expect_null(error_of(run_in_project(home, render)))
})
