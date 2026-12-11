# Block figures: figure(), block(figure, digits), the figures of
# make_outputs() and make_figures(), the warning on a big block, bin_counts()
# and the rule figures_from_blocks of the set house_2026_12_03.

# The blocks.R of a project with one block figure fig_1_est, of the
# estimates of results$models, and one block without a figure. `digits` is
# the argument digits of the first block, as code.
figure_blocks_lines <- function(digits = NULL, name = "fig_1_est") {
  return(c(
    "blocks <- list(",
    "  \"Figure 1\" = pbn::block(",
    "    function(results) data.frame(term = results$models$term, est = results$models$estimate),",
    "    format = \"est\",",
    if (!is.null(digits)) paste0("    digits = ", digits, ","),
    paste0("    figure = pbn::figure(\"", name, "\", function(x) {"),
    "      ggplot2::ggplot(x, ggplot2::aes(x = term, y = est)) + ggplot2::geom_point()",
    "    }, width = 4, height = 3)",
    "  ),",
    "  \"Rows\" = pbn::block(",
    "    function(results) data.frame(rows = nrow(results$models)),",
    "    format = \"rows\"",
    "  )",
    ")"
  ))
}

# The formatters.R of figure_blocks_lines().
figure_formatters_lines <- c(
  "est <- function(x) return(format(x$est))",
  "rows <- function(x) return(format(x$rows))"
)

# A project of local_project() with the blocks of figure_blocks_lines(), and
# with output = TRUE for the fake scenarios.
figure_project <- function(env = parent.frame(), ...) {
  p <- local_project(env = env)
  write_lines(p$home, "v01_functions/blocks.R", figure_blocks_lines(...))
  write_lines(p$home, "v01_functions/formatters.R", figure_formatters_lines)
  lines <- cfg_lines()
  i <- which(lines == "    sims = c(1, 1, 3),")
  lines[i] <- "    sims = c(1, 1, 3), output = c(FALSE, TRUE, TRUE),"
  write_lines(p$home, "v01_functions/_cfg.R", lines)
  return(p)
}

# Runs and saves every scenario of `p`, and returns the scenarios of CFG.
figure_run <- function(p, env = parent.frame()) {
  sourced <- init(p, env = env)
  sc <- scenarios(sourced$CFG)
  plan <- build_plan(sourced, sc)
  r <- run_plan(plan)
  utils::capture.output(save_results(r, plan, sc))
  return(sc)
}

# The sheets of the workbook `file`, each as a data.frame.
read_book <- function(file) {
  sheets <- openxlsx::getSheetNames(file)
  out <- lapply(sheets, function(s) return(openxlsx::read.xlsx(file, sheet = s)))
  return(stats::setNames(out, sheets))
}

test_that("figure() returns a pbn_figure, and rejects a bad name, fn, width or height", {
  f <- figure("fig_1_est", function(x) return(NULL))
  expect_s3_class(f, "pbn_figure")
  expect_identical(f$name, "fig_1_est")
  expect_identical(c(f$width, f$height), c(7, 5))
  expect_s3_class(figure("fig_s2_a_b", function(x) return(NULL)), "pbn_figure")
  expect_s3_class(figure("fig_ed3_x", function(x) return(NULL)), "pbn_figure")
  for (bad in list("figure_1", "fig_0_x", "fig_1_X", "fig_1_", "fig_1-x", c("fig_1_a", "fig_2_b"), NA_character_, 1)) {
    expect_error(
      figure(bad, function(x) return(NULL)),
      "`name` must be one name fig_N_<name>",
      fixed = TRUE
    )
  }
  # An Excel sheet name has at most 31 characters.
  expect_s3_class(figure(paste0("fig_1_", strrep("a", 25)), function(x) return(NULL)), "pbn_figure")
  expect_error(figure(paste0("fig_1_", strrep("a", 26)), function(x) return(NULL)), "31 characters")
  expect_error(figure("fig_1_x", "plot"), "`fn` must be a function")
  expect_error(figure("fig_1_x", function(x) return(NULL), width = 0), "`width` and `height`")
  expect_error(figure("fig_1_x", function(x) return(NULL), height = NA), "`width` and `height`")
})

test_that("block() keeps its value without figure and digits, and checks them when given", {
  fn <- function(results) return(results$x)
  b <- block(fn, format = "ci")
  expect_identical(names(b), c("fn", "format", "items"))
  f <- figure("fig_1_x", function(x) return(NULL))
  b <- block(fn, format = "ci", figure = f, digits = 3)
  expect_identical(b$figure, f)
  expect_identical(b$digits, 3L)
  expect_error(block(fn, format = "ci", figure = function(x) return(NULL)), "`figure` must be a pbn::figure()", fixed = TRUE)
  expect_error(block(fn, format = "ci", digits = 0), "`digits` must be")
  expect_error(block(fn, format = "ci", digits = 2.5), "`digits` must be")
})

test_that("block(digits) rounds each double column of the raw value to its significant digits, in blocks.qs2 and on the page", {
  p <- figure_project(digits = 2)
  figure_run(p)
  saved <- qs2::qs_read(file.path(p$home, "v01_results", "real", "blocks.qs2"))
  results <- read_results("v01", "real", sim = 1, home = p$home)
  expect_identical(saved[["Figure 1"]]$est, signif(results$models$estimate, 2))
  expect_false(identical(saved[["Figure 1"]]$est, results$models$estimate))
  # An integer column keeps its value, and a data.table stays one.
  d <- data.table::data.table(i = c(12345L, 2L), x = c(1.23456, 98765.4))
  r <- round_doubles(d, 2)
  expect_identical(r, data.table::data.table(i = c(12345L, 2L), x = c(1.2, 99000)))
  expect_identical(d$x, c(1.23456, 98765.4))
  shown <- utils::capture.output(v <- show_block("Figure 1"))
  expect_identical(v, format(signif(results$models$estimate, 2)))
})

test_that("make_outputs() draws each block figure into the output folder, with its sheet in data_behind_figures.xlsx, and prefixes the files of a fake scenario", {
  # The label FAKE DATA of a fake scenario is that of stamp_fake(), which
  # test-make_outputs.R tests.
  p <- figure_project()
  sc <- figure_run(p)
  utils::capture.output(out <- make_outputs(function(results, dir) return(NULL), sc))
  expect_identical(
    out$file,
    c(
      "v01_results/real/output/data_behind_figures.xlsx",
      "v01_results/real/output/fig_1_est.pdf",
      "v01_results/known/output_fake_data/fake_data_data_behind_figures.xlsx",
      "v01_results/known/output_fake_data/fake_data_fig_1_est.pdf",
      "v01_results/null/output_fake_data/fake_data_data_behind_figures.xlsx",
      "v01_results/null/output_fake_data/fake_data_fig_1_est.pdf"
    )
  )
  expect_true(all(file.exists(file.path(p$home, out$file))))
  for (s in c("real", "known")) {
    folder <- file.path(p$home, "v01_results", s)
    saved <- qs2::qs_read(file.path(folder, "blocks.qs2"))
    book <- if (s == "real") {
      file.path(folder, "output", "data_behind_figures.xlsx")
    } else {
      file.path(folder, "output_fake_data", "fake_data_data_behind_figures.xlsx")
    }
    sheets <- read_book(book)
    expect_identical(names(sheets), "fig_1_est")
    expect_equal(sheets$fig_1_est, saved[["Figure 1"]], info = s)
  }
})

test_that("make_outputs() adds the sheets of the block figures to the data_behind_figures.xlsx of the output function, and stops on a sheet of the same name", {
  p <- figure_project()
  sc <- figure_run(p)
  own <- function(sheet) {
    return(function(results, dir) {
      wb <- openxlsx::createWorkbook()
      openxlsx::addWorksheet(wb, sheet)
      openxlsx::writeData(wb, sheet, data.frame(a = 1:2))
      openxlsx::saveWorkbook(wb, file.path(dir, "data_behind_figures.xlsx"))
      writeLines("png", file.path(dir, paste0(sheet, ".png")))
      return(invisible(NULL))
    })
  }
  utils::capture.output(make_outputs(own("fig_2_map"), sc))
  book <- file.path(p$home, "v01_results", "real", "output", "data_behind_figures.xlsx")
  expect_identical(names(read_book(book)), c("fig_2_map", "fig_1_est"))
  expect_equal(read_book(book)$fig_2_map, data.frame(a = 1:2))
  expect_error(
    utils::capture.output(make_outputs(own("fig_1_est"), sc)),
    "The output function already wrote a sheet fig_1_est in data_behind_figures.xlsx"
  )
  # A pdf of the same name stops make_outputs() before pbn draws over it.
  pdf_fn <- function(results, dir) {
    writeLines("mine", file.path(dir, "fig_1_est.pdf"))
    return(invisible(NULL))
  }
  expect_error(
    utils::capture.output(make_outputs(pdf_fn, sc)),
    "The output function already wrote a file fig_1_est.pdf"
  )
  expect_identical(readLines(file.path(p$home, "v01_results", "real", "output", "fig_1_est.pdf")), "mine")
})

test_that("make_outputs() of a project without a block figure writes no figure and no workbook", {
  p <- local_project()
  write_lines(
    p$home,
    "v01_functions/blocks.R",
    c("blocks <- list(", "  \"Table 1\" = function(results) results$table1", ")")
  )
  sc <- figure_run(p)
  utils::capture.output(out <- make_outputs(function(results, dir) return(NULL), sc))
  expect_identical(nrow(out), 0L)
})

test_that("make_figures() draws the block figures from the real blocks.qs2 into real/output/, and replaces only its own files and sheets", {
  p <- figure_project()
  sc <- figure_run(p)
  utils::capture.output(make_outputs(function(results, dir) {
    writeLines("png", file.path(dir, "fig_2_map.png"))
    wb <- openxlsx::createWorkbook()
    openxlsx::addWorksheet(wb, "fig_2_map")
    openxlsx::writeData(wb, "fig_2_map", data.frame(a = 1:2))
    openxlsx::saveWorkbook(wb, file.path(dir, "data_behind_figures.xlsx"))
    return(invisible(NULL))
  }, sc))
  real <- file.path(p$home, "v01_results", "real")
  values <- qs2::qs_read(file.path(real, "blocks.qs2"))
  values[["Figure 1"]]$est <- values[["Figure 1"]]$est + 100
  qs2::qs_save(values, file.path(real, "blocks.qs2"))
  printed <- utils::capture.output(files <- make_figures())
  expect_identical(
    files,
    c(
      "v01_results/real/output/data_behind_figures.xlsx",
      "v01_results/real/output/fig_1_est.pdf"
    )
  )
  expect_true(file.exists(file.path(real, "output", "fig_2_map.png")))
  sheets <- read_book(file.path(real, "output", "data_behind_figures.xlsx"))
  expect_setequal(names(sheets), c("fig_2_map", "fig_1_est"))
  expect_equal(sheets$fig_1_est, values[["Figure 1"]])
  expect_equal(sheets$fig_2_map, data.frame(a = 1:2))
  expect_match(printed, "pbn: drew 1 block figure", all = FALSE)
})

test_that("make_figures() in a one-file version empties the output folders of real/ first, and draws fake values into output_fake_data/ with a warning", {
  p <- figure_project()
  sc <- figure_run(p)
  real <- file.path(p$home, "v01_results", "real")
  # A one-file version: real/ holds only what comes back from the server.
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  lines[1] <- sub("\\)\\)$", "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))", lines[1])
  writeLines(lines, file)
  expect_true(is_one_file_version("v01", p$home))
  write_lines(p$home, "v01_results/real/output/fig_9_old.pdf", "stale")
  utils::capture.output(files <- make_figures())
  expect_identical(sort(list.files(file.path(real, "output"))), c("data_behind_figures.xlsx", "fig_1_est.pdf"))
  # Without real/blocks.qs2 the values are fake: in a one-file version they
  # come from fake/blocks.qs2.
  unlink(file.path(real, "blocks.qs2"))
  fallback <- file.path(p$home, "v01_results", "fake")
  dir.create(fallback)
  file.copy(file.path(p$home, "v01_results", "known", "blocks.qs2"), fallback)
  expect_warning(
    utils::capture.output(files <- make_figures()),
    "are fake"
  )
  expect_identical(
    files,
    c(
      "v01_results/fake/output_fake_data/fake_data_data_behind_figures.xlsx",
      "v01_results/fake/output_fake_data/fake_data_fig_1_est.pdf"
    )
  )
  # No real figure of the earlier import stays for copy_outputs().
  expect_false(dir.exists(file.path(real, "output")))
})

test_that("make_figures() stops on a block figure that stops, or that returns no ggplot, and names the block", {
  p <- figure_project(name = "fig_1_est")
  figure_run(p)
  state$env$blocks[["Figure 1"]]$figure$fn <- function(x) stop("no such column")
  expect_error(utils::capture.output(make_figures()), "The figure fig_1_est of the block \"Figure 1\" failed: no such column", fixed = TRUE)
  state$env$blocks[["Figure 1"]]$figure$fn <- function(x) return(1)
  expect_error(utils::capture.output(make_figures()), "MUST return a ggplot")
})

test_that("show_blocks() and export_blocks() warn on a block with more numbers than max_numbers, and the pages still import", {
  p <- figure_project()
  figure_run(p)
  n <- nrow(qs2::qs_read(file.path(p$home, "v01_results", "real", "blocks.qs2"))[["Figure 1"]])
  shown <- utils::capture.output(show_blocks(max_numbers = n - 1))
  warn <- paste0(
    "Warning: the block 1, \"Figure 1\", holds ", n, " numbers, more than ",
    n - 1, "."
  )
  expect_true(any(startsWith(shown, warn)))
  expect_false(any(grepl("^Warning", utils::capture.output(show_blocks()))))
  out <- utils::capture.output(lines <- export_blocks(max_numbers = n - 1))
  first <- which(startsWith(out, "pbn-blocks "))[1]
  expect_true(any(startsWith(out[seq_len(first - 1)], warn)))
  writeLines(out, file.path(p$home, "v01_results", "real", "export_blocks.txt"))
  utils::capture.output(import_blocks("v01", home = p$home))
  for (hex in c(FALSE, TRUE)) {
    out <- utils::capture.output(export_blocks(hex = hex, max_numbers = n - 1))
    expect_true(any(startsWith(out, warn)), info = hex)
  }
})

test_that("bin_counts() counts each bin, closed on the left and on the right of the last bin, and stops on a value outside the breaks", {
  d <- bin_counts(c(0, 0.5, 1, 1, 2, 3, NA), breaks = c(0, 1, 2, 3))
  expect_identical(
    d,
    data.frame(
      lo = c(0, 1, 2),
      hi = c(1, 2, 3),
      n = c(2L, 2L, 2L),
      density = c(1, 1, 1) / 3
    )
  )
  # One person in a bin is a count of 1, and gives no warning.
  expect_silent(bin_counts(c(0.5, 1.5, 1.6), breaks = c(0, 1, 2)))
  expect_error(bin_counts(c(0.5, 4), breaks = c(0, 1, 2)), "1 value is outside the breaks")
  expect_error(bin_counts("a", breaks = c(0, 1)), "`x` must be numeric")
  expect_error(bin_counts(1, breaks = c(1, 0)), "`breaks` must be")
})

# A synthetic project of local_project() on the set house_2026_12_03, with
# the files of the earlier sets, and the blocks of figure_blocks_lines().
local_project_1203 <- function(env = parent.frame(), set = "house_2026_12_03") {
  p <- local_project(env = env)
  write_lines(p$home, "pbn.yml", paste0("extends: ", set))
  unlink(file.path(p$home, "manuscript", "manual", "v01_AB.docx"))
  meet_house_2026_12_01(p$home)
  write_lines(p$home, "v01_functions/blocks.R", figure_blocks_lines())
  write_lines(p$home, "v01_functions/formatters.R", figure_formatters_lines)
  return(p)
}

test_that("figures_from_blocks warns on each figure file of an output folder that is no block figure, and an allowed path gives the warning (allowed)", {
  p <- local_project_1203()
  write_lines(p$home, "v01_results/real/output/fig_1_est.pdf", "pdf")
  write_lines(p$home, "v01_results/real/output/fig_2_map.png", "png")
  write_lines(p$home, "v01_results/known/output_fake_data/fake_data_fig_2_map.png", "png")
  write_lines(p$home, "v01_results/real/output/fig_3_flow_external.txt", "x")
  found <- project_findings(p$home)
  expect_rule_red("figures_from_blocks", found, level = "warn")
  rows <- found[found$rule == "figures_from_blocks", ]
  expect_identical(
    rows$path,
    c(
      "v01_results/known/output_fake_data/fake_data_fig_2_map.png",
      "v01_results/real/output/fig_2_map.png"
    )
  )
  expect_match(
    rows$detail[2],
    "fig_2_map is not a figure of a pbn::block() in v01_functions/blocks.R",
    fixed = TRUE
  )
  write_lines(
    p$home,
    "pbn.yml",
    c(
      "extends: house_2026_12_03",
      "allow:",
      "  # A density of the data of each person.",
      "  figures_from_blocks: [v01_results/real/output/fig_2_map.png]"
    )
  )
  found <- project_findings(p$home)
  rows <- found[found$rule == "figures_from_blocks", ]
  expect_identical(rows$status, c("WARN", "WARN"))
  expect_identical(grepl(" (allowed)", rows$detail, fixed = TRUE), c(FALSE, TRUE))
})

test_that("figures_from_blocks passes when each figure file is a block figure, and the set house_2026_12_02 does not run it", {
  p <- local_project_1203()
  write_lines(p$home, "v01_results/real/output/fig_1_est.pdf", "pdf")
  write_lines(p$home, "v01_results/known/output_fake_data/fake_data_fig_1_est.pdf", "pdf")
  found <- project_findings(p$home)
  expect_rule_green("figures_from_blocks", found)
  write_lines(p$home, "v01_results/real/output/fig_2_map.png", "png")
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_02")
  expect_false("figures_from_blocks" %in% project_findings(p$home)$rule)
})

test_that("from house_2026_12_03, real_folder_from_server passes real/output/ of make_figures() in a one-file version, and house_2026_12_02 still fails it", {
  p <- local_project_1203()
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  lines[1] <- sub("\\)\\)$", "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))", lines[1])
  writeLines(lines, file)
  write_lines(p$home, "v01_results/real/blocks.qs2", "x")
  write_lines(p$home, "v01_results/real/output/fig_1_est.pdf", "pdf")
  found <- project_findings(p$home)
  expect_rule_green("real_folder_from_server", found)
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_02")
  found <- project_findings(p$home)
  expect_identical(
    found$path[found$rule == "real_folder_from_server"],
    "v01_results/real/output"
  )
})

test_that("the set house_2026_12_03 is house_2026_12_02 with figures_from_blocks at warn, and new projects name it", {
  old <- read_house_set("house_2026_12_02")
  new <- read_house_set("house_2026_12_03")
  expect_identical(setdiff(names(new), names(old)), "figures_from_blocks")
  expect_identical(new$figures_from_blocks$level, "warn")
  expect_identical(new[names(old)], old)
  expect_identical(
    unname(new_exports[c("bin_counts", "figure", "make_figures")]),
    rep("house_2026_12_03", 3)
  )
})

test_that("a one-file version takes a block figure off the server as pages: import_blocks(), make_figures() and copy_outputs() give the figure and its sheet in the built folder, and display_numbering passes", {
  p <- local_project_1203()
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  lines[1] <- sub("\\)\\)$", "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))", lines[1])
  writeLines(lines, file)
  sourced <- init_server(p)
  sc <- scenarios(sourced$CFG)
  plan <- build_plan(sourced, sc)
  utils::capture.output(save_results(run_plan(plan), plan, sc))
  # The pages of this computer end with the token fake. Without it they are
  # the pages of the server.
  pages <- utils::capture.output(export_blocks())
  pages <- sub(" fake$", "", pages)
  real <- file.path(p$home, "v01_results", "real")
  dir.create(real)
  writeLines(pages, file.path(real, "export_blocks.txt"))
  utils::capture.output(import_blocks("v01", home = p$home))
  utils::capture.output(files <- make_figures())
  expect_identical(
    files,
    c(
      "v01_results/real/output/data_behind_figures.xlsx",
      "v01_results/real/output/fig_1_est.pdf"
    )
  )
  copied <- copy_outputs("v01", home = p$home)
  expect_identical(
    basename(copied),
    c("data_behind_figures.xlsx", "fig_1_est.pdf")
  )
  built <- file.path(p$home, "manuscript", "built", "v01")
  values <- qs2::qs_read(file.path(real, "blocks.qs2"))
  expect_equal(
    read_book(file.path(built, "data_behind_figures.xlsx"))$fig_1_est,
    values[["Figure 1"]]
  )
  found <- project_findings(p$home)
  for (rule in c("display_numbering", "real_folder_from_server", "built_outputs_current", "figures_from_blocks")) {
    expect_identical(unique(found$status[found$rule == rule]), "PASS", info = rule)
  }
})

test_that("make_figures() without initialize_project() says to run the first call of the run script", {
  local_clean_state()
  expect_error(
    make_figures("v03"),
    "Run the first call of v03_run.R, pbn::initialize_project(), in this R session, then call pbn::make_figures().",
    fixed = TRUE
  )
  expect_error(
    make_figures(),
    "Run the first call of vNN_run.R, pbn::initialize_project(), in this R session, then call pbn::make_figures().",
    fixed = TRUE
  )
})

test_that("figure(formats) writes a PNG beside the PDF, and rejects another format", {
  f <- figure("fig_1_est", function(x) return(x), formats = c("pdf", "png"))
  expect_identical(f$formats, c("pdf", "png"))
  expect_identical(figure("fig_1_est", function(x) return(x))$formats, "pdf")
  expect_error(
    figure("fig_1_est", function(x) return(x), formats = "svg"),
    "`formats` must be \"pdf\", \"png\" or both.",
    fixed = TRUE
  )
  lines <- figure_blocks_lines()
  i <- grep("width = 4, height = 3", lines, fixed = TRUE)
  lines[i] <- sub("height = 3)", "height = 3, formats = c(\"pdf\", \"png\"))", lines[i], fixed = TRUE)
  p <- figure_project()
  write_lines(p$home, "v01_functions/blocks.R", lines)
  figure_run(p)
  utils::capture.output(files <- make_figures())
  expect_true(all(c(
    "v01_results/real/output/fig_1_est.pdf",
    "v01_results/real/output/fig_1_est.png"
  ) %in% files))
  png <- file.path(p$home, "v01_results", "real", "output", "fig_1_est.png")
  expect_identical(readBin(png, "raw", 8), as.raw(c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a)))
})

test_that("the set house_2026_12_10 is house_2026_12_03 with figures_drawn at warn, and new projects name the newest set", {
  old <- read_house_set("house_2026_12_03")
  new <- read_house_set("house_2026_12_10")
  expect_identical(setdiff(names(new), names(old)), "figures_drawn")
  expect_identical(new$figures_drawn$level, "warn")
  expect_identical(new[names(old)], old)
  expect_identical(create_project_set, "house_2026_12_11")
})

test_that("after import_blocks(), it names the next step, and figures_drawn warns until make_figures() draws the figure from the imported blocks", {
  p <- local_project_1203(set = "house_2026_12_10")
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  lines[1] <- sub("\\)\\)$", "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))", lines[1])
  writeLines(lines, file)
  sourced <- init_server(p)
  sc <- scenarios(sourced$CFG)
  plan <- build_plan(sourced, sc)
  utils::capture.output(save_results(run_plan(plan), plan, sc))
  pages <- sub(" fake$", "", utils::capture.output(export_blocks()))
  real <- file.path(p$home, "v01_results", "real")
  dir.create(real)
  writeLines(pages, file.path(real, "export_blocks.txt"))
  printed <- utils::capture.output(import_blocks("v01", home = p$home))
  expect_match(
    printed,
    "pbn: next, run the first call of v01_run.R, pbn::initialize_project(), then pbn::make_figures(\"v01\") to draw the block figure fig_1_est.",
    fixed = TRUE,
    all = FALSE
  )
  found <- project_findings(p$home)
  expect_rule_red("figures_drawn", found, level = "warn")
  rows <- found[found$rule == "figures_drawn", ]
  expect_identical(rows$path, "v01_results/real/output/fig_1_est.pdf")
  expect_match(
    rows$detail,
    "the figure fig_1_est is not drawn from v01_results/real/blocks.qs2. Run the first call of v01_run.R, then pbn::make_figures(\"v01\")",
    fixed = TRUE
  )
  utils::capture.output(make_figures())
  expect_rule_green("figures_drawn", project_findings(p$home))
  # New blocks from the server: the drawn figure is of the old values.
  values <- qs2::qs_read(file.path(real, "blocks.qs2"))
  values[["Figure 1"]]$est <- values[["Figure 1"]]$est + 1
  qs2::qs_save(values, file.path(real, "blocks.qs2"))
  expect_rule_red("figures_drawn", project_findings(p$home), level = "warn")
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_03")
  expect_false("figures_drawn" %in% project_findings(p$home)$rule)
})

test_that("figures_drawn passes a project without real/blocks.qs2 or without a block figure", {
  p <- local_project_1203(set = "house_2026_12_10")
  expect_rule_green("figures_drawn", project_findings(p$home))
})

test_that("figures_drawn passes a figure drawn from a value that Excel changes: text NA, a name with a space, a factor and an integer", {
  value <- data.frame(`a b` = c("NA", "x"), n = 1:2, f = factor(c("u", "v")), est = c(0.1, NA), check.names = FALSE)
  file <- tempfile(fileext = ".xlsx")
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "fig_1_est")
  openxlsx::writeData(wb, "fig_1_est", value)
  openxlsx::saveWorkbook(wb, file)
  sheet <- openxlsx::read.xlsx(file, sheet = "fig_1_est")
  expect_true(same_figure_value(sheet, value))
  value$est[1] <- 0.2
  expect_false(same_figure_value(sheet, value))
})

# The blocks of figure_blocks_lines() with a third block that has the table
# sheet `sheet`, and the formatters of figure_formatters_lines() with the
# formatter tab of that block.
table_blocks_lines <- function(sheet = "tab_1") {
  lines <- figure_blocks_lines()
  end <- length(lines)
  lines[end - 1] <- "  ),"
  return(c(
    lines[-end],
    "  \"Table 1\" = pbn::block(",
    "    function(results) data.frame(term = results$models$term, est = results$models$estimate),",
    "    format = \"tab\",",
    paste0("    table = pbn::table_sheet(\"", sheet, "\")"),
    "  )",
    ")"
  ))
}
table_formatters_lines <- c(
  figure_formatters_lines,
  "tab <- function(x) return(data.frame(term = x$term, estimate = format(round(x$est, 2))))"
)

# A project of figure_project() with the blocks of table_blocks_lines().
table_project <- function(env = parent.frame(), ...) {
  p <- figure_project(env = env)
  write_lines(p$home, "v01_functions/blocks.R", table_blocks_lines(...))
  write_lines(p$home, "v01_functions/formatters.R", table_formatters_lines)
  return(p)
}

test_that("table_sheet() returns a pbn_table, and block() takes it and rejects anything else", {
  s <- table_sheet("tab_s2")
  expect_s3_class(s, "pbn_table")
  expect_identical(s$name, "tab_s2")
  expect_error(table_sheet("tab_1_x"), "`name` must be one sheet name tab_N, tab_sN or tab_edN", fixed = TRUE)
  expect_error(table_sheet("fig_1"), "`name` must be one sheet name tab_N, tab_sN or tab_edN", fixed = TRUE)
  b <- block(function(results) return(results), format = "ci", table = s)
  expect_identical(b$table, s)
  expect_error(block(function(results) return(results), format = "ci", table = "tab_1"), "`table` must be a pbn::table_sheet() or NULL.", fixed = TRUE)
})

test_that("make_outputs() writes each block table as a sheet of tables.xlsx with the formatted value, and prefixes it for a fake scenario", {
  p <- table_project()
  sc <- figure_run(p)
  utils::capture.output(make_outputs(function(results, dir) return(invisible(NULL)), sc))
  real <- file.path(p$home, "v01_results", "real")
  values <- qs2::qs_read(file.path(real, "blocks.qs2"))
  sheets <- read_book(file.path(real, "output", "tables.xlsx"))
  expect_identical(names(sheets), "tab_1")
  expect_identical(sheets$tab_1$term, values[["Table 1"]]$term)
  expect_identical(sheets$tab_1$estimate, format(round(values[["Table 1"]]$est, 2)))
  expect_true(file.exists(file.path(p$home, "v01_results", "known", "output_fake_data", "fake_data_tables.xlsx")))
})

test_that("make_outputs() adds the block tables to the tables.xlsx of the output function, and stops on a sheet of the same name", {
  p <- table_project()
  sc <- figure_run(p)
  out <- function(sheet) {
    return(function(results, dir) {
      wb <- openxlsx::createWorkbook()
      openxlsx::addWorksheet(wb, sheet)
      openxlsx::writeData(wb, sheet, data.frame(a = 1))
      openxlsx::saveWorkbook(wb, file.path(dir, "tables.xlsx"))
      return(invisible(NULL))
    })
  }
  utils::capture.output(make_outputs(out("tab_2"), sc))
  book <- file.path(p$home, "v01_results", "real", "output", "tables.xlsx")
  expect_setequal(names(read_book(book)), c("tab_1", "tab_2"))
  expect_error(
    utils::capture.output(make_outputs(out("tab_1"), sc)),
    "The output function already wrote a sheet tab_1 in tables.xlsx, the name of the table of the block \"Table 1\".",
    fixed = TRUE
  )
})

test_that("a block table needs a formatter that returns a data.frame, and two blocks cannot share a sheet", {
  p <- table_project()
  write_lines(p$home, "v01_functions/formatters.R", c(figure_formatters_lines, "tab <- function(x) return(format(x$est))"))
  sc <- figure_run(p)
  expect_error(
    utils::capture.output(make_outputs(function(results, dir) return(invisible(NULL)), sc)),
    "The table tab_1 of the block \"Table 1\" needs a formatter that returns a data.frame.",
    fixed = TRUE
  )
  lines <- table_blocks_lines()
  lines <- sub("pbn::figure(\"fig_1_est\", function(x) {", "pbn::figure(\"fig_1_est\", function(x) {", lines, fixed = TRUE)
  i <- grep("format = \\\"rows\\\"", lines)
  lines[i] <- "    format = \"tab2\", table = pbn::table_sheet(\"tab_1\")"
  lines[i - 1] <- "    function(results) data.frame(term = \"a\", est = nrow(results$models)),"
  write_lines(p$home, "v01_functions/blocks.R", lines)
  write_lines(p$home, "v01_functions/formatters.R", c(table_formatters_lines, "tab2 <- function(x) return(data.frame(term = x$term))"))
  sc <- figure_run(p)
  expect_error(
    utils::capture.output(make_outputs(function(results, dir) return(invisible(NULL)), sc)),
    "More than one block has the table tab_1. Give each table a sheet of its own.",
    fixed = TRUE
  )
})

test_that("a one-file version takes a block table off the server: make_figures() writes tables.xlsx in real/output/, and display_numbering reads it", {
  p <- local_project_1203(set = "house_2026_12_10")
  write_lines(p$home, "v01_functions/blocks.R", table_blocks_lines())
  write_lines(p$home, "v01_functions/formatters.R", table_formatters_lines)
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  lines[1] <- sub("\\)\\)$", "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))", lines[1])
  writeLines(lines, file)
  sourced <- init_server(p)
  sc <- scenarios(sourced$CFG)
  plan <- build_plan(sourced, sc)
  utils::capture.output(save_results(run_plan(plan), plan, sc))
  pages <- sub(" fake$", "", utils::capture.output(export_blocks()))
  real <- file.path(p$home, "v01_results", "real")
  dir.create(real)
  writeLines(pages, file.path(real, "export_blocks.txt"))
  printed <- utils::capture.output(import_blocks("v01", home = p$home))
  expect_match(printed, "to draw the block figure fig_1_est and the block table tab_1.", fixed = TRUE, all = FALSE)
  printed <- utils::capture.output(files <- make_figures())
  expect_true("v01_results/real/output/tables.xlsx" %in% files)
  expect_match(printed, "pbn: drew 1 block figure and 1 block table", fixed = TRUE, all = FALSE)
  expect_identical(names(read_book(file.path(real, "output", "tables.xlsx"))), "tab_1")
  found <- project_findings(p$home)
  expect_rule_green("real_folder_from_server", found)
  expect_rule_green("figures_drawn", found)
})

test_that("make_figures() in a one-file version without a block figure or table empties real/output/, so no old table stays", {
  p <- local_project_1203(set = "house_2026_12_10")
  write_lines(p$home, "v01_functions/blocks.R", table_blocks_lines())
  write_lines(p$home, "v01_functions/formatters.R", table_formatters_lines)
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  lines[1] <- sub("\\)\\)$", "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))", lines[1])
  writeLines(lines, file)
  sourced <- init_server(p)
  sc <- scenarios(sourced$CFG)
  plan <- build_plan(sourced, sc)
  utils::capture.output(save_results(run_plan(plan), plan, sc))
  pages <- sub(" fake$", "", utils::capture.output(export_blocks()))
  real <- file.path(p$home, "v01_results", "real")
  dir.create(real)
  writeLines(pages, file.path(real, "export_blocks.txt"))
  utils::capture.output(import_blocks("v01", home = p$home))
  utils::capture.output(make_figures())
  expect_true(file.exists(file.path(real, "output", "tables.xlsx")))
  write_lines(p$home, "v01_functions/blocks.R", c(
    "blocks <- list(",
    "  \"Rows\" = pbn::block(",
    "    function(results) data.frame(rows = nrow(results$models)),",
    "    format = \"rows\"",
    "  )",
    ")"
  ))
  init_server(p)
  printed <- utils::capture.output(make_figures())
  expect_match(printed, "has a figure or a table", fixed = TRUE, all = FALSE)
  expect_false(dir.exists(file.path(real, "output")))
})
