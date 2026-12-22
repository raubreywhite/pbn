# The rule functions behind check_project(). The rules behind
# check_results() are in check_rules_results.R.
#
# A project rule returns one row per finding: rule, status, path, detail.
# A project rule with no finding returns zero rows. project_findings() then
# adds its PASS row.

pbn_exports <- c(
  "add_analyses",
  "add_data",
  "bin_counts",
  "block",
  "check_one_file",
  "check_project",
  "check_results",
  "cohort_data",
  "copy_outputs",
  "create_project",
  "end_unless_real",
  "expect_biased",
  "expect_recovers",
  "export_blocks",
  "figure",
  "folder",
  "freeze_version",
  "get_argset",
  "get_data",
  "import_blocks",
  "initialize_project",
  "keep_exclusions",
  "make_checklists",
  "make_figures",
  "make_outputs",
  "new_version",
  "panel_numbers",
  "plot_dag",
  "plot_path_model",
  "progress",
  "read_blocks",
  "read_results",
  "real_data_is_fake",
  "render_built",
  "render_run",
  "rules",
  "run_plan",
  "save_results",
  "scenarios",
  "show_block",
  "show_blocks",
  "stamp_fake",
  "table1",
  "table1_styles",
  "table_sheet",
  "to_one_file",
  "txt",
  "update_blocks",
  "verify"
)

# The exports that came after the set house_2026_11_17, each with the oldest
# set that knows it. The rule no_local_copy_of_pbn_function of an older set
# passes a function with such a name, as before.
new_exports <- c(
  bin_counts = "house_2026_12_03",
  block = "house_2026_11_26",
  copy_outputs = "house_2026_12_01",
  create_project = "house_2026_11_19",
  export_blocks = "house_2026_11_26",
  figure = "house_2026_12_03",
  freeze_version = "house_2026_11_19",
  import_blocks = "house_2026_11_26",
  make_checklists = "house_2026_11_26",
  make_figures = "house_2026_12_03",
  new_version = "house_2026_11_19",
  panel_numbers = "house_2026_12_01",
  plot_dag = "house_2026_12_02",
  plot_path_model = "house_2026_12_02",
  read_blocks = "house_2026_11_26",
  real_data_is_fake = "house_2026_12_01",
  render_built = "house_2026_12_02",
  rules = "house_2026_12_01",
  table1_styles = "house_2026_11_20",
  table_sheet = "house_2026_12_10",
  txt = "house_2026_11_26",
  update_blocks = "house_2026_11_26",
  verify = "house_2026_11_19"
)

# The pbn exports that the rule no_local_copy_of_pbn_function of the set
# `set` knows.
set_exports <- function(set) {
  newer <- names(new_exports)[!set_is_from(set, new_exports)]
  return(setdiff(pbn_exports, newer))
}

# The pbn exports that a project MAY define in its functions folder. The
# migration table of NEWS.md names the data function of a project
# get_data(scenario, sim), and a run script calls the export as
# pbn::get_data(), so the two never meet.
local_copy_allowed <- "get_data"

run_script_pattern <- "^v[0-9]{2}_run\\.R$"
functions_pattern <- "^v[0-9]{2}_functions$"
# vNN_<INITIALS>.docx, or vNN_<INITIALS>_<suffix>.docx with one word of lower-case
# letters and digits as the suffix, for a second file of the same version.
manual_pattern <- "^v[0-9]{2}_[A-Z]{2,4}[0-9]?(_[a-z0-9]+)?\\.docx$"

# project rules ---------------------------------------------------------------

project_row <- function(rule, status, path, detail) {
  return(data.frame(
    rule = rep(rule, length(path)),
    status = rep(status, length(path)),
    path = path,
    detail = detail
  ))
}

# The files and folders of an OS or an editor. No rule reads them.
dropping_files <- c(".DS_Store", ".Rhistory", ".RData")
dropping_folders <- c(".git", ".Rproj.user")

# Every file and folder that the rules read, as paths relative to `path`.
# When `path` is the top folder of a git repository, these are the files
# that git tracks or that git does not ignore, and their folders. Otherwise
# they are the files and folders on disk. The droppings are left out in both
# cases, and so is each folder of `ignore` with everything under it. A
# locked rule gives `ignore = character(0)`.
project_entries <- function(path, ignore = ignored_folders(path)) {
  out <- once_per_check("entries", path, all_entries)
  top <- sub("/.*$", "", out)
  return(out[!top %in% ignore])
}

# The entries of project_entries() before `ignore`.
all_entries <- function(path) {
  files <- git_files(path)
  if (is.null(files)) {
    out <- disk_entries(path)
  } else {
    out <- c(files, parent_folders(files))
  }
  parts <- strsplit(out, "/", fixed = TRUE)
  dropping <- vapply(
    parts,
    function(p) {
      name <- p[length(p)]
      return(
        any(p %in% dropping_folders) ||
          name %in% dropping_files ||
          startsWith(name, "~$")
      )
    },
    logical(1)
  )
  return(out[!dropping])
}

# The values that the rules of one call of project_findings() share, or NULL
# outside such a call.
check_values <- new.env(parent = emptyenv())
check_values$now <- NULL

# The value of `fn(path)`. Inside project_findings() it runs `fn` once for each
# `path` and keeps the value under `name`. The rules of house_2026_12_12 ask for
# the entries 106 times, and the entries need git, which starts slowly on
# Windows. No rule writes into the project, so the value stays right. Outside
# project_findings() it runs `fn` each time.
once_per_check <- function(name, path, fn) {
  if (is.null(check_values$now)) {
    return(fn(path))
  }
  key <- paste(name, path)
  if (!exists(key, envir = check_values$now, inherits = FALSE)) {
    assign(key, fn(path), envir = check_values$now)
  }
  return(get(key, envir = check_values$now, inherits = FALSE))
}

disk_entries <- function(path) {
  top <- list.files(path, all.files = TRUE, no.. = TRUE)
  top <- setdiff(top, dropping_folders)
  out <- top
  for (t in top[dir.exists(file.path(path, top))]) {
    inner <- list.files(
      file.path(path, t),
      all.files = TRUE,
      recursive = TRUE,
      include.dirs = TRUE,
      no.. = TRUE
    )
    out <- c(out, file.path(t, inner))
  }
  return(out)
}

# `git ls-files --cached --others --exclude-standard` in `path`, or NULL when
# `path` is not the top folder of a git repository. A tracked file that is
# deleted on disk is left out.
git_files <- function(path) {
  git <- Sys.which("git")
  if (!nzchar(git)) {
    return(NULL)
  }
  top <- suppressWarnings(system2(
    git,
    c("-C", shQuote(path), "rev-parse", "--show-toplevel"),
    stdout = TRUE,
    stderr = FALSE
  ))
  if (!is.null(attr(top, "status")) || length(top) != 1) {
    return(NULL)
  }
  if (!identical(normalizePath(top), normalizePath(path))) {
    return(NULL)
  }
  files <- system2(
    git,
    c(
      "-c",
      "core.quotepath=off",
      "-C",
      shQuote(path),
      "ls-files",
      "--cached",
      "--others",
      "--exclude-standard"
    ),
    stdout = TRUE,
    stderr = FALSE
  )
  if (!is.null(attr(files, "status"))) {
    stop("git ls-files failed in ", path, call. = FALSE)
  }
  files <- unique(files)
  return(files[file.exists(file.path(path, files))])
}

# Every folder above the files, as paths relative to the project folder.
parent_folders <- function(files) {
  out <- character(0)
  folders <- dirname(files)
  while (length(folders) > 0) {
    folders <- unique(folders[folders != "."])
    out <- c(out, folders)
    folders <- dirname(folders)
  }
  return(unique(out))
}

# The top-level entries of `entries`.
top_entries <- function(entries) {
  return(unique(sub("/.*$", "", entries)))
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

run_scripts <- function(path) {
  entries <- project_entries(path)
  return(entries[
    grepl(run_script_pattern, entries) & !dir.exists(file.path(path, entries))
  ])
}

functions_folders <- function(path) {
  entries <- project_entries(path)
  return(entries[
    grepl(functions_pattern, entries) & dir.exists(file.path(path, entries))
  ])
}

# The .R files in the vNN_functions/ folders, relative to `path`. This is the
# file pattern that org uses to choose the files it sources.
functions_files <- function(path) {
  entries <- project_entries(path)
  keep <- dirname(entries) %in%
    functions_folders(path) &
    grepl("\\.[rR]$", entries) &
    !dir.exists(file.path(path, entries))
  return(entries[keep])
}

parse_or_null <- function(file, keep_source = FALSE) {
  return(tryCatch(
    parse(file, keep.source = keep_source),
    error = function(e) return(NULL)
  ))
}

rule_lower_case_names <- function(path) {
  rule <- "lower_case_names"
  exempt <- c(
    "README.md",
    "CHANGELOG.md",
    "AGENTS.md",
    "CLAUDE.md",
    "LICENSE",
    "DESCRIPTION"
  )
  entries <- project_entries(path)
  entries <- entries[
    !(entries == "background" | startsWith(entries, "background/")) &
      !is_root_tool_file(path, entries)
  ]
  name <- basename(entries)
  is_dir <- dir.exists(file.path(path, entries))
  stem <- ifelse(is_dir, name, tools::file_path_sans_ext(name))
  # A draft of an agent in manuscript/draft/ has the names of a manual
  # manuscript, and stays outside the version counter.
  manual <- dirname(entries) %in%
    c("manuscript/manual", "manuscript/draft") &
    grepl(manual_pattern, name)
  bad <- grepl("[A-Z]", stem) & !name %in% exempt & !manual
  return(project_row(
    rule,
    "FAIL",
    entries[bad],
    paste0(entries[bad], ": the name has a capital letter", recycle0 = TRUE)
  ))
}

rule_run_script_initialises <- function(path) {
  rule <- "run_script_initialises"
  out <- list()
  for (s in newest_only(path, run_scripts(path))) {
    version <- substr(s, 1, 3)
    exprs <- parse_or_null(file.path(path, s))
    if (is.null(exprs)) {
      out[[s]] <- project_row(rule, "FAIL", s, paste0(s, ": R cannot parse it"))
      next
    }
    calls <- find_calls(exprs, function(cl) {
      return(identical(cl[[1]], quote(pbn::initialize_project)))
    })
    versions <- vapply(calls, init_version, character(1))
    unknown <- lapply(calls, init_unknown_args)
    # A call with an argument that initialize_project() does not have stops
    # in its `...`, so it does not count.
    versions <- versions[lengths(unknown) == 0]
    unknown <- unlist(unknown)
    if (!version %in% versions) {
      detail <- paste0(
        s,
        ": no call pbn::initialize_project(version = \"",
        version,
        "\")"
      )
      if (length(unknown) > 0) {
        detail <- paste0(
          detail,
          ". pbn::initialize_project() has no argument ",
          paste(unique(unknown), collapse = ", ")
        )
      }
      out[[s]] <- project_row(rule, "FAIL", s, detail)
    }
  }
  return(bind_rows(out))
}

# Every call in `x` for which `test` is TRUE. Only calls are walked, because
# a missing argument (as in x[, 1]) cannot be bound to a variable.
find_calls <- function(x, test) {
  out <- list()
  if (is.call(x) && test(x)) {
    out <- list(x)
  }
  if (is.call(x) || is.expression(x)) {
    parts <- as.list(x)
    for (i in seq_along(parts)) {
      if (is.call(parts[[i]])) {
        out <- c(out, find_calls(parts[[i]], test))
      }
    }
  }
  return(out)
}

# The version argument of one pbn::initialize_project() call, when it is one
# string, else NA.
init_version <- function(cl) {
  matched <- tryCatch(
    match.call(initialize_project, cl),
    error = function(e) return(NULL)
  )
  v <- if (is.null(matched)) NULL else matched$version
  if (is.character(v) && length(v) == 1) {
    return(v)
  }
  return(NA_character_)
}

# The names of the arguments of one pbn::initialize_project() call that the
# function does not have.
init_unknown_args <- function(cl) {
  given <- names(as.list(cl))[-1]
  given <- given[!is.na(given) & nzchar(given)]
  return(setdiff(given, names(formals(initialize_project))))
}

rule_version_items_complete <- function(path) {
  rule <- "version_items_complete"
  runs <- substr(run_scripts(path), 1, 3)
  funs <- substr(functions_folders(path), 1, 3)
  no_funs <- setdiff(runs, funs)
  no_run <- setdiff(funs, runs)
  return(rbind(
    project_row(
      rule,
      "FAIL",
      paste0(no_funs, "_run.R", recycle0 = TRUE),
      paste0(
        no_funs,
        "_run.R: there is no ",
        no_funs,
        "_functions/",
        recycle0 = TRUE
      )
    ),
    project_row(
      rule,
      "FAIL",
      paste0(no_run, "_functions", recycle0 = TRUE),
      paste0(
        no_run,
        "_functions/: there is no ",
        no_run,
        "_run.R",
        recycle0 = TRUE
      )
    )
  ))
}

rule_results_contract <- function(path) {
  rule <- "results_contract"
  entries <- newest_only(path, project_entries(path, ignore = character(0)))
  is_file <- !dir.exists(file.path(path, entries))
  files <- entries[
    grepl(
      "^v[0-9]{2}_results/[^/]+/(sim_[0-9]{4}/)?results\\.qs2$",
      entries
    ) &
      is_file
  ]
  files <- union(files, sim_files_on_disk(path, entries))
  old_place <- entries[
    grepl("^v[0-9]{2}_results/results\\.qs2$", entries) & is_file
  ]
  out <- list(project_row(
    rule,
    "FAIL",
    old_place,
    paste0(
      old_place,
      ": a results file in the old place. pbn writes ",
      "vNN_results/<scenario>/results.qs2",
      recycle0 = TRUE
    )
  ))
  for (f in files) {
    x <- tryCatch(qs2::qs_read(file.path(path, f)), error = function(e) {
      return(e)
    })
    if (inherits(x, "error")) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(f, ": qs2 cannot read it")
      )
      next
    }
    found <- check_results(x)
    failed <- found[found$status == "FAIL", , drop = FALSE]
    problems <- paste(failed$rule, failed$detail, sep = ": ", recycle0 = TRUE)
    # results_gitexclude.qs2 MAY hold data for each person. It MUST hold the
    # kinds that the manifest names, and nothing else. git ignores it, so it
    # is read from the disk. The same holds for sim_<kkkk>_gitexclude.qs2.
    private <- private_file_of(file.path(path, f))
    problems <- c(problems, read_gitexclude(x, private, basename(f))$problem)
    if (length(problems) > 0) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(f, ": ", paste(problems, collapse = "; "))
      )
    }
  }
  return(bind_rows(out))
}

# The results file of each simulation, sims_gitexclude/sim_<kkkk>.qs2, in
# each scenario folder of vNN_results/ in `entries`, relative to `path`.
# git ignores these files, so they are read from the disk. A clone of the
# repository has none.
sim_files_on_disk <- function(path, entries) {
  inside <- entries[grepl("^v[0-9]{2}_results/[^/]+/", entries)]
  folders <- unique(sub("^(v[0-9]{2}_results/[^/]+)/.*$", "\\1", inside))
  out <- character(0)
  for (folder in folders) {
    found <- list.files(
      file.path(path, folder, sims_folder),
      pattern = "^sim_[0-9]{4}\\.qs2$"
    )
    out <- c(out, file.path(folder, sims_folder, found))
  }
  return(out)
}

rule_gitexclude_not_tracked <- function(path) {
  rule <- "gitexclude_not_tracked"
  git <- git_binary()
  if (!nzchar(git)) {
    return(project_row(
      rule,
      "PASS",
      "",
      "git is not installed, so nothing to check"
    ))
  }
  if (!in_git_repository(git, path)) {
    return(project_row(
      rule,
      "PASS",
      "",
      "the project is not a git repository, so nothing to check"
    ))
  }
  files <- system2(
    git,
    c("-c", "core.quotepath=off", "-C", shQuote(path), "ls-files"),
    stdout = TRUE,
    stderr = FALSE
  )
  if (!is.null(attr(files, "status"))) {
    stop("git ls-files failed in ", path, call. = FALSE)
  }
  bad <- files[grepl("gitexclude", files, fixed = TRUE)]
  return(project_row(
    rule,
    "FAIL",
    bad,
    paste0(
      bad,
      ": git tracks it, and a path with gitexclude in its name holds data ",
      "for each person",
      recycle0 = TRUE
    )
  ))
}

rule_manual_manuscript_names <- function(path) {
  return(docx_name_rows(path, "manual_manuscript_names", "manuscript/manual"))
}

# The findings of the rule `rule` on each file and folder directly in the
# folder `folder` of `path` whose name does not match manual_pattern. The
# rule manual_manuscript_names uses it.
docx_name_rows <- function(path, rule, folder) {
  entries <- project_entries(path)
  found <- basename(entries[dirname(entries) == folder])
  bad <- found[!grepl(manual_pattern, found)]
  where <- file.path(folder, bad)
  return(project_row(
    rule,
    "FAIL",
    where,
    paste0(
      where,
      ": the name must be vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx",
      recycle0 = TRUE
    )
  ))
}

rule_no_local_copy_of_pbn_function <- function(
  path,
  set = "house_2026_11_17"
) {
  rule <- "no_local_copy_of_pbn_function"
  exports <- setdiff(set_exports(set), local_copy_allowed)
  out <- list()
  for (f in newest_only(path, functions_files(path))) {
    exprs <- parse_or_null(file.path(path, f))
    if (is.null(exprs)) {
      out[[f]] <- project_row(rule, "FAIL", f, paste0(f, ": R cannot parse it"))
      next
    }
    defined <- character(0)
    for (e in as.list(exprs)) {
      if (
        is_function_assignment(e) &&
          as.character(e[[2]]) %in% exports
      ) {
        defined <- c(defined, as.character(e[[2]]))
      }
    }
    if (length(defined) > 0) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(
          f,
          ": defines ",
          paste(defined, collapse = ", "),
          ", a pbn export"
        )
      )
    }
  }
  return(bind_rows(out))
}

is_function_assignment <- function(e) {
  if (!is.call(e) || length(e) != 3 || !is.symbol(e[[1]])) {
    return(FALSE)
  }
  if (!as.character(e[[1]]) %in% c("<-", "=", "<<-") || !is.symbol(e[[2]])) {
    return(FALSE)
  }
  value <- e[[3]]
  return(is.call(value) && identical(value[[1]], as.name("function")))
}

# The rule loc_per_file: no .R file has more than `limit` code lines. The
# limit comes from the rules of the project, see read_rules().
rule_loc_per_file <- function(path, limit) {
  return(loc_findings(path, code_files(path), limit))
}

# The findings of loc_per_file for the .R files `files`, relative to `path`:
# a FAIL for each file with more than `limit` code lines, as
# org::loc_per_file() counts them, and for each file that R cannot parse.
# check_project() gives it code_files(), and initialize_project() the files
# that org sources, see stop_on_long_files().
loc_findings <- function(path, files, limit) {
  rule <- "loc_per_file"
  out <- list()
  for (f in files) {
    n <- tryCatch(
      org::loc_per_file(file.path(path, f)),
      error = function(e) return(NA_integer_)
    )
    if (is.na(n)) {
      out[[f]] <- project_row(rule, "FAIL", f, paste0(f, ": R cannot parse it"))
    } else if (n > limit) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(f, ": ", n, " code lines, more than ", limit)
      )
    }
  }
  return(bind_rows(out))
}

# The rule cyclomatic_complexity: each function that a top-level assignment
# of an .R file defines, also a function in a list of a top-level
# assignment, scores at most `limit`. The limit comes from the rules of the
# project, see read_rules(). The house limit 15 is the one of lintr's
# cyclocomp_linter(15) in the gate of the packages. It reads the files of
# loc_per_file. It parses each file and evaluates nothing. A function inside
# another function counts toward that function, as in cyclocomp. A file that
# R cannot parse fails loc_per_file, so this rule skips it.
rule_cyclomatic_complexity <- function(path, limit) {
  rule <- "cyclomatic_complexity"
  files <- code_files(path)
  out <- list()
  for (f in sort(files, method = "radix")) {
    scores <- function_scores(file.path(path, f))
    scores <- sort(scores[scores > limit], decreasing = TRUE)
    if (length(scores) > 0) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        rep(f, length(scores)),
        paste0(
          f,
          ": ",
          names(scores),
          " scores ",
          scores,
          " (limit ",
          limit,
          ")"
        )
      )
    }
  }
  return(bind_rows(out))
}

# The cyclomatic complexity of each function of the file `file`, named by
# the function: each top-level assignment of a function, and each function
# in a list() of a top-level assignment, named <list>$<element>. cyclocomp
# scores the parsed expression, as lintr's cyclocomp_linter() does, so no
# code of the file runs. Empty for a file that R cannot parse.
function_scores <- function(file) {
  exprs <- parse_or_null(file)
  out <- integer(0)
  for (i in seq_along(exprs)) {
    e <- exprs[[i]]
    if (is_function_assignment(e)) {
      out[[as.character(e[[2]])]] <- cyclocomp::cyclocomp(exprs[i])
    } else if (is_list_assignment(e)) {
      out <- c(out, list_scores(e))
    }
  }
  return(out)
}

# The cyclomatic complexity of each function in the list() that `e`
# assigns, named <list>$<element>.
list_scores <- function(e) {
  parts <- as.list(e[[3]])[-1]
  out <- integer(0)
  for (k in which(nzchar(names(parts)))) {
    value <- parts[[k]]
    if (is.call(value) && identical(value[[1]], as.name("function"))) {
      name <- paste0(as.character(e[[2]]), "$", names(parts)[k])
      out[[name]] <- cyclocomp::cyclocomp(as.expression(list(value)))
    }
  }
  return(out)
}

# TRUE when `e` assigns a call of list() with named arguments to a name.
is_list_assignment <- function(e) {
  if (!is.call(e) || length(e) != 3 || !is.symbol(e[[1]])) {
    return(FALSE)
  }
  if (!as.character(e[[1]]) %in% c("<-", "=", "<<-") || !is.symbol(e[[2]])) {
    return(FALSE)
  }
  value <- e[[3]]
  return(
    is.call(value) &&
      identical(value[[1]], as.name("list")) &&
      !is.null(names(value))
  )
}

rule_no_environment_variables <- function(path) {
  rule <- "no_environment_variables"
  files <- newest_only(path, c(run_scripts(path), functions_files(path)))
  out <- list()
  for (f in files) {
    exprs <- parse_or_null(file.path(path, f), keep_source = TRUE)
    if (is.null(exprs)) {
      out[[f]] <- project_row(rule, "FAIL", f, paste0(f, ": R cannot parse it"))
      next
    }
    tokens <- utils::getParseData(exprs)
    hits <- tokens[
      tokens$token %in%
        c("SYMBOL_FUNCTION_CALL", "SYMBOL") &
        tokens$text %in% c("Sys.getenv", "Sys.setenv"),
      ,
      drop = FALSE
    ]
    if (nrow(hits) > 0) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(
          f,
          ": ",
          paste0(hits$text, " on line ", hits$line1, collapse = ", ")
        )
      )
    }
  }
  return(bind_rows(out))
}

# The top-level names of the house layout of the set `set`, as regular
# expressions. The set house_2026_11_19 and the newer sets name
# vNN_frozen.md5 too. The set house_2026_11_26 and the newer sets name the
# folder guidelines/ too. The key ignore of the pbn.yml of a project of the
# set `set` MUST NOT name any of them.
layout_patterns <- function(set = utils::tail(house_sets(), 1)) {
  return(c(
    run_script_pattern,
    functions_pattern,
    one_file_pattern,
    "^v[0-9]{2}_results$",
    "^v[0-9]{2}_cache_gitexclude$",
    "^v[0-9]{2}_test$",
    "^check_project\\.R$",
    "^v[0-9]{2}_check_functions\\.R$",
    "^manuscript$",
    "^background$",
    "^adhoc$",
    "^data_describe$",
    "^README\\.md$",
    "^CHANGELOG\\.md$",
    "^AGENTS\\.md$",
    "^\\.gitignore$",
    "^\\.git$",
    "^pbn\\.yml$",
    if (set_is_from(set, "house_2026_11_19")) frozen_pattern,
    if (set_is_from(set, "house_2026_11_26")) "^guidelines$"
  ))
}

# The rule unknown_path. The set house_2026_11_19 and the newer sets name
# vNN_frozen.md5 too, the file of freeze_version().
rule_unknown_path <- function(path, set = "house_2026_11_17") {
  known <- layout_patterns(set)
  entries <- project_entries(path)
  top <- top_entries(entries[!is_root_tool_file(path, entries)])
  matched <- vapply(
    top,
    function(t) return(any(vapply(known, grepl, logical(1), x = t))),
    logical(1)
  )
  unknown <- c(top[!matched], unknown_in_results(path, entries))
  return(project_row(
    "unknown_path",
    "WARN",
    unknown,
    paste0(unknown, ": the house layout does not name it", recycle0 = TRUE)
  ))
}

# The files of `entries` directly in the folder vNN_results/ of the newest
# version, see newest_only(), that the house layout does not name. It names
# the scenario folders, and the run log run.md with its PDF run.pdf and its
# errors file, and the record scenarios.csv of scenarios(). results_contract fails an old results.qs2 there.
unknown_in_results <- function(path, entries) {
  inside <- entries[grepl("^v[0-9]{2}_results/[^/]+$", entries)]
  files <- newest_only(path, inside[!dir.exists(file.path(path, inside))])
  return(files[
    !basename(files) %in%
      c(
        "run.md",
        "run.pdf",
        errors_file_name,
        scenario_record_name,
        "results.qs2"
      )
  ])
}

bind_rows <- function(rows) {
  if (length(rows) == 0) {
    return(project_row(character(0), character(0), character(0), character(0)))
  }
  return(do.call(rbind, unname(rows)))
}
