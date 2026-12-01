# render_built(): the render of the sources in manuscript/built/vNN/resources/
# and the move of the .docx files to the top of manuscript/built/vNN/.

#' Render the built manuscript of a version
#'
#' `render_built()` renders each `.qmd` file of
#' `manuscript/built/<version>/resources/` with Quarto. It then moves each
#' `.docx` file that the render wrote to `manuscript/built/<version>/`, so
#' the top of that folder holds only what a reader opens.
#'
#' @param version The version, such as `"v02"`.
#' @param home The top folder of the project. The default `"."` is the
#'   working directory.
#' @details
#' `render_built()` runs `quarto render <file>` for each `.qmd` file, in
#' name order, with `resources/` as the working directory. Quarto names the
#' output after the input. So after the render of `<stem>.qmd`,
#' `render_built()` moves `resources/<stem>.docx` to the top when it exists,
#' over a file of the same name. A `.docx` file without a `.qmd` file of the
#' same stem never moves, such as `reference.docx` or the Word lock files
#' `~$*`. The rendered `.md` files and the other outputs stay in
#' `resources/`.
#'
#' The layout of `manuscript/built/<version>/` is then:
#' - at the top: the `.docx` files, the copies of [copy_outputs()] and the
#'   folder `resources/`.
#' - in `resources/`: everything else, such as the `.qmd` and `.md` files,
#'   `_setup.R`, `references.bib`, `reference.docx` and notes.
#'
#' The rule `built_layout` of [check_project()] fails another file at the
#' top. [make_checklists()] reads each `<stem>.md` of `resources/` that has a `<stem>.qmd`.
#'
#' `render_built()` stops when `resources/` is missing or holds no `.qmd`
#' file, and when `quarto` is not on the `PATH`. It also stops when a render
#' ends with a status other than 0. The `.docx` file of that render does not
#' move, and the files after it do not render.
#' @returns The paths of the moved `.docx` files, invisibly.
#' @family output
#' @export
#' @examplesIf nzchar(Sys.which("quarto"))
#' home <- tempfile()
#' res <- file.path(home, "manuscript", "built", "v01", "resources")
#' dir.create(res, recursive = TRUE)
#' writeLines(
#'   c("---", "format: docx", "---", "", "A paper."),
#'   file.path(res, "paper.qmd")
#' )
#' render_built("v01", home = home)
#' list.files(file.path(home, "manuscript", "built", "v01"))
#' unlink(home, recursive = TRUE)
render_built <- function(version, home = ".") {
  return(render_built_with(version, home, quarto_render))
}

# render_built() with the function `render`, which renders one file. It
# gets the name of a .qmd file and the folder resources/, which it MUST use
# as its working directory, and returns the exit status of the render. The
# tests give a function that writes a .docx without Quarto. Quarto names
# the output after the input, so after the render of <stem>.qmd the file
# <stem>.docx moves when it exists. A failed render stops, and its .docx
# does not move. No other .docx of resources/ moves.
render_built_with <- function(version, home, render) {
  if (!is_one_string(version) || !grepl("^v[0-9]{2}$", version)) {
    stop("`version` MUST be one string vNN, such as \"v01\".", call. = FALSE)
  }
  built <- file.path(home, built_folder(version))
  resources <- file.path(built, built_resources)
  if (!dir.exists(resources)) {
    stop(
      "There is no folder ",
      resources,
      ". Put the .qmd files of the manuscript and their sources there.",
      call. = FALSE
    )
  }
  qmd <- sort(
    list.files(resources, pattern = "\\.qmd$", ignore.case = TRUE),
    method = "radix"
  )
  if (length(qmd) == 0) {
    stop("There is no .qmd file in ", resources, ".", call. = FALSE)
  }
  moved <- character(0)
  for (f in qmd) {
    status <- render(f, resources)
    if (!identical(as.integer(status), 0L)) {
      stop(
        "quarto render ",
        f,
        " failed in ",
        resources,
        ", with status ",
        status,
        ". Its .docx did not move.",
        call. = FALSE
      )
    }
    moved <- c(moved, move_rendered_docx(f, resources, built))
  }
  return(invisible(moved))
}

# Moves <stem>.docx of the rendered file `file` from `resources` to `built`,
# over a file of the same name. Returns the path of the moved file, or
# character(0) when there is no such file, or when it is reference.docx.
move_rendered_docx <- function(file, resources, built) {
  docx <- paste0(sub("\\.qmd$", "", file, ignore.case = TRUE), ".docx")
  if (docx == "reference.docx" || !file.exists(file.path(resources, docx))) {
    return(character(0))
  }
  to <- file.path(built, docx)
  if (!file.copy(file.path(resources, docx), to, overwrite = TRUE)) {
    stop("R could not copy ", to, ".", call. = FALSE)
  }
  unlink(file.path(resources, docx))
  return(to)
}

# Renders the file `file` of the folder `folder` with `quarto render`, with
# `folder` as the working directory, and returns its exit status. Stops when
# quarto is not on the PATH.
quarto_render <- function(file, folder) {
  quarto <- Sys.which("quarto")
  if (!nzchar(quarto)) {
    stop(
      "pbn::render_built() needs Quarto, and quarto is not on the PATH. ",
      "Install Quarto from https://quarto.org.",
      call. = FALSE
    )
  }
  # A new R process with `folder` as its working directory runs quarto, so
  # the working directory of this R session does not change.
  status <- callr::r(
    function(quarto, file) {
      return(system2(quarto, c("render", shQuote(file))))
    },
    args = list(unname(quarto), file),
    wd = folder,
    show = TRUE
  )
  return(as.integer(status))
}
