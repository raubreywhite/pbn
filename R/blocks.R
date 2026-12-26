#' Show the numbers of the manuscript, one block at a time
#'
#' `show_blocks()` prints the index of the blocks of the real results, and
#' `show_block()` prints one page of one block. They are for a screen whose
#' numbers leave a server only as a screenshot.
#'
#' @param k The block, by its number in the index or by its name.
#' @param page The page of the block, a whole number from 1.
#' @param rows The rows of one page, a whole number from 1. The default 35
#'   fits one screenshot.
#' @param version The version, for example `"v001"`. The default `NULL` is the
#'   version of the last [initialize_project()] in this R session.
#' @param home The project folder. The default `NULL` is the folder of the
#'   last [initialize_project()] in this R session.
#' @param max_numbers The most numbers of the raw value of one block without
#'   a warning, a whole number from 1. A number is a cell of a numeric
#'   column.
#' @details
#' The file `manuscript/blocks.R` of the project declares the blocks with
#' [writeit::block()], and [save_results()] writes their raw values to
#' `results/<version>/<scenario>/blocks.qs2`. Both functions read that file
#' for the scenario `"real"` with [writeit::read_blocks()]. So they stop when
#' the results or the code of the values changed after it. Then run
#' [make_outputs()]. They also stop where [read_results()] stops, so on
#' results whose assertions did not pass.
#'
#' They call the formatter of the block on the raw value, and print the
#' formatted value. A formatter is a function of `manuscript/formatters.R` or
#' one of [writeit::house_formatters()], and the first wins. They print the
#' raw value of a block without `format`, such as a block with only a figure.
#' A block with only a [writeit::external()] has no value, so it is not in the
#' index.
#'
#' `show_blocks()` prints the number, the name, the rows and the pages of each
#' block. For a formatter that stops, it prints the error in the place of the
#' rows, and goes on. After the list, it prints a line that starts with
#' `Warning:` for each block whose raw value holds more than `max_numbers`
#' numbers. Many numbers give many pages of [export_blocks()]. Make such a
#' block smaller with the argument `digits` of [writeit::block()] or a coarser
#' grid.
#'
#' `show_block()` prints these lines:
#' 1. the number and the name of the block,
#' 2. the page, for example `page 2 of 4, rows 36 to 70 of 140`,
#' 3. the version and the date of the real run, for example
#'    `v001, run 2026-11-26`,
#' 4. the rows of the page,
#' 5. a warning that names the block and the width of its widest line, only
#'    when a printed line of the page is more than 270 characters wide.
#'
#' So a screenshot shows its version and its run date.
#'
#' Real results MAY come from fake real data, see `fake_real_data` of
#' [initialize_project()]. Then `show_block()` prints the line
#' `FAKE REAL DATA` between the first two lines. `show_blocks()` prints it
#' under its first line.
#'
#' `show_block()` stops on a formatter that stops, and the error names the
#' block. During the call, the option `width` is 270 and the row names are
#' off. No option of R or of data.table cuts a row or a column, and a wide
#' table wraps its columns. Both functions set the options back at the end of
#' the call.
#' @return `show_blocks()`: invisibly, a data.frame with the columns
#'   `block`, `name`, `rows`, `pages` and `error`. `show_block()`: invisibly,
#'   the whole value that it shows.
#' @family one file
#' @seealso `vignette("air-gapped-server")`, "Running on an air-gapped server".
#' @export
show_blocks <- function(version = NULL, home = NULL, max_numbers = 1000) {
  check_max_numbers(max_numbers)
  restore <- keep_options()
  on.exit(restore(), add = TRUE)
  ctx <- blocks_context(version, home)
  n <- length(ctx$values)
  shown <- lapply(seq_len(n), function(k) {
    return(tryCatch(shown_value(ctx, k), error = function(e) return(e)))
  })
  failed <- vapply(shown, inherits, logical(1), what = "error")
  rows <- rep(NA_integer_, n)
  rows[!failed] <- vapply(shown[!failed], block_rows, integer(1))
  errors <- rep(NA_character_, n)
  errors[failed] <- vapply(shown[failed], conditionMessage, character(1))
  out <- data.frame(
    block = seq_len(n),
    name = as.character(names(ctx$values)),
    rows = rows,
    pages = pmax(1L, as.integer(ceiling(rows / 35))),
    error = errors
  )
  cat(
    "pbn: ",
    n,
    if (n == 1) " block" else " blocks",
    " of ",
    ctx$version,
    ", from the real results of ",
    ctx$run_date,
    ":\n",
    if (ctx$fake) paste0(fake_real_label, "\n"),
    sep = ""
  )
  text <- ifelse(
    failed,
    paste0("error: ", gsub("\\s+", " ", out$error)),
    paste0(
      out$rows,
      ifelse(out$rows %in% 1, " row, ", " rows, "),
      out$pages,
      ifelse(out$pages %in% 1, " page", " pages")
    )
  )
  width <- max(0L, nchar(out$name))
  lines <- c(
    sprintf("%3d  %s  %s", out$block, formatC(out$name, width = -width), text),
    big_block_lines(ctx$values, max_numbers)
  )
  cat(paste0(lines, "\n"), sep = "")
  cat(
    "Type pbn::show_block(k) for block k, and pbn::show_block(k, page = 2)",
    "for its page 2.\n"
  )
  return(invisible(out))
}

#' @rdname show_blocks
#' @export
show_block <- function(k, page = 1, rows = 35, version = NULL, home = NULL) {
  if (!is_count(page) || !is_count(rows)) {
    stop("`page` and `rows` must be whole numbers of 1 or more.", call. = FALSE)
  }
  restore <- keep_options()
  on.exit(restore(), add = TRUE)
  ctx <- blocks_context(version, home)
  k <- block_number(names(ctx$values), k)
  value <- shown_value(ctx, k)
  n <- block_rows(value)
  pages <- max(1L, as.integer(ceiling(n / rows)))
  if (page > pages) {
    stop(
      "The block ",
      k,
      " has ",
      pages,
      if (pages == 1) " page" else " pages",
      ", so it has no page ",
      page,
      ".",
      call. = FALSE
    )
  }
  i <- seq_len(n)
  i <- i[ceiling(i / rows) == page]
  cat(
    "[",
    k,
    "] ",
    names(ctx$values)[k],
    "\n",
    if (ctx$fake) paste0(fake_real_label, "\n"),
    "page ",
    page,
    " of ",
    pages,
    if (n == 0) {
      ", no rows"
    } else {
      paste0(", rows ", min(i), " to ", max(i), " of ", n)
    },
    "\n",
    ctx$version,
    ", run ",
    ctx$run_date,
    "\n\n",
    sep = ""
  )
  show_rows(value, i, k, names(ctx$values)[k])
  return(invisible(value))
}

# Prints the rows `i` of the value `value` of the block `k` with the name
# `name`, and a warning when a line is wider than the page.
show_rows <- function(value, i, k, name) {
  out <- utils::capture.output(print_page(value, i))
  # Each line ends with a newline, also the last line of a character value.
  cat(paste0(out, "\n"), sep = "")
  widest <- max(0L, nchar(out, type = "width"))
  if (widest > page_width) {
    cat(
      "Warning: the block ",
      k,
      ", \"",
      name,
      "\", has a line ",
      widest,
      " characters wide, wider than ",
      page_width,
      ". The screen wraps it.\n",
      sep = ""
    )
  }
  return(invisible(NULL))
}

# The option `width` of show_block(), and the widest line of a page that
# gets no warning.
page_width <- 270

# The label of the blocks of real results from fake real data, see
# initialize_project(fake_real_data = TRUE).
fake_real_label <- "FAKE REAL DATA"

# The files of the blocks and of their formatters, relative to the project
# folder, and the file of their raw values in the folder of each scenario.
blocks_r_file <- "manuscript/blocks.R"
formatters_r_file <- "manuscript/formatters.R"
blocks_qs2_file <- "blocks.qs2"

# The raw values of the blocks of the scenario "real", for show_blocks(),
# show_block() and export_blocks(): a list with `values`, from
# writeit::read_blocks(), `formats`, the name of the formatter of each block or
# NA, `formatters`, their functions, `version`, `run_date`, `fake`, and the
# manifest `manifest` of the results. `version` and `home` default to the last
# initialize_project() of this R session. It sets the options of a page, and
# the caller sets them back.
blocks_context <- function(version, home) {
  if (is.null(version) || is.null(home)) {
    check_state("show_blocks")
  }
  version <- check_version(if (is.null(version)) state$version else version)
  home <- if (is.null(home)) state$home else home
  folder <- scenario_dir(version, "real", home)
  file <- file.path(folder, "results.qs2")
  if (!file.exists(file)) {
    stop("There is no results file at ", file, call. = FALSE)
  }
  check_assertions(folder, file)
  manifest <- results_manifest(folder)
  check_run_of_real(folder, file, manifest)
  source <- code_folder(home)
  code <- file.path(source, blocks_r_file)
  values <- writeit::read_blocks(file.path(folder, blocks_qs2_file), code)
  options(
    width = page_width,
    max.print = .Machine$integer.max,
    datatable.print.nrows = Inf,
    datatable.print.colnames = "top",
    datatable.print.class = FALSE,
    datatable.print.trunc.cols = FALSE
  )
  run_date <- manifest[["run_date"]]
  return(list(
    values = values,
    formats = block_formats(code)[names(values)],
    formatters = block_formatters(file.path(source, formatters_r_file)),
    version = version,
    run_date = if (is_one_string(run_date)) run_date else "an unknown date",
    fake = isTRUE(manifest[["fake"]]),
    manifest = manifest
  ))
}

# The name of the formatter of each block of the file `file`, by the name of
# the block, NA for a block without one. writeit::read_blocks() checked the
# shape of the file, so its top level only assigns functions and constants.
block_formats <- function(file) {
  env <- new.env(parent = parent.env(globalenv()))
  sys.source(file, envir = env)
  return(vapply(
    env[["blocks"]],
    function(b) {
      return(if (is.null(b[["format"]])) NA_character_ else b[["format"]])
    },
    character(1)
  ))
}

# The formatters of the project from the file `file`, when it is there, over
# the house formatters of writeit, as a named list of functions.
block_formatters <- function(file) {
  env <- new.env(parent = parent.env(globalenv()))
  if (file.exists(file)) {
    sys.source(file, envir = env)
  }
  own <- Filter(is.function, as.list(env))
  return(utils::modifyList(writeit::house_formatters(), own))
}

# What show_block() prints for the block `k` of `ctx`: the formatted value, or
# the raw value of a block without a formatter. A named list of data.frames
# becomes the lines that it prints. An error names the block.
shown_value <- function(ctx, k) {
  value <- ctx$values[[k]]
  name <- ctx$formats[[k]]
  if (!is.na(name)) {
    fn <- ctx$formatters[[name]]
    value <- tryCatch(
      if (is.null(fn)) {
        stop(
          "there is no formatter ",
          name,
          " in ",
          formatters_r_file,
          call. = FALSE
        )
      } else {
        fn(value)
      },
      error = function(e) {
        stop(
          "The block ",
          k,
          ", \"",
          names(ctx$values)[k],
          "\", failed: ",
          conditionMessage(e),
          call. = FALSE
        )
      }
    )
  }
  if (is.data.frame(value) || !is.list(value)) {
    return(value)
  }
  return(unlist(lapply(names(value), function(n) {
    x <- as.data.frame(value[[n]])
    return(c(n, utils::capture.output(print(x, row.names = FALSE)), ""))
  })))
}

# Step 7 of save_results(): writes the blocks.qs2 of each scenario of
# `scenarios`. It stops without manuscript/blocks.R. When a block fails on one
# scenario, no scenario of the call keeps a blocks.qs2.
save_blocks <- function(scenarios) {
  if (!file.exists(file.path(code_folder(), blocks_r_file))) {
    stop(
      "The project has no ",
      blocks_r_file,
      ", so save_results() wrote no blocks. The results files are there. ",
      "Declare the blocks, and run pbn::make_outputs().",
      call. = FALSE
    )
  }
  done <- FALSE
  files <- file.path(scenario_dir(state, scenarios), blocks_qs2_file)
  on.exit(if (!done) delete_paths(files), add = TRUE)
  for (s in scenarios) {
    make_scenario_blocks(s)
  }
  done <- TRUE
  return(invisible(NULL))
}

# Writes the blocks.qs2 of the scenario `s` from the results of simulation 1,
# with writeit::make_blocks(). The stamp names that results file, so each
# reader checks the values against it and not against the stacked results.
# `run_all` is TRUE, because the functions folder holds definitions only, and
# _cfg.R MAY call a function such as pbn::real_data_is_fake().
make_scenario_blocks <- function(s) {
  folder <- scenario_dir(state, s)
  tryCatch(
    writeit::make_blocks(
      blocks_results_file(folder),
      file.path(code_folder(), blocks_r_file),
      file.path(folder, blocks_qs2_file),
      home = code_folder(),
      run_all = TRUE
    ),
    error = function(e) {
      stop(
        "The blocks of the scenario \"",
        s,
        "\": ",
        conditionMessage(e),
        call. = FALSE
      )
    }
  )
  return(invisible(NULL))
}

# The results file that the blocks of the scenario folder `folder` read: the
# file of simulation 1. A scenario with 1 simulation has it as results.qs2.
blocks_results_file <- function(folder) {
  if (is_one_sim(folder)) {
    return(file.path(folder, "results.qs2"))
  }
  return(file.path(folder, sim_file(1)))
}

# The number of the block `k`, given by number or by name, in the names
# `names`.
block_number <- function(names, k) {
  if (is_one_string(k) && k %in% names) {
    return(match(k, names))
  }
  if (is_count(k) && k <= length(names)) {
    return(as.integer(k))
  }
  stop(
    "There is no block ",
    if (is_one_string(k)) encodeString(k, quote = "\"") else format(k),
    ". The project has ",
    length(names),
    " blocks: give a number from 1 to ",
    length(names),
    ", or a name. pbn::show_blocks() lists them.",
    call. = FALSE
  )
}

# The count of numbers in the raw value `value` of a block: the cells of
# its numeric columns, over each data.frame of a list.
block_numbers <- function(value) {
  if (!is.data.frame(value)) {
    return(sum(vapply(value, block_numbers, integer(1))))
  }
  numeric <- vapply(value, is.numeric, logical(1))
  return(as.integer(sum(numeric) * nrow(value)))
}

# The warning lines of show_blocks() and export_blocks() for the raw values
# `values`, a list in the order of the blocks: one line for each block with
# more numbers than `max_numbers`.
big_block_lines <- function(values, max_numbers) {
  n <- vapply(values, block_numbers, integer(1))
  big <- which(n > max_numbers)
  return(sprintf(
    paste0(
      "Warning: the block %d, \"%s\", holds %d numbers, more than %d. Its ",
      "pages are many. Use writeit::block(digits = ) or a coarser grid, and ",
      "pbn::export_blocks(hex = TRUE)."
    ),
    big,
    names(values)[big],
    n[big],
    rep(as.integer(max_numbers), length(big))
  ))
}

# Stops when `max_numbers` is not a whole number of 1 or more.
check_max_numbers <- function(max_numbers) {
  if (!is_count(max_numbers)) {
    stop("`max_numbers` must be a whole number of 1 or more.", call. = FALSE)
  }
  return(invisible(NULL))
}

# Records the options of R now, and returns a function that sets them back
# and removes each option that was added since.
keep_options <- function() {
  before <- options()
  return(function() {
    added <- setdiff(names(options()), names(before))
    options(stats::setNames(rep(list(NULL), length(added)), added))
    options(before)
    return(invisible(NULL))
  })
}

# The rows of a value of a block: of a data.frame, or one for each element of
# a character vector.
block_rows <- function(value) {
  if (is.data.frame(value)) {
    return(nrow(value))
  }
  return(length(value))
}

# Prints the rows `i` of the value `value` of a block: a character vector as
# lines, a data.table and a data.frame without row names, with the options
# of blocks_context(). A tibble prints as a data.frame, because its print
# method cuts columns.
print_page <- function(value, i) {
  if (!is.data.frame(value)) {
    cat(as.character(value[i]), sep = "\n")
    return(invisible(NULL))
  }
  if (inherits(value, "tbl_df")) {
    value <- as.data.frame(value)
  }
  page <- value[i, , drop = FALSE]
  if (data.table::is.data.table(page)) {
    page <- data.table::setalloccol(page)
  }
  print(page, row.names = FALSE)
  return(invisible(NULL))
}
