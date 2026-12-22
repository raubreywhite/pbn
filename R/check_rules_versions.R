# freeze_version(), and the rule no_cross_version_reads, which keeps a version to its own
# files.

#' Freeze a version of a project
#'
#' `freeze_version()` writes the file `<version>.frozen.md5` in `home`, with
#' the md5 of `<version>_run.R` and of each file under `<version>_functions/`.
#' The rule `frozen_versions_unchanged` of [check_all()] then fails when
#' one of these files changes, or when a file comes or goes.
#'
#' @param version The version, `"v"` and three digits, for example `"v001"`.
#' @param home The project folder.
#' @details
#' The file has one line for each file, `<md5>  <path>`, in the format of
#' the command `md5sum`. Each path is relative to `home`, and the lines are
#' sorted by path in the C locale. The files under `<version>_functions/` are
#' all files at any depth, hidden files too.
#'
#' The md5 of a file with the extension `.R` or `.r` is the md5 of its text
#' with LF line ends. Each CR LF counts as LF, because R parses the file the
#' same either way. So a checkout with CR LF line ends, for example on
#' Windows with the git setting `core.autocrlf = true`, gives the same md5
#' for such a file. The md5 of every other file is that of its bytes. When
#' each `.R` file has LF line ends, `md5sum -c v001.frozen.md5`, run in
#' `home`, also checks the files.
#'
#' Freeze a version when its results go into a manuscript or to a reader.
#' A change after that goes into a new version. A second call of
#' `freeze_version()` writes the file again, so it records every change
#' since the first call as intended. It then prints the files whose md5 it changes.
#' @return Invisibly, the path of the file, relative to `home`.
#' @examples
#' home <- file.path(tempdir(), "pbn_freeze_example")
#' dir.create(file.path(home, "v001_functions"), recursive = TRUE)
#' writeLines("x <- 1", file.path(home, "v001_run.R"))
#' writeLines("f <- function() return(1)", file.path(home, "v001_functions", "f.R"))
#' pbn::freeze_version("v001", home = home)
#' readLines(file.path(home, "v001.frozen.md5"))
#'
#' unlink(home, recursive = TRUE)
#' @family checks
#' @export
freeze_version <- function(version, home = ".") {
  check_version(version)
  run <- paste0(version, "_run.R")
  folder <- paste0(version, "_functions")
  if (
    !file.exists(file.path(home, run)) || !dir.exists(file.path(home, folder))
  ) {
    stop(
      "freeze_version() needs ",
      run,
      " and ",
      folder,
      "/ in ",
      home,
      ". Give the folder of the project as `home`.",
      call. = FALSE
    )
  }
  manifest <- frozen_file(version)
  changed <- frozen_rows(home, version)
  if (nrow(changed) > 0) {
    message(
      "freeze_version(): ",
      manifest,
      " now records these changes as intended:\n",
      frozen_lines(changed)
    )
  }
  return(invisible(checkit::freeze(c(run, folder), manifest, home)))
}

# The function that writes a manifest, in the details of frozen_versions_unchanged. The
# rule also reads the manifests of drafts.
frozen_writer <- "pbn::freeze_version() or writeit::freeze_built()"

# The findings of frozen_versions_unchanged of checkit on the manifest of the version
# `version` in `home`: no row when no file changed, came or went, or without a manifest.
frozen_rows <- function(home, version) {
  rule <- all_rules()[["frozen_versions_unchanged"]]
  manifest <- list(
    manifest = frozen_file(version),
    covers = version_code(home, version),
    missing_detail = NULL
  )
  return(rule$fn(home, list(frozen = list(manifest))))
}

# The rows `rows` of frozen_rows() as lines for a message.
frozen_lines <- function(rows) {
  detail <- sub("(: (changed|removed|added)) after .*$", "\\1", rows$detail)
  return(paste0("  ", detail, collapse = "\n"))
}

# The fix of a finding of frozen_versions_unchanged with the detail `detail`.
frozen_fix <- function(detail) {
  if (
    grepl("^v[0-9]{3}\\.frozen\\.md5: missing, and v[0-9]{3} is older", detail)
  ) {
    version <- substr(detail, 1, 4)
    return(paste0(
      "run pbn::freeze_version(\"",
      version,
      "\"), or restore ",
      frozen_file(version),
      " with git if it was deleted"
    ))
  }
  return(paste(
    "put the files back as they were and make the change in a new version or a",
    "new draft, or run pbn::freeze_version() again to record a change of a",
    "version as intended"
  ))
}

# The parse data of the file `file` in the order of the file, with the
# backticks of a quoted call name removed. No row for a file that R cannot
# parse.
file_tokens <- function(file) {
  tokens <- utils::getParseData(parse_or_null(file, keep_source = TRUE))
  if (is.null(tokens)) {
    return(data.frame(
      token = character(0),
      text = character(0),
      line1 = integer(0),
      col1 = integer(0),
      id = integer(0),
      parent = integer(0)
    ))
  }
  tokens <- tokens[order(tokens$line1, tokens$col1), , drop = FALSE]
  quoted <- tokens$token == "SYMBOL_FUNCTION_CALL"
  tokens$text[quoted] <- gsub("`", "", tokens$text[quoted], fixed = TRUE)
  return(tokens)
}

# The value of the string constant `text` as the parser read it, or NA when
# it is not one string, for example a long string that the parse data
# shortens.
string_value <- function(text) {
  value <- tryCatch(str2lang(text), error = function(e) return(NULL))
  if (!is_one_string(value)) {
    return(NA_character_)
  }
  return(value)
}

# The string `x` in double quotes, cut at 40 characters, with "..." after
# the quotes when it is cut.
shown_string <- function(x) {
  if (nchar(x) <= 40) {
    return(encodeString(x, quote = "\""))
  }
  return(paste0(encodeString(substr(x, 1, 40), quote = "\""), "..."))
}

# A part of a path that names an item of the version vNNN of the house
# layout, with the version in the first group.
version_item_pattern <- paste0(
  "^v([0-9]{3})(_(run\\.R|functions|cache_gitexclude|test|",
  "check_functions\\.R|one_file\\.R)|\\.frozen\\.md5)?$"
)

# What the string `x` names outside the version `version`: "vMMM" for the
# first part of a path that names the version vMMM or one of its items,
# "adhoc/" for a part adhoc, and NA for neither. The parts are split at "/"
# and "\".
cross_version_target <- function(x, version) {
  parts <- strsplit(x, "[/\\\\]+")[[1]]
  other <- parts[grepl(version_item_pattern, parts)]
  other <- other[sub(version_item_pattern, "v\\1", other) != version]
  if (length(other) > 0) {
    return(sub(version_item_pattern, "v\\1", other[1]))
  }
  if ("adhoc" %in% parts) {
    return("adhoc/")
  }
  return(NA_character_)
}

# The rule no_cross_version_reads: no string constant of a run script or of
# a file of a functions folder of vNNN names another version or the folder
# adhoc/, see cross_version_target(). A file that R cannot parse fails
# loc_per_file, so this rule skips it.
rule_no_cross_version_reads <- function(path, files) {
  rule <- "no_cross_version_reads"
  code <- files$scripts_sorted
  code <- code[!grepl(manuscript_code_pattern, code)]
  out <- list()
  for (f in code) {
    tokens <- file_tokens(file.path(path, f))
    strings <- tokens[tokens$token == "STR_CONST", , drop = FALSE]
    values <- vapply(
      strings$text,
      string_value,
      character(1),
      USE.NAMES = FALSE
    )
    target <- vapply(
      values,
      function(v) {
        return(
          if (is.na(v)) {
            NA_character_
          } else {
            cross_version_target(v, files$newest)
          }
        )
      },
      character(1),
      USE.NAMES = FALSE
    )
    hit <- which(!is.na(target))
    out[[f]] <- project_row(
      rule,
      "FAIL",
      rep(f, length(hit)),
      paste0(
        f,
        ":",
        strings$line1[hit],
        ": ",
        vapply(values[hit], shown_string, character(1), USE.NAMES = FALSE),
        " names ",
        target[hit],
        recycle0 = TRUE
      )
    )
  }
  return(bind_rows(out))
}
