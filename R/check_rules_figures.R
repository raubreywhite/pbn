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
  elements <- blocks_elements_of_file(file)
  out <- character(0)
  for (e in elements) {
    fig <- e$args[["figure"]]
    if (!is.call(fig) || !identical(fig[[1]], quote(pbn::figure))) {
      next
    }
    args <- tryCatch(match.call(figure, fig), error = function(err) {
      return(NULL)
    })
    name <- if (is.null(args)) NULL else args[["name"]]
    if (is_one_string(name)) {
      out <- c(out, name)
    }
  }
  return(out)
}
