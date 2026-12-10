# Block figures: figure(), make_figures(), bin_counts(), and the drawing
# that make_outputs() and make_figures() share.

#' Declare the figure of a block
#'
#' `figure()` declares a figure that is drawn from the raw value of one
#' [block()] only. Give it as the argument `figure` of [block()].
#'
#' @param name The name of the figure, as the rule `display_numbering` of
#'   [check_project()] needs it: `fig_N_<name>`, `fig_sN_<name>` or
#'   `fig_edN_<name>`, with lower-case letters, digits and `_` only, at most
#'   31 characters. The file of the figure is `<name>.pdf`, and its sheet of
#'   `data_behind_figures.xlsx` is `<name>`.
#' @param fn A function of the raw value of the block, a data.frame. It
#'   returns a ggplot or a patchwork.
#' @param width,height The size of the figure in inches.
#' @param formats The files of the figure: `"pdf"`, `"png"` or both. A PNG
#'   has 300 dots per inch, for a document such as a Word file that cannot
#'   hold a PDF. The default is `"pdf"`.
#' @details
#' A block figure is the way to take a figure off a server, such as TSD, where
#' only aggregate numbers leave. The server runs the file of [to_one_file()],
#' and [make_outputs()] draws the figure there. [export_blocks()] takes the
#' raw value of the block off the server as text. On this computer,
#' [import_blocks()] reads the text into `blocks.qs2`, and [make_figures()]
#' draws the same figure from it, with the same function. So no screenshot
#' is needed, and a new style of the figure needs no new run on the server.
#'
#' `fn` MUST draw from its argument only, not from `results` or from a file.
#' Like a block function, it MUST name the package of each function that it
#' calls, for example `ggplot2::ggplot()`.
#'
#' A figure of the data of each person, such as a density or a histogram,
#' becomes a block figure when the block returns counts, for example from
#' [bin_counts()]. A figure that cannot be drawn from a block value stays a
#' figure of the output function of [make_outputs()]. The rule
#' `figures_from_blocks` of the set `house_2026_12_03` warns on such a
#' figure, and `allow:` of `pbn.yml` lists it by its path.
#'
#' In `blocks.R`, `name` MUST be one string in the call, so that
#' [check_project()] reads it without running code:
#'
#' ```r
#' blocks <- list(
#'   "Figure 1" = pbn::block(
#'     function(results) results$estimates,
#'     format = "ci",
#'     figure = pbn::figure("fig_1_estimates", function(x) {
#'       ggplot2::ggplot(x, ggplot2::aes(x = term, y = est)) +
#'         ggplot2::geom_point()
#'     })
#'   )
#' )
#' ```
#' @return An object of the class `pbn_figure`: a list with `name`, `fn`,
#'   `width`, `height` and `formats`.
#' @family output
#' @seealso [block()], [make_figures()], `vignette("pbn")`, section "Running
#'   on an air-gapped server".
#' @export
figure <- function(name, fn, width = 7, height = 5, formats = "pdf") {
  check_figure_name(name)
  if (!is.function(fn)) {
    stop("`fn` must be a function of the raw value of the block.", call. = FALSE)
  }
  check_figure_size(width, height)
  check_figure_formats(formats)
  return(structure(
    list(
      name = name,
      fn = fn,
      width = width,
      height = height,
      formats = formats
    ),
    class = "pbn_figure"
  ))
}

# Stops unless `name` is a name of figure(): fig_N_<name>, fig_sN_<name> or
# fig_edN_<name>, at most figure_name_chars characters.
check_figure_name <- function(name) {
  if (!is_one_string(name) || !grepl(figure_name_pattern, name)) {
    stop(
      "`name` must be one name fig_N_<name>, fig_sN_<name> or ",
      "fig_edN_<name>, with lower-case letters, digits and _ only.",
      call. = FALSE
    )
  }
  if (nchar(name) > figure_name_chars) {
    stop(
      "`name` has ",
      nchar(name),
      " characters. It is the name of a sheet of data_behind_figures.xlsx, ",
      "and Excel allows at most ",
      figure_name_chars,
      " characters.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# Stops unless `width` and `height` are numbers above 0.
check_figure_size <- function(width, height) {
  size_ok <- function(x) {
    return(is.numeric(x) && length(x) == 1 && !is.na(x) && x > 0)
  }
  if (!size_ok(width) || !size_ok(height)) {
    stop("`width` and `height` must be numbers above 0, in inches.", call. = FALSE)
  }
  return(invisible(NULL))
}

# Stops unless `formats` is "pdf", "png" or both, each once.
check_figure_formats <- function(formats) {
  ok <- is.character(formats) &&
    length(formats) > 0 &&
    !anyNA(formats) &&
    all(formats %in% figure_formats) &&
    anyDuplicated(formats) == 0
  if (!ok) {
    stop("`formats` must be \"pdf\", \"png\" or both.", call. = FALSE)
  }
  return(invisible(NULL))
}

# The file formats of figure().
figure_formats <- c("pdf", "png")

# The pattern of the name of figure().
figure_name_pattern <- "^fig_(s|ed)?[1-9][0-9]*_[a-z0-9_]*[a-z0-9]$"

# The most characters of the name of figure(), the limit of a sheet name of
# Excel.
figure_name_chars <- 31L

#' Draw the block figures of a version from its blocks
#'
#' `make_figures()` draws each block figure, see [figure()], from the raw
#' values that [read_blocks()] returns, and writes the raw value of each
#' such block as a sheet of `data_behind_figures.xlsx`.
#'
#' @inheritParams show_blocks
#' @details
#' Call it on this computer after [import_blocks()], then call
#' [copy_outputs()]. It needs [initialize_project()] of `version` in this R
#' session, because the figures come from the functions folder.
#'
#' For real values it writes into `<version>_results/real/output/`. In a
#' one-file version, see [initialize_project()], only `make_figures()`
#' writes the folders `output/` and `output_fake_data/` of `real/`, and it
#' deletes both first. In another project,
#' [make_outputs()] writes the folder, and `make_figures()` replaces only
#' its own files and sheets there.
#'
#' Without `<version>_results/real/blocks.qs2`, or when that file is marked
#' fake, the values are fake. [read_blocks()] then gives a warning, and
#' `make_figures()` writes into `output_fake_data/` beside the `blocks.qs2`
#' that it read. Each name there starts with `fake_data_`, and each figure
#' carries the label "FAKE DATA", as in [make_outputs()].
#'
#' The file of each figure is `<name>.pdf`, and `<name>.png` with
#' `formats = "png"` of [figure()]. When a block figure stops, or
#' does not return a ggplot, `make_figures()` stops, and the error names
#' the figure and the block.
#' @return Invisibly, the paths of the files that it wrote, relative to the
#'   project folder. `character(0)` when no block has a figure.
#' @family output
#' @seealso [figure()], [export_blocks()], `vignette("pbn")`.
#' @export
make_figures <- function(version = NULL, home = NULL) {
  if (is.null(state$results)) {
    stop(
      "Call pbn::initialize_project() before pbn::make_figures(). Run the ",
      "first call of ",
      if (is.null(version)) "vNN" else version,
      "_run.R, pbn::initialize_project(), in this R session, then call ",
      "pbn::make_figures().",
      call. = FALSE
    )
  }
  if (is.null(version)) {
    version <- state$version
  }
  if (!identical(version, state$version)) {
    stop(
      "The blocks in this R session are those of ",
      state$version,
      ", not of ",
      version,
      ". Call pbn::initialize_project() for ",
      version,
      " first.",
      call. = FALSE
    )
  }
  if (is.null(home)) {
    home <- state$home
  }
  blocks <- get0("blocks", envir = state$env, inherits = FALSE)
  check_blocks(blocks, version)
  if (length(figure_blocks(blocks)) == 0) {
    cat("pbn: no block of ", version, " has a figure.\n", sep = "")
    return(invisible(character(0)))
  }
  from <- blocks_source(version, home)
  folder <- dirname(from$file)
  dir <- file.path(folder, if (from$fake) "output_fake_data" else "output")
  prefix <- if (from$fake) "fake_data_" else ""
  if (is_one_file_version(version, home)) {
    # Only make_figures() writes the output folders of real/ in a one-file
    # version. Both go, so no figure of earlier values stays beside fake
    # ones.
    real <- file.path(home, paste0(version, "_results"), "real")
    delete_paths(file.path(real, real_output_folders), recursive = TRUE)
  }
  if (!dir.exists(dir)) {
    create_folder(dir)
  }
  files <- draw_figures(from$values, blocks, dir, from$fake, prefix, TRUE)
  rel <- file.path(paste0(version, "_results"), basename(folder), basename(dir))
  cat(
    "pbn: drew ",
    length(figure_blocks(blocks)),
    if (length(figure_blocks(blocks)) == 1) " block figure" else " block figures",
    " into ",
    rel,
    "/",
    if (from$fake) ", from fake values",
    ".\n",
    sep = ""
  )
  return(invisible(file.path(rel, files)))
}

# The blocks of `blocks` with a figure.
figure_blocks <- function(blocks) {
  return(Filter(
    function(b) return(is_pbn_block(b) && !is.null(b[["figure"]])),
    blocks
  ))
}

# make_outputs(): the block figures of the scenario in `folder`, from its
# blocks.qs2, into `dir`. Nothing when no block has a figure.
draw_scenario_figures <- function(folder, dir, fake) {
  blocks <- get0("blocks", envir = state$env, inherits = FALSE)
  if (length(figure_blocks(blocks)) == 0) {
    return(invisible(character(0)))
  }
  file <- file.path(folder, blocks_qs2_file)
  if (!file.exists(file)) {
    stop(
      "There is no ",
      file,
      " for the block figures. Write it with pbn::update_blocks() or with a ",
      "run.",
      call. = FALSE
    )
  }
  values <- qs2::qs_read(file)
  return(invisible(draw_figures(values, blocks, dir, fake, "", FALSE)))
}

# Draws each block figure of `blocks` from the raw values `values` into
# `dir`: the file <prefix><name>.pdf, and the sheet <name> of
# <prefix>data_behind_figures.xlsx. It adds the sheets to that workbook
# when it exists. `replace` TRUE replaces a sheet of the same name, and
# FALSE stops on it. `fake` TRUE puts the label "FAKE DATA" on each figure.
# Returns the names of the files, sorted.
draw_figures <- function(values, blocks, dir, fake, prefix, replace) {
  figures <- figure_blocks(blocks)
  names <- vapply(figures, function(b) return(b$figure$name), character(1))
  twice <- unique(names[duplicated(names)])
  if (length(twice) > 0) {
    stop(
      "More than one block has the figure ",
      twice[1],
      ". Give each figure a name of its own.",
      call. = FALSE
    )
  }
  book <- paste0(prefix, display_figure_data_file)
  path <- file.path(dir, book)
  wb <- if (file.exists(path)) {
    openxlsx::loadWorkbook(path)
  } else {
    openxlsx::createWorkbook()
  }
  if (!replace) {
    check_figure_clash(figures, wb, dir, prefix)
  }
  files <- book
  for (k in names(figures)) {
    f <- figures[[k]]$figure
    value <- figure_value(values, k)
    q <- draw_one_figure(f, k, value)
    if (fake) {
      q <- fake_label_plot(q)
    }
    # A figure() of an older pbn has no formats.
    for (ext in if (is.null(f$formats)) "pdf" else f$formats) {
      out <- paste0(prefix, f$name, ".", ext)
      ggplot2::ggsave(
        file.path(dir, out),
        q,
        width = f$width,
        height = f$height,
        units = "in",
        device = if (ext == "pdf") figure_device() else "png",
        dpi = 300
      )
      files <- c(files, out)
    }
    if (f$name %in% names(wb)) {
      openxlsx::removeWorksheet(wb, f$name)
    }
    openxlsx::addWorksheet(wb, f$name)
    openxlsx::writeData(wb, f$name, as.data.frame(value))
  }
  openxlsx::saveWorkbook(wb, path, overwrite = TRUE)
  return(sort(files, method = "radix"))
}

# Stops before make_outputs() draws a block figure when the output function
# wrote a file <prefix><name>.pdf or a sheet <name> of the workbook `wb` in
# `dir` for a figure of `figures`. The error names the first clash.
check_figure_clash <- function(figures, wb, dir, prefix) {
  for (k in names(figures)) {
    f <- figures[[k]]$figure
    name <- f$name
    out <- paste0(prefix, name, ".", if (is.null(f$formats)) "pdf" else f$formats)
    there <- out[file.exists(file.path(dir, out))]
    what <- if (length(there) > 0) {
      paste0("a file ", there[1])
    } else if (name %in% names(wb)) {
      paste0("a sheet ", name, " in data_behind_figures.xlsx")
    }
    if (!is.null(what)) {
      stop(
        "The output function already wrote ",
        what,
        ", the name of the figure of the block \"",
        k,
        "\". Give the figure of the output function another name.",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# The raw value of the block `k` of `values` for its figure. Stops when
# blocks.qs2 has no such block.
figure_value <- function(values, k) {
  if (!k %in% names(values)) {
    stop(
      "blocks.qs2 holds no block \"",
      k,
      "\" for its figure. Write it again with pbn::update_blocks(), or ",
      "import the blocks of the server again.",
      call. = FALSE
    )
  }
  return(values[[k]])
}

# The figure `f` of the block `k` drawn from `value`. Stops when the figure
# function stops or returns no ggplot, and the error names both.
draw_one_figure <- function(f, k, value) {
  q <- tryCatch(f$fn(value), error = function(e) {
    stop(
      "The figure ",
      f$name,
      " of the block \"",
      k,
      "\" failed: ",
      conditionMessage(e),
      call. = FALSE
    )
  })
  if (!inherits(q, "ggplot")) {
    stop(
      "The figure ",
      f$name,
      " of the block \"",
      k,
      "\" returned an object of the class ",
      class(q)[1],
      ". It MUST return a ggplot or a patchwork.",
      call. = FALSE
    )
  }
  return(q)
}

# The device of a block figure: cairo_pdf, which embeds the fonts and draws
# the minus sign U+2212, when R has cairo, else pdf.
figure_device <- function() {
  if (isTRUE(capabilities("cairo"))) {
    return(grDevices::cairo_pdf)
  }
  return("pdf")
}

#' Count the values of each bin, for a block figure of the data of each person
#'
#' `bin_counts()` turns a numeric vector, such as the values of each person,
#' into counts by bin. A block returns the counts, and its [figure()] draws
#' them as a histogram or a density. So the figure leaves a server as
#' aggregate numbers.
#'
#' @param x A numeric vector. `NA` values are dropped.
#' @param breaks The limits of the bins, a sorted numeric vector of 2 or more
#'   distinct numbers.
#' @details
#' Each bin holds the values from its lower limit, and below its upper
#' limit. The last bin holds its upper limit too. `density` is the count
#' over the count of all values times the width of the bin, so the area of
#' the bins is 1. It stops when a value is outside the breaks.
#'
#' `bin_counts()` does not hide or merge a small count. A count of one
#' person MAY leave the server. A combination of attributes that identifies
#' a person MUST NOT, and the person who exports the blocks judges that.
#' @return A data.frame with one row for each bin, and the columns `lo`,
#'   `hi`, `n` (integer) and `density`.
#' @examples
#' bin_counts(c(1.2, 2.5, 2.7, 3.9), breaks = 1:4)
#' @family output
#' @seealso [figure()].
#' @export
bin_counts <- function(x, breaks) {
  if (!is.numeric(x)) {
    stop("`x` must be numeric.", call. = FALSE)
  }
  ok_breaks <- is.numeric(breaks) &&
    length(breaks) >= 2 &&
    !anyNA(breaks) &&
    all(diff(breaks) > 0)
  if (!ok_breaks) {
    stop(
      "`breaks` must be a sorted numeric vector of 2 or more distinct ",
      "numbers.",
      call. = FALSE
    )
  }
  x <- x[!is.na(x)]
  outside <- sum(x < breaks[1] | x > breaks[length(breaks)])
  if (outside > 0) {
    stop(
      outside,
      if (outside == 1) " value is" else " values are",
      " outside the breaks ",
      breaks[1],
      " to ",
      breaks[length(breaks)],
      ".",
      call. = FALSE
    )
  }
  bins <- length(breaks) - 1L
  i <- findInterval(x, breaks, rightmost.closed = TRUE)
  n <- tabulate(i, nbins = bins)
  lo <- breaks[-length(breaks)]
  hi <- breaks[-1]
  return(data.frame(
    lo = lo,
    hi = hi,
    n = n,
    density = n / (length(x) * (hi - lo))
  ))
}
