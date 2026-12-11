# The copies of the real output in a built manuscript folder: copy_outputs()
# and the rule built_outputs_current of the set house_2026_12_01.

#' Copy the real output of a version into its built manuscript folder
#'
#' `copy_outputs()` copies each file of `<version>_results/real/output/` into
#' `manuscript/built/<version>/`, so the built manuscript is next to its
#' figures and tables. It also deletes each file there with an output name
#' that is not in the output folder now, so a removed figure does not stay.
#'
#' Call it in `<version>_run.R` after [make_outputs()]. A manuscript in
#' `manuscript/built/<version>/` then reads a figure such as `fig_1_gap.png`
#' from its own folder. The rule `built_outputs_current` of [check_project()]
#' fails a run script without the call, and a copy that is missing,
#' different or stale.
#'
#' An output name is a name that the rule `display_numbering` allows in an
#' output folder: `fig_N_<name>`, `fig_sN_<name>`, `fig_edN_<name>`, `tables.xlsx`,
#' `data_behind_figures.xlsx`, `<key>_<name>_external.txt` and
#' `nonum_<name>`. From the set `house_2026_12_12`, the rule
#' `no_nonum_outputs` fails each output `nonum_<name>`. `copy_outputs()`
#' still copies it. `copy_outputs()` deletes no file with another name, such as
#' `manuscript.qmd`. A file with an output name in `manuscript/built/<version>/`
#' belongs to `copy_outputs()`: do not put one there by hand.
#'
#' @param version The version, such as `"v01"`.
#' @param home The top folder of the project. The default `"."` is the
#'   working directory.
#' @returns The paths of the copies in `manuscript/built/<version>/`,
#'   invisibly. It creates that folder when it is missing. It stops when the
#'   output folder is missing or holds no file. In a one-file version, see
#'   [initialize_project()], only [make_figures()] writes that folder, after
#'   [import_blocks()]. There, without it, `copy_outputs()` prints the steps
#'   to run and returns `character(0)` invisibly, so the run script on fake
#'   data ends.
#' @family output
#' @export
#' @examples
#' home <- tempfile()
#' dir.create(file.path(home, "v01_results", "real", "output"), recursive = TRUE)
#' writeLines("x", file.path(home, "v01_results", "real", "output", "nonum_n.txt"))
#' copy_outputs("v01", home = home)
#' list.files(file.path(home, "manuscript", "built", "v01"))
#' unlink(home, recursive = TRUE)
copy_outputs <- function(version, home = ".") {
  if (!is_one_string(version) || !grepl("^v[0-9]{2}$", version)) {
    stop("`version` MUST be one string vNN, such as \"v01\".", call. = FALSE)
  }
  output <- file.path(home, real_output_folder(version))
  built <- file.path(home, built_folder(version))
  files <- top_files(output)
  if (length(files) == 0 && is_one_file_version(version, home)) {
    cat(
      "pbn: no real output of ",
      version,
      " yet. After pbn::import_blocks(), ",
      "run pbn::make_figures(\"",
      version,
      "\"), then pbn::copy_outputs(\"",
      version,
      "\").\n",
      sep = ""
    )
    return(invisible(character(0)))
  }
  if (length(files) == 0) {
    stop(
      "There is no file in ",
      output,
      ". Run ",
      version,
      "_run.R on the real data, so pbn::make_outputs() writes it.",
      call. = FALSE
    )
  }
  dir.create(built, recursive = TRUE, showWarnings = FALSE)
  old <- top_files(built)
  stale <- old[is_output_name(old) & !old %in% files]
  unlink(file.path(built, stale))
  to <- file.path(built, files)
  copied <- file.copy(file.path(output, files), to, overwrite = TRUE)
  if (!all(copied)) {
    stop("R could not copy ", to[!copied][1], ".", call. = FALSE)
  }
  return(invisible(to))
}

# The output folder of the scenario "real" of `version`, as make_outputs()
# writes it, relative to the project.
real_output_folder <- function(version) {
  return(paste0(version, "_results/real/output"))
}

# The built manuscript folder of `version`, relative to the project.
built_folder <- function(version) {
  return(paste0("manuscript/built/", version))
}

# The names of the files in the folder `folder`, without its folders, sorted.
# character(0) when the folder does not exist.
top_files <- function(folder) {
  names <- list.files(folder, all.files = TRUE, no.. = TRUE)
  names <- names[!dir.exists(file.path(folder, names))]
  return(sort(names, method = "radix"))
}

# TRUE for each path `x`, relative to the project, of a file at the top of a
# folder manuscript/built/vNN/ with an output name. copy_outputs() writes
# such a file, so no rule reads it as a manuscript or as code.
is_built_output_copy <- function(x) {
  return(
    grepl("^manuscript/built/v[0-9]{2}/[^/]+$", x) &
      is_output_name(basename(x))
  )
}

# The rule built_outputs_current, from the set house_2026_12_01. It reads
# the newest run version vNN only. A finding when vNN_run.R has no call
# pbn::copy_outputs("vNN"), no call of pbn::make_outputs(), or each such
# call before the first call of pbn::make_outputs(). A finding for each
# file of vNN_results/real/output/ without a copy of the same name and md5
# in manuscript/built/vNN/, and for each file there with an output name
# that the output folder does not have. A missing folder holds no file.
# The rule reads the disk, because git ignores the results folder.
rule_built_outputs_current <- function(path) {
  rule <- "built_outputs_current"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  newest <- sprintf("v%02d", max(version_number(runs)))
  # Without a real output folder, each output name in the built folder is
  # stale, so the copies are checked in both cases.
  out <- list(copy_call_row(path, newest), copy_file_rows(path, newest))
  return(bind_rows(out))
}

# The finding of built_outputs_current on the run script of `version`: no
# call copy_outputs(`version`), no call of make_outputs(), or each such call
# before the first call of make_outputs(). Zero rows when the script is
# right, or when it is missing, because version_items_complete fails that.
copy_call_row <- function(path, version) {
  rule <- "built_outputs_current"
  run <- paste0(version, "_run.R")
  if (!file.exists(file.path(path, run))) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  exprs <- parse_or_null(file.path(path, run))
  if (is.null(exprs)) {
    return(project_row(rule, "FAIL", run, paste0(run, ": R cannot parse it")))
  }
  wanted <- paste0("pbn::copy_outputs(\"", version, "\")")
  # One walk in the order of the code, so the index of a call is its order.
  calls <- find_calls(exprs, function(cl) {
    return(
      is_pbn_call(cl, "copy_outputs") || is_pbn_call(cl, "make_outputs")
    )
  })
  is_make <- vapply(calls, is_pbn_call, logical(1), name = "make_outputs")
  is_copy <- vapply(
    calls,
    function(cl) {
      return(
        is_pbn_call(cl, "copy_outputs") &&
          identical(copy_version(cl), version)
      )
    },
    logical(1)
  )
  if (!any(is_copy)) {
    return(project_row(rule, "FAIL", run, paste0(run, ": no call ", wanted)))
  }
  if (!any(is_make)) {
    return(project_row(
      rule,
      "FAIL",
      run,
      paste0(run, ": no call pbn::make_outputs() before the call ", wanted)
    ))
  }
  if (max(which(is_copy)) < min(which(is_make))) {
    return(project_row(
      rule,
      "FAIL",
      run,
      paste0(
        run,
        ": the call ",
        wanted,
        " comes before the call pbn::make_outputs(), so it copies the ",
        "output of the run before"
      )
    ))
  }
  return(project_row(rule, "FAIL", character(0), character(0)))
}

# TRUE when `cl` is a call of the pbn function `name`, as name(),
# pbn::name() or pbn:::name().
is_pbn_call <- function(cl, name) {
  f <- cl[[1]]
  if (identical(f, as.name(name))) {
    return(TRUE)
  }
  return(
    is.call(f) &&
      length(f) == 3 &&
      as.character(f[[1]]) %in% c("::", ":::") &&
      identical(f[[2]], quote(pbn)) &&
      identical(f[[3]], as.name(name))
  )
}

# The argument version of one copy_outputs() call, or NULL when the call has
# none or R cannot match it to copy_outputs().
copy_version <- function(cl) {
  matched <- tryCatch(
    match.call(copy_outputs, cl),
    error = function(e) return(NULL)
  )
  return(matched[["version"]])
}

# The findings of built_outputs_current on the copies of `version`: each
# file of the real output folder without a copy of the same name and md5 in
# manuscript/built/`version`/, and each file there with an output name that
# the output folder does not have.
copy_file_rows <- function(path, version) {
  rule <- "built_outputs_current"
  output <- real_output_folder(version)
  built <- built_folder(version)
  files <- top_files(file.path(path, output))
  copies <- top_files(file.path(path, built))
  missing <- files[!files %in% copies]
  both <- files[files %in% copies]
  md5_output <- unname(tools::md5sum(file.path(path, output, both)))
  md5_built <- unname(tools::md5sum(file.path(path, built, both)))
  differs <- both[md5_output != md5_built]
  stale <- copies[is_output_name(copies) & !copies %in% files]
  at <- function(x) return(paste0(built, "/", x, recycle0 = TRUE))
  return(rbind(
    project_row(
      rule,
      "FAIL",
      at(missing),
      paste0(
        at(missing),
        ": there is no copy of ",
        output,
        "/",
        missing,
        recycle0 = TRUE
      )
    ),
    project_row(
      rule,
      "FAIL",
      at(differs),
      paste0(
        at(differs),
        ": the copy differs from ",
        output,
        "/",
        differs,
        recycle0 = TRUE
      )
    ),
    project_row(
      rule,
      "FAIL",
      at(stale),
      paste0(
        at(stale),
        ": an output name that is not in ",
        output,
        "/",
        recycle0 = TRUE
      )
    )
  ))
}
