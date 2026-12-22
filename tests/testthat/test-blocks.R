# The blocks of a run: blocks.qs2 of save_results(), and show_blocks() and
# show_block().

blocks_path <- function(p, scenario) {
  return(file.path(p$home, "results/v001", scenario, "blocks.qs2"))
}

# The message of the error of the value `run` of save_run(), or "no error".
run_error <- function(run) {
  if (inherits(run$err, "error")) {
    return(conditionMessage(run$err))
  }
  return("no error")
}

models_block <- paste0(
  "writeit::block(function(results) return(results$models), ",
  "format = \"as_is\")"
)

test_that("save_results() writes blocks.qs2 of each scenario with writeit, and writeit reads each one", {
  p <- local_project()
  write_blocks_file(p$home, "Table 1" = table1_block, Models = models_block)
  expect_identical(run_error(save_run(p)), "no error")
  code <- file.path(p$home, "manuscript/blocks.R")
  for (s in c("real", "known", "null")) {
    values <- writeit::read_blocks(blocks_path(p, s), code)
    expect_identical(names(values), c("Table 1", "Models"), label = s)
    results <- read_results("v001", s, sim = 1, home = p$home)
    expect_identical(
      as.data.frame(values$Models),
      as.data.frame(results$models)
    )
    stamp <- blocks_stamp_of(values)
    expect_identical(stamp$scenario, s)
    expect_identical(stamp$fake, s != "real")
    expect_identical(stamp$source_md5, results$manifest$source_md5)
    expect_true(stamp$run_all)
  }
})

test_that("the blocks of a scenario with 3 simulations read, name and need the file of simulation 1, and not the stack", {
  p <- local_project()
  write_blocks_file(p$home, Models = models_block)
  save_run(p)
  file <- blocks_path(p, "null")
  code <- file.path(p$home, "manuscript/blocks.R")
  values <- writeit::read_blocks(file, code)
  one <- file.path(dirname(file), "sims_gitexclude", "sim_0001.qs2")
  stack <- file.path(dirname(file), "results.qs2")
  expect_identical(values$Models, qs2::qs_read(one)$models)
  expect_false("sim" %in% names(values$Models))
  expect_identical(
    blocks_stamp_of(values)$results_file,
    "sims_gitexclude/sim_0001.qs2"
  )
  # A change of the stack makes no value old, and one of simulation 1 does.
  x <- qs2::qs_read(stack)
  x$models$estimate <- 0
  qs2::qs_save(x, stack)
  expect_no_error(writeit::read_blocks(file, code))
  x <- qs2::qs_read(one)
  x$models$estimate <- 0
  qs2::qs_save(x, one)
  expect_error(writeit::read_blocks(file, code), "sim_0001.qs2 as it is now")
})

test_that("a block that fails on one scenario stops save_results() with both names, and no scenario keeps a blocks.qs2", {
  p <- local_project()
  write_blocks_file(
    p$home,
    Models = models_block,
    Bad = paste(
      "writeit::block(function(results) {",
      "if (results$manifest$scenario == \"null\") stop(\"no value\")",
      "return(results$models)",
      "}, format = \"as_is\")",
      sep = "\n"
    )
  )
  err <- save_run(p)$err
  expect_match(conditionMessage(err), "The blocks of the scenario \"null\"")
  expect_match(conditionMessage(err), "\"Bad\" failed", fixed = TRUE)
  expect_match(conditionMessage(err), "no value", fixed = TRUE)
  for (s in c("real", "known", "null")) {
    expect_false(file.exists(blocks_path(p, s)), info = s)
    # The results stay, so that a person can find the fault.
    expect_true(file.exists(file.path(
      p$home,
      "results/v001",
      s,
      "results.qs2"
    )))
  }
})

test_that("a block does not get the kinds of gitexclude", {
  p <- local_project()
  write_blocks_file(
    p$home,
    Names = paste0(
      "writeit::block(function(results) ",
      "return(data.frame(name = names(results))), format = \"as_is\")"
    )
  )
  sourced <- init(p)
  sc <- scenarios(sourced$CFG, only = "known")
  plan <- build_plan(sourced, sc)
  utils::capture.output(
    save_results(run_plan(plan), plan, sc, gitexclude = "models")
  )
  names <- qs2::qs_read(blocks_path(p, "known"))$Names$name
  expect_setequal(names, c("table1", "models_crude", "manifest"))
})

test_that("save_results() stops in a project without manuscript/blocks.R, and its results files stay", {
  p <- local_project()
  unlink(file.path(p$home, "manuscript/blocks.R"))
  expect_identical(
    run_error(save_run(p, only = "known")),
    paste0(
      "The project has no manuscript/blocks.R, so save_results() wrote no ",
      "blocks. The results files are there. Declare the blocks, and run ",
      "pbn::make_outputs()."
    )
  )
  expect_false(file.exists(blocks_path(p, "known")))
  expect_true(file.exists(file.path(
    dirname(blocks_path(p, "known")),
    "results.qs2"
  )))
})

test_that("a block calls a function and a constant of the functions folder, and _cfg.R MAY call pbn::real_data_is_fake()", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/zz_more.R",
    c(
      "CFG$n_impute <- if (pbn::real_data_is_fake()) 2L else 20L",
      "SIZES <- lapply(1:2, function(x) return(double_it(x)))"
    )
  )
  write_blocks_file(
    p$home,
    Sizes = paste0(
      "writeit::block(function(results) return(data.frame(",
      "n = double_it(CFG$n_impute), size = SIZES[[2]])), format = \"as_is\")"
    )
  )
  expect_identical(run_error(save_run(p, only = "known")), "no error")
  file <- blocks_path(p, "known")
  sizes <- if (file.exists(file)) qs2::qs_read(file)$Sizes
  expect_identical(as.list(sizes), list(n = 40, size = 4))
})

# A project with a run of real and the blocks of the tests of show_block().
shown_project <- function(env = parent.frame(), ...) {
  p <- local_project(env = env)
  write_lines(
    p$home,
    "v001_functions/zz_more.R",
    "LONG <- data.frame(i = 1:80, x = (1:80) / 7)"
  )
  write_blocks_file(
    p$home,
    Estimate = "writeit::block(show_estimate, format = \"ci\")",
    Long = "writeit::block(function(results) return(LONG), format = \"as_is\")",
    Plot = paste0(
      "writeit::block(function(results) ",
      "return(list(a = LONG[1:2, ], b = LONG[3:4, ])), ",
      "figure = writeit::figure(\"fig_1_a\", function(x) return(NULL)))"
    ),
    Broken = "writeit::block(function(results) return(LONG), format = \"broken\")",
    defs = "show_estimate <- function(results) return(data.frame(est = 0.8, lo = 0.46, hi = 1.16))"
  )
  cat(
    "broken <- function(x) stop(\"no such column\")\n",
    file = file.path(p$home, "manuscript/formatters.R"),
    append = TRUE
  )
  save_run(p, only = "real", env = env, ...)
  return(p)
}

test_that("show_block() prints the formatted value, with the house formatter of writeit and the one of the project", {
  p <- shown_project()
  out <- utils::capture.output(value <- show_block("Estimate"))
  expect_identical(
    value,
    writeit::house_formatters()$ci(data.frame(est = 0.8, lo = 0.46, hi = 1.16))
  )
  run_date <- read_results("v001", home = p$home)$manifest$run_date
  expect_identical(
    out,
    c(
      "[1] Estimate",
      "page 1 of 1, rows 1 to 1 of 1",
      paste0("v001, run ", run_date),
      "",
      value
    )
  )
  # A formatter of formatters.R wins over the house formatter.
  cat(
    "ci <- function(x) return(paste(\"own\", x$est))\n",
    file = file.path(p$home, "manuscript/formatters.R"),
    append = TRUE
  )
  utils::capture.output(value <- show_block("Estimate"))
  expect_identical(value, "own 0.8")
})

test_that("show_block() prints one page of a long block, by number or by name, and stops on a page or a block that is not there", {
  p <- shown_project()
  out <- utils::capture.output(show_block(2, page = 3))
  expect_identical(out[2], "page 3 of 3, rows 71 to 80 of 80")
  expect_length(out, 4 + 1 + 10)
  expect_identical(out, utils::capture.output(show_block("Long", page = 3)))
  expect_error(show_block(2, page = 4), "has 3 pages, so it has no page 4")
  expect_error(show_block("None"), "There is no block \"None\"")
  expect_error(show_block(2, page = 0), "whole numbers of 1 or more")
})

test_that("show_block() prints each data.frame of a block without a formatter, and stops on a formatter that stops", {
  p <- shown_project()
  out <- utils::capture.output(show_block("Plot"))
  expect_true(all(c("a", "b") %in% out))
  expect_true(any(grepl("^ 4 0.571", out)))
  expect_error(
    utils::capture.output(show_block("Broken")),
    "The block 4, \"Broken\", failed: no such column",
    fixed = TRUE
  )
})

test_that("show_blocks() prints the index, the error of a formatter in the place of the rows, and a warning on a large block", {
  p <- shown_project()
  before <- options()
  out <- utils::capture.output(index <- show_blocks(max_numbers = 100))
  expect_identical(options(), before)
  expect_identical(index$name, c("Estimate", "Long", "Plot", "Broken"))
  expect_identical(index$rows[1:2], c(1L, 80L))
  expect_identical(index$pages[c(1, 2, 4)], c(1L, 3L, NA))
  expect_match(index$error[4], "no such column")
  expect_match(out[1], "^pbn: 4 blocks of v001, from the real results of ")
  expect_identical(out[3], "  2  Long      80 rows, 3 pages")
  expect_match(out[5], "^  4  Broken    error: ")
  expect_match(out[6], "^Warning: the block 2, \"Long\", holds 160 numbers")
  expect_error(show_blocks(max_numbers = 0), "whole number of 1 or more")
})

test_that("show_block() works from the files without initialize_project(), and stops when the values are old or the checks failed", {
  p <- shown_project()
  local_clean_state()
  expect_error(show_block(1), "Call pbn::initialize_project()", fixed = TRUE)
  expect_no_error(utils::capture.output(
    show_block(1, version = "v001", home = p$home)
  ))
  file <- file.path(p$home, "manuscript/blocks.R")
  writeLines(sub("0.46", "0.47", readLines(file)), file)
  expect_error(
    show_block(1, version = "v001", home = p$home),
    "the code of the values"
  )
  write_lines(
    p$home,
    "results/v001/real/check.csv",
    c("assertion,expected,observed,pass", "a,1,2,FALSE")
  )
  expect_error(show_block(1, version = "v001", home = p$home), "did not pass")
})

test_that("show_block() and show_blocks() print FAKE REAL DATA for real results from fake real data only", {
  p <- shown_project()
  expect_false("FAKE REAL DATA" %in% utils::capture.output(show_block(1)))
  p <- shown_project(fake_real_data = TRUE)
  expect_identical(
    utils::capture.output(show_block(1))[2],
    "FAKE REAL DATA"
  )
  expect_identical(
    utils::capture.output(show_blocks())[2],
    "FAKE REAL DATA"
  )
})
