# The data files of the real results against the files of this computer, for the rules
# results_pbn and data_file_times. Neither runs the project. checkit gives each finding of
# a rule the level of that rule, so the FAIL and the WARN are two rules.

# The folders of the version `version` as its run script gives them to
# pbn::initialize_project(), as named paths relative to the project folder `path`. The
# function parses the script and evaluates nothing. NA for a folder whose path is not one
# string, because only a run gives it. No folder when the names are not there either.
script_folders <- function(path, version) {
  script <- file.path(path, paste0(version, "_run.R"))
  is_init <- function(e) {
    return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
  }
  if (!file.exists(script)) {
    return(character(0))
  }
  call <- Filter(is_init, as.list(parse_or_null(script)))
  if (length(call) != 1) {
    return(character(0))
  }
  value <- tryCatch(
    match.call(initialize_project, call[[1]])$folders,
    error = function(e) return(NULL)
  )
  folders <- literal_folders(value)
  own <- !is.na(folders) & !grepl("^([/\\\\~]|[A-Za-z]:)", folders)
  folders[own] <- file.path(path, folders[own])
  return(folders)
}

# The folders of the code `value` of the argument folders: each named element of c() that
# is one string has its path, and each other named element NA. One string without a name
# is the folder main. An element without a name beside others gives no folder, and
# initialize_project() stops on it.
literal_folders <- function(value) {
  if (is.call(value) && identical(value[[1]], as.name("c"))) {
    value <- as.list(value)[-1]
  } else {
    value <- list(value)
  }
  out <- vapply(
    value,
    function(x) return(if (is_one_string(x)) x else NA_character_),
    character(1)
  )
  if (is.null(names(out))) {
    names(out) <- rep("", length(out))
  }
  if (length(out) == 1 && !nzchar(names(out)) && !is.na(out)) {
    names(out) <- "main"
  }
  return(out[nzchar(names(out))])
}

# What the data files `recorded`, manifest$data_files, are now in the folders of the run
# script of `version`, a list of four character vectors. It compares each file that is on
# this computer, in each folder:
# - `changed`: the files with another size. Also a file that went from a folder that
#   data_folders_there() finds.
# - `unsure`: the files with another time, the same size and an md5 in the manifest.
#   changed_data_files() compares the md5.
# - `touched`: the files with another time and the same size, when the manifest has no
#   md5 of the file, as before pbn 2027.1.4, or when R cannot read the file now. A copy
#   of a file has another time too, so its content can be the same. Never an empty file,
#   whose content cannot differ.
# - `absent`: the other folders, as in a clone. Their files that went are in no vector.
# A new file is in none of them. The function hashes no file.
data_file_changes <- function(path, version, recorded) {
  none <- character(0)
  if (!is.data.frame(recorded) || nrow(recorded) == 0) {
    return(list(changed = none, unsure = none, touched = none, absent = none))
  }
  folders <- script_folders(path, version)
  file <- data_file_paths(recorded$file, folders)
  info <- file.info(file, extra_cols = FALSE)
  size <- as.numeric(info$size)
  folder <- sub("/.*$", "", recorded$file)
  there <- folder %in% data_folders_there(recorded$file, is.na(size), folders)
  gone <- is.na(size)
  resized <- ifelse(gone, there, size != recorded$size)
  retimed <- which(
    !resized & size > 0 & floor(as.numeric(info$mtime)) != recorded$mtime
  )
  md5 <- recorded[["md5"]]
  known <- if (is.null(md5)) {
    rep(FALSE, length(retimed))
  } else {
    !is.na(md5[retimed])
  }
  known[known] <- vapply(file[retimed][known], can_read, logical(1))
  return(list(
    changed = recorded$file[resized],
    unsure = recorded$file[retimed[known]],
    touched = recorded$file[retimed[!known]],
    absent = unique(folder[!there])
  ))
}

# The names of the folders of the data files `file` that are on this computer, to decide
# about the files that went. `gone` is
# TRUE for each file that is not there, and `folders` holds the named paths. A folder with
# each of its files is there. A folder without some of them is there only when another of
# its files is no placeholder: not .gitkeep, and no file that git tracks. A clone has the
# files that git tracks, and not the data.
data_folders_there <- function(file, gone, folders) {
  folder <- sub("/.*$", "", file)
  holds <- function(nm) {
    own <- folder == nm
    if (!any(gone[own])) {
      return(TRUE)
    }
    rest <- sub("^[^/]*/", "", file[own & !gone])
    rest <- rest[basename(rest) != ".gitkeep"]
    return(
      length(rest) > 0 && !all(rest %in% git_tracked(folders[[nm]]))
    )
  }
  names <- unique(folder)
  return(names[vapply(names, holds, logical(1))])
}

# TRUE when R can read the first byte of the file `file`. FALSE without the permission,
# and for a file that another program locks, as Excel does on Windows.
can_read <- function(file) {
  return(tryCatch(
    {
      con <- file(file, open = "rb")
      on.exit(close(con), add = TRUE)
      readBin(con, "raw", 1)
      TRUE
    },
    warning = function(w) return(FALSE),
    error = function(e) return(FALSE)
  ))
}

# The files of `recorded`, manifest$data_files, with other content now, from the value
# `now` of data_file_changes(): its `changed`, and each file of `unsure` with another md5.
# It hashes the files of `unsure` only.
changed_data_files <- function(path, version, recorded, now) {
  folders <- script_folders(path, version)
  md5 <- hash_files(data_file_paths(now$unsure, folders))
  old <- recorded$md5[match(now$unsure, recorded$file)]
  other <- now$unsure[!is.na(md5) & md5 != old]
  return(recorded$file[recorded$file %in% c(now$changed, other)])
}

# The rows of results_pbn on the data files of the results file `file` of the version
# `version`: one FAIL for each file of changed_data_files(). `recorded` is
# manifest$data_files, and `now` the value of data_file_changes().
data_file_rows <- function(path, version, file, recorded, now) {
  found <- changed_data_files(path, version, recorded, now)
  return(project_row(
    "results_pbn",
    "FAIL",
    rep(file, length(found)),
    paste0(
      file,
      ": the data file ",
      found,
      " changed after the results of ",
      version,
      ": run ",
      version,
      "_run.R",
      recycle0 = TRUE
    )
  ))
}

# The rule data_file_times: one row for each results file of scenario_cases() with data
# files that have another time and the same size.
rule_data_file_times <- function(path, files) {
  cases <- scenario_cases(path, files)
  found <- lapply(seq_len(nrow(cases)), function(i) {
    version <- cases$version[i]
    folder <- paste0("results/", version, "/", cases$scenario[i])
    manifest <- results_manifest(file.path(path, folder))
    now <- data_file_changes(path, version, manifest[["data_files"]])
    found <- now$touched
    file <- paste0(folder, "/results.qs2")[length(found) > 0]
    others <- length(found) - 1
    rows <- project_row(
      "data_file_times",
      "WARN",
      file,
      paste0(
        file,
        ": the data file ",
        found[1],
        if (others > 0) paste(" and", others, "more") else "",
        " got another time after the results of ",
        version,
        ", with the same size: run ",
        version,
        "_run.R",
        recycle0 = TRUE
      )
    )
    return(list(rows = rows, absent = now$absent))
  })
  return(with_absent_folders("data_file_times", found))
}

# The rows of the rule `rule` from `found`, a list with `rows` and `absent` for each
# scenario folder, or one PASS row that names the folders of `absent` when the rule found
# nothing. Without an absent folder, no row, and checkit then gives the PASS of the
# registry.
with_absent_folders <- function(rule, found) {
  rows <- bind_rows(lapply(found, `[[`, "rows"))
  absent <- unique(unlist(lapply(found, `[[`, "absent")))
  if (nrow(rows) > 0 || length(absent) == 0) {
    return(rows)
  }
  return(project_row(
    rule,
    "PASS",
    "",
    paste0(
      results_registry()[[rule]]$pass_detail,
      " (absent: ",
      paste(absent, collapse = ", "),
      ")"
    )
  ))
}
