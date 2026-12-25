# The rules of pbn in check_all() on the run script, the functions folder and the
# layout. Each rule function has the shape of the argument `fn` of checkit::rule():
# fn(path, files) gives one row for each finding, with rule, status, path and detail. No
# row means PASS. `files` is the value of pbn_scope().

pbn_exports <- c(
  "add_analyses",
  "add_data",
  "check_all",
  "check_one_file",
  "cohort_data",
  "create_project",
  "expect_biased",
  "expect_recovers",
  "export_blocks",
  "folder",
  "freeze_version",
  "get_argset",
  "get_data",
  "get_expect",
  "import_blocks",
  "initialize_project",
  "keep_exclusions",
  "make_outputs",
  "new_version",
  "progress",
  "read_results",
  "real_data_is_fake",
  "rules",
  "run_plan",
  "save_results",
  "scenarios",
  "show_block",
  "show_blocks",
  "table1",
  "table1_styles",
  "to_one_file",
  "verify"
)

# The pbn exports that a project MAY define in its functions folder. The
# migration table of NEWS.md names the data function of a project
# get_data(scenario, sim), and a run script calls the export as
# pbn::get_data(), so the two never meet.
local_copy_allowed <- "get_data"

# The findings of the rule `rule` with the status `status`, one row for each element of
# `path`.
project_row <- function(rule, status, path, detail) {
  return(data.frame(
    rule = rep(rule, length(path)),
    status = rep(status, length(path)),
    path = path,
    detail = detail
  ))
}

bind_rows <- function(rows) {
  if (length(rows) == 0) {
    return(project_row(character(0), character(0), character(0), character(0)))
  }
  return(do.call(rbind, unname(rows)))
}

parse_or_null <- function(file, keep_source = FALSE) {
  return(tryCatch(
    parse(file, keep.source = keep_source),
    error = function(e) return(NULL)
  ))
}

rule_run_script_initialises <- function(path, files) {
  rule <- "run_script_initialises"
  out <- list()
  for (s in files$runs[substr(files$runs, 1, 4) %in% files$newest]) {
    version <- substr(s, 1, 4)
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

rule_version_items_complete <- function(path, files) {
  rule <- "version_items_complete"
  runs <- substr(files$runs, 1, 4)
  folders <- files$entries[grepl(functions_pattern, files$entries)]
  funs <- substr(folders[dir.exists(file.path(path, folders))], 1, 4)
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

rule_no_local_copy_of_pbn_function <- function(path, files) {
  rule <- "no_local_copy_of_pbn_function"
  exports <- setdiff(pbn_exports, local_copy_allowed)
  out <- list()
  sourced <- files$scripts[grepl("^v[0-9]{3}_functions/", files$scripts)]
  for (f in sourced) {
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

# The top-level names of the house layout, as regular expressions. The key
# ignore of pbn.yml MUST NOT name any of them.
layout_patterns <- function() {
  return(c(
    run_script_pattern,
    functions_pattern,
    one_file_pattern,
    frozen_pattern,
    "^results$",
    "^v[0-9]{3}_cache_gitexclude$",
    "^v[0-9]{3}_test$",
    "^v[0-9]{3}_check_functions\\.R$",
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
    "^guidelines$"
  ))
}

# The rule unknown_path: a finding for each path that the house layout does not name,
# at the top level, in results/ and in manuscript/.
rule_unknown_path <- function(path, files) {
  known <- c(layout_patterns(), paste0("^", docs_folder, "$"))
  entries <- files$entries
  top <- unique(sub("/.*$", "", entries[!is_root_tool_file(path, entries)]))
  matched <- vapply(
    top,
    function(t) return(any(vapply(known, grepl, logical(1), x = t))),
    logical(1)
  )
  unknown <- c(
    top[!matched],
    unknown_in_results(path, files),
    unknown_in_manuscript(path, entries)
  )
  return(project_row(
    "unknown_path",
    "WARN",
    unknown,
    paste0(unknown, ": the house layout does not name it", recycle0 = TRUE)
  ))
}

# Each entry of results/ that is no version, and each file directly in the folder
# results/vNNN/ of the newest version that the house layout does not name. The layout
# names the scenario folders, the run log run.md with its errors file, and the record
# scenarios.csv of scenarios().
unknown_in_results <- function(path, files) {
  entries <- files$entries
  own <- entries[dirname(entries) == paste0("results/", c(files$newest, "")[1])]
  own <- own[!dir.exists(file.path(path, own))]
  own <- own[
    !basename(own) %in% c("run.md", errors_file_name, scenario_record_name)
  ]
  other <- entries[dirname(entries) == "results"]
  return(c(other[!grepl("^results/v[0-9]{3}$", other)], own))
}

# Each folder of manuscript/ but built/ and manual/, such as the folder draft/ of an
# older layout, and each entry of manuscript/manual/ but a Word file, whose name
# draft_names of writeit checks.
unknown_in_manuscript <- function(path, entries) {
  is_dir <- dir.exists(file.path(path, entries))
  folder <- entries[dirname(entries) == "manuscript" & is_dir]
  word <- grepl("\\.docx$", entries, ignore.case = TRUE) & !is_dir
  manual <- entries[dirname(entries) == "manuscript/manual" & !word]
  return(c(
    folder[!folder %in% c("manuscript/built", "manuscript/manual")],
    manual
  ))
}
