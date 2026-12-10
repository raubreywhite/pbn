# The rule figures_from_blocks of check_project(), from the set
# house_2026_12_03: each figure of the output is a block figure, see
# figure(). The rule reads the disk, because git ignores the results
# folder, and it reads blocks.R without running code.

# The rule figures_from_blocks. A finding for each figure file fig_* in an
# output folder of the newest run version whose name, without fake_data_
# and the extension, is not the name of a pbn::figure() in a pbn::block() of
# vNN_functions/blocks.R. An external item fig_*_external.txt is no figure
# file here.
rule_figures_from_blocks <- function(path) {
  rule <- "figures_from_blocks"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  version <- sprintf("v%02d", max(version_number(runs)))
  root <- file.path(path, paste0(version, "_results"))
  files <- list.files(root, recursive = TRUE, all.files = TRUE)
  files <- file.path(paste0(version, "_results"), files)
  outputs <- display_output_files(files, version)
  figures <- outputs[display_kind(outputs$name) == "figure", , drop = FALSE]
  stem <- tools::file_path_sans_ext(figures$name)
  blocks_file <- file.path(paste0(version, "_functions"), "blocks.R")
  known <- block_figure_names(file.path(path, blocks_file))
  bad <- figures[!stem %in% known, , drop = FALSE]
  bad <- bad[order(bad$file, method = "radix"), , drop = FALSE]
  bad_stem <- tools::file_path_sans_ext(bad$name)
  return(project_row(
    rule,
    "FAIL",
    bad$file,
    paste0(
      bad$file,
      ": ",
      bad_stem,
      " is not a figure of a pbn::block() in ",
      blocks_file,
      ", so its real version leaves a server only as a screenshot",
      recycle0 = TRUE
    )
  ))
}

# The names of the figures of the blocks of the file `file`, a blocks.R:
# the literal name of each call pbn::figure() given as the argument figure
# of a pbn::block(). character(0) when the file is missing or R cannot read
# the list blocks.
block_figure_names <- function(file) {
  return(as.character(names(figure_names_by_block(file))))
}

# The rule figures_drawn, from the set house_2026_12_10. When
# vNN_results/real/blocks.qs2 of the newest run version exists, a finding
# for each figure of a pbn::block() in vNN_functions/blocks.R that is not
# drawn from it: no file <name>.pdf or <name>.png in the output folder of
# make_figures(), or a sheet <name> of data_behind_figures.xlsx that differs
# from the value of its block. The rule compares contents, not dates,
# because git gives a file of a clone the date of the clone.
rule_figures_drawn <- function(path) {
  rule <- "figures_drawn"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  version <- sprintf("v%02d", max(version_number(runs)))
  real <- file.path(paste0(version, "_results"), "real")
  file <- file.path(path, real, blocks_qs2_file)
  by_name <- figure_names_by_block(
    file.path(path, paste0(version, "_functions"), "blocks.R")
  )
  known <- names(by_name)
  if (!file.exists(file) || length(known) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  values <- qs2::qs_read(file)
  fake <- isTRUE(attr(values, "pbn_fake"))
  prefix <- if (fake) "fake_data_" else ""
  dir <- file.path(real, if (fake) "output_fake_data" else "output")
  book <- file.path(path, dir, paste0(prefix, display_figure_data_file))
  drawn <- vapply(
    known,
    function(name) {
      return(figure_is_drawn(file.path(path, dir), prefix, name, book, values[[by_name[[name]]]]))
    },
    logical(1)
  )
  bad <- known[!drawn]
  files <- file.path(dir, paste0(prefix, bad, ".pdf", recycle0 = TRUE))
  return(project_row(
    rule,
    "FAIL",
    files,
    paste0(
      files,
      ": the figure ",
      bad,
      " is not drawn from ",
      real,
      "/blocks.qs2. Run the first call of ",
      version,
      "_run.R, then pbn::make_figures(\"",
      version,
      "\")",
      recycle0 = TRUE
    )
  ))
}

# The literal sheet names of the calls pbn::table_sheet() given as the
# argument table of a pbn::block() in the file `file`, a blocks.R.
block_table_names <- function(file) {
  out <- character(0)
  for (e in blocks_elements_of_file(file)) {
    tab <- e$args[["table"]]
    if (!is.call(tab) || !identical(tab[[1]], quote(pbn::table_sheet))) {
      next
    }
    name <- tryCatch(match.call(table_sheet, tab)[["name"]], error = function(err) {
      return(NULL)
    })
    if (is_one_string(name)) {
      out <- c(out, name)
    }
  }
  return(out)
}

# TRUE when the figure `name` is drawn in the folder `dir` from the block
# value `value`: a file <prefix><name>.pdf or .png is there, and its sheet of
# the workbook `book` holds `value`. FALSE when `value` is NULL, because
# blocks.qs2 has no such block.
figure_is_drawn <- function(dir, prefix, name, book, value) {
  files <- file.path(dir, paste0(prefix, name, c(".pdf", ".png")))
  if (is.null(value) || !any(file.exists(files)) || !file.exists(book)) {
    return(FALSE)
  }
  if (!name %in% openxlsx::getSheetNames(book)) {
    return(FALSE)
  }
  return(same_figure_value(openxlsx::read.xlsx(book, sheet = name), value))
}

# The name of the block of each figure of the file `file`, a blocks.R, as a
# list named by the figure.
figure_names_by_block <- function(file) {
  elements <- blocks_elements_of_file(file)
  out <- list()
  for (k in names(elements)) {
    fig <- elements[[k]]$args[["figure"]]
    if (!is.call(fig) || !identical(fig[[1]], quote(pbn::figure))) {
      next
    }
    args <- tryCatch(match.call(figure, fig), error = function(err) {
      return(NULL)
    })
    name <- if (is.null(args)) NULL else args[["name"]]
    if (is_one_string(name)) {
      out[[name]] <- k
    }
  }
  return(out)
}

# TRUE when the sheet `sheet`, read back from data_behind_figures.xlsx,
# holds the block value `value`. The value goes through the same write and
# read as the sheet, because Excel changes a value on the way: it keeps no
# column type, and openxlsx changes names and missing values. So the two
# sides are identical when the sheet was written from the value.
same_figure_value <- function(sheet, value) {
  file <- tempfile(fileext = ".xlsx")
  on.exit(unlink(file), add = TRUE)
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "x")
  openxlsx::writeData(wb, "x", as.data.frame(value))
  openxlsx::saveWorkbook(wb, file)
  return(identical(sheet, openxlsx::read.xlsx(file, sheet = "x")))
}
