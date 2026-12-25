# The files that each rule of check_all() reads: pbn_scope(), and the versions of a
# project. checkit gives the list to each rule as its argument `files`.

# The folder of the old versions. No rule reads it, and pbn.yml cannot change that.
archive_folder <- "archive"

run_script_pattern <- "^v[0-9]{3}_run\\.R$"
functions_pattern <- "^v[0-9]{3}_functions$"

# The file of to_one_file() at the top level of a project.
one_file_pattern <- "^v[0-9]{3}_one_file\\.R$"

# The manifest of freeze_version() at the top level of a project.
frozen_pattern <- "^v[0-9]{3}\\.frozen\\.md5$"

# The .R files of a manuscript, such as manuscript/blocks.R.
manuscript_code_pattern <- "^manuscript/[^/]+\\.[rR]$"

# vNNN_mKK_<INITIALS>.docx, or vNNN_mKK_<INITIALS>_si.docx: the edit of the draft
# vNNN_mKK. The parameter manual_pattern of draft_names in the rule set is the same.
manual_pattern <- "^v[0-9]{3}_m[0-9]{2}_[A-Z]{2,4}[0-9]?(_si)?\\.docx$"

# The files and folders with a capital letter in their name that lower_case_names
# passes at each depth.
exempt_names <- c(
  "README.md",
  "CHANGELOG.md",
  "AGENTS.md",
  "CLAUDE.md",
  "LICENSE",
  "DESCRIPTION"
)

# The scope of check_all(), the list `files` of checkit::rule(). `entries` are those of
# checkit::default_scope(), without archive_folder, the folders `ignore` and the files of docs/.
# - `code` holds each .R file of the newest version, but not its file of
#   to_one_file(), and the .R files directly in manuscript/.
# - `scripts` holds the run script, the .R files directly in the functions folder,
#   which org sources, and those of manuscript/.
# - `runs`, `versions` and `newest` are the run scripts, the versions and the newest
#   version. `newest` is character(0) without a version.
pbn_scope <- function(path, ignore = character(0)) {
  scope <- checkit::default_scope(path, c(ignore, archive_folder))
  entries <- setdiff(scope$entries, file.path(docs_folder, docs_files))
  scope$entries <- entries
  is_dir <- dir.exists(file.path(path, entries))
  versions <- versions_of(path, entries)
  newest <- utils::tail(versions, 1)
  is_code <- grepl("\\.[rR]$", entries) & !is_dir
  paper <- entries[is_code & grepl(manuscript_code_pattern, entries)]
  own <- is_code &
    startsWith(entries, paste0(c(newest, "none")[1], "_")) &
    !grepl(one_file_pattern, entries)
  sourced <- dirname(entries) == paste0(c(newest, "none")[1], "_functions") |
    grepl(run_script_pattern, entries)
  exempt <- basename(entries) %in%
    exempt_names |
    entries == "background" |
    startsWith(entries, "background/") |
    is_root_tool_file(path, entries) |
    is_manual_file(path, entries)
  scope$code <- c(entries[own], paper)
  scope$scripts <- c(entries[own & sourced], paper)
  scope$scripts_sorted <- sort(scope$scripts, method = "radix")
  scope$exempt_paths <- entries[exempt]
  scope$changelog_code <- paste0(
    "^v[0-9]{3}_run\\.R$|^v[0-9]{3}_functions/|",
    manuscript_code_pattern
  )
  scope$frozen <- c(
    version_manifests(path, versions, entries),
    Filter(function(x) return(grepl("/", x$manifest)), scope$frozen)
  )
  scope$runs <- entries[grepl(run_script_pattern, entries) & !is_dir]
  scope$versions <- versions
  scope$newest <- newest
  return(scope)
}

# The files and folders of the project in `path`, relative to it, without archive_folder.
project_entries <- function(path) {
  return(checkit::default_scope(path, archive_folder)$entries)
}

# The versions of the project in `path`: each vNNN of a vNNN_run.R or a
# vNNN_functions/ at the top level, sorted.
versions_of <- function(path, entries) {
  is_dir <- dir.exists(file.path(path, entries))
  found <- entries[
    (grepl(run_script_pattern, entries) & !is_dir) |
      (grepl(functions_pattern, entries) & is_dir)
  ]
  return(sort(unique(substr(found, 1, 4)), method = "radix"))
}

project_versions <- function(path) {
  return(versions_of(path, project_entries(path)))
}

# The newest version of project_versions(), or character(0) without a version.
newest_version <- function(path) {
  return(utils::tail(project_versions(path), 1))
}

# The manifests of freeze_version() for frozen_versions_unchanged. Each covers the
# run script and the functions folder of its version. Each version but the newest
# needs one. The newest one and one without a version count when they are there.
version_manifests <- function(path, versions, entries) {
  there <- substr(entries[grepl(frozen_pattern, entries)], 1, 4)
  newest <- utils::tail(versions, 1)
  return(lapply(sort(union(versions, there), method = "radix"), function(v) {
    file <- frozen_file(v)
    return(list(
      manifest = file,
      covers = version_code(path, v),
      missing_detail = if (v %in% setdiff(versions, newest)) {
        paste0(
          file,
          ": missing, and ",
          v,
          " is older than the newest version ",
          newest
        )
      }
    ))
  }))
}

# The manifest of freeze_version() of the version `version`.
frozen_file <- function(version) {
  return(paste0(version, ".frozen.md5"))
}

# The run script of the version `version` and each file under its functions folder
# on the disk now, hidden files too, relative to `path`.
version_code <- function(path, version) {
  folder <- paste0(version, "_functions")
  inner <- list.files(
    file.path(path, folder),
    recursive = TRUE,
    all.files = TRUE,
    no.. = TRUE
  )
  run <- paste0(version, "_run.R")
  return(c(
    run[file.exists(file.path(path, run))],
    file.path(folder, inner, fsep = "/")
  ))
}

# A dotfile or an RStudio project file at the top level. The house layout
# allows these, whatever their name.
is_root_tool_file <- function(path, entries) {
  return(
    !grepl("/", entries, fixed = TRUE) &
      (startsWith(entries, ".") | grepl("\\.Rproj$", entries)) &
      !dir.exists(file.path(path, entries))
  )
}

# TRUE for each file manuscript/manual/vNNN_mKK_<INITIALS>.docx of `entries`.
is_manual_file <- function(path, entries) {
  return(
    dirname(entries) == "manuscript/manual" &
      grepl(manual_pattern, basename(entries)) &
      !dir.exists(file.path(path, entries))
  )
}

# The files of an OS, an editor or Word that no rule reads.
is_dropping <- function(files) {
  name <- sub("^.*/", "", files)
  return(
    name %in% c(".DS_Store", ".Rhistory", ".RData") | startsWith(name, "~$")
  )
}

# The scenario folders results/<version>/<scenario>/ on the disk, by name in the C
# locale. git ignores the results of fake data, so the rules read the disk.
scenario_folders <- function(path, version) {
  folder <- file.path(path, "results", version)
  found <- list.files(folder, all.files = TRUE, no.. = TRUE)
  found <- found[dir.exists(file.path(folder, found)) & found != ".Rproj.user"]
  return(sort(found, method = "radix"))
}

# The files `name` directly in each scenario folder of the newest
# version, relative to `path`.
newest_scenario_files <- function(path, files, name) {
  if (length(files$newest) == 0) {
    return(character(0))
  }
  found <- file.path(
    "results",
    files$newest,
    scenario_folders(path, files$newest),
    name,
    fsep = "/"
  )
  full <- file.path(path, found)
  return(found[file.exists(full) & !dir.exists(full)])
}

# Each file on the disk at any depth in a folder results/vNNN/<scenario>/output/, for
# the versions `versions`, relative to `path`.
output_files <- function(path, versions) {
  out <- lapply(versions, function(v) {
    folders <- file.path(
      "results",
      v,
      scenario_folders(path, v),
      "output",
      fsep = "/"
    )
    return(unlist(lapply(folders, function(f) {
      inner <- list.files(
        file.path(path, f),
        recursive = TRUE,
        all.files = TRUE,
        no.. = TRUE
      )
      return(file.path(f, inner, fsep = "/"))
    })))
  })
  out <- as.character(unlist(out))
  return(out[!is_dropping(out)])
}
