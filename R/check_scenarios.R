# The rules of writeit for the scenario folders of pbn. A rule of writeit reads one
# results folder of a version, and pbn has results/vNNN/<scenario>/. The rule set of
# pbn writes {scenario} in the paths, and with_scenarios() gives each rule its folders.

# The rules that read each scenario folder of the newest version. Each other rule
# reads the scenario of the manuscript, see manuscript_source().
each_scenario_rules <- c(
  "results_contract",
  "results_current",
  "check_blocks",
  "drawings_current"
)

# The rules that need a results.qs2 in each scenario folder.
needs_results <- c("results_contract", "results_current", "results_pbn")

# The parameters of the rules of writeit that pbn decides: the paths of the results, the
# blocks, the output and the drafts, the patterns that choose a version, and blocks_only.
# Another value in pbn.yml could hide a scenario folder from a rule.
decided_params <- c(
  "versions",
  "version_pattern",
  "analysis_pattern",
  "results",
  "results_file",
  "blocks_file",
  "formatters_file",
  "blocks_values",
  "real_values",
  "blocks_only",
  "output",
  "outputs",
  "match_order",
  "drafts",
  "draft",
  "draft_pattern"
)

# The registry `rules` of writeit, where a rule with {scenario} in a parameter runs
# with the name of a scenario folder in its place, and where pbn.yml cannot set a
# parameter of decided_params.
with_scenarios <- function(rules) {
  for (name in names(rules)) {
    rules[[name]]$fn <- scenario_rule(name, rules[[name]]$fn)
    rules[[name]]$check_params <- decided_check(rules[[name]]$check_params)
  }
  return(rules)
}

# The check of a parameter that pbn.yml sets, for checkit::rule(): it stops on one of
# decided_params, and gives each other one to `check`, the check of writeit or NULL.
decided_check <- function(check) {
  force(check)
  return(function(entry, name, config) {
    decided <- intersect(names(entry), decided_params)
    if (length(decided) > 0) {
      stop(
        config,
        ": rules: ",
        name,
        ": pbn decides ",
        decided[1],
        " itself. Remove it from ",
        config,
        ".",
        call. = FALSE
      )
    }
    return(if (is.null(check)) entry else check(entry, name, config))
  })
}

# The function `fn` of the rule `name` of writeit, for with_scenarios().
scenario_rule <- function(name, fn) {
  force(name)
  force(fn)
  return(function(path, files, ...) {
    args <- list(...)
    if (!any(grepl("{scenario}", unlist(args), fixed = TRUE))) {
      return(fn(path, files, ...))
    }
    if (name %in% each_scenario_rules) {
      return(each_scenario_rows(name, fn, path, files, args))
    }
    source <- manuscript_source(path, files)
    if (name == "blocks_list") {
      # Any blocks.qs2 needs blocks.R, whatever its scenario.
      has <- basename(dirname(newest_scenario_files(
        path,
        files,
        blocks_qs2_file
      )))
      source$scenario <- c(has, source$scenario)[1]
    }
    # git ignores the output of fake data, and the citations need it.
    files$entries <- union(
      files$entries,
      output_files(path, unique(c(files$newest, source$version)))
    )
    args <- scenario_args(
      args,
      source$scenario,
      is_imported(path, source$version, source$scenario)
    )
    if (name == "display_numbering" && length(source$version) == 1) {
      output <- file.path("results", source$version, source$scenario, "output")
      if (!dir.exists(file.path(path, output))) {
        # Blocks without a figure or a table have no output, and nor has a fake scenario
        # that make_outputs() does not draw. drawings_current finds a lost output. A draft
        # or a Word file still needs the folder.
        args$blocks_values <- ""
      }
    }
    return(do.call(fn, c(list(path, files), args)))
  })
}

# The parameters `args` with the scenario `scenario`. `blocks_only` TRUE is for the
# imported real blocks, which have no results file.
scenario_args <- function(args, scenario, blocks_only) {
  fill <- function(x) {
    if (is.list(x)) {
      return(lapply(x, fill))
    }
    if (is.character(x)) {
      x[] <- gsub("{scenario}", scenario, x, fixed = TRUE)
    }
    return(x)
  }
  args <- lapply(args, fill)
  if ("blocks_only" %in% names(args)) {
    args$blocks_only <- blocks_only
  }
  return(args)
}

# TRUE when results/<version>/<scenario>/ holds the blocks that import_blocks()
# writes: the folder real/ of a one-file version, with blocks.qs2 and without
# results.qs2. In each other case real/ is an ordinary scenario.
is_imported <- function(path, version, scenario) {
  if (length(version) != 1 || scenario != "real") {
    return(FALSE)
  }
  folder <- file.path(path, "results", version, scenario)
  return(
    is_one_file_version(version, path) &&
      file.exists(file.path(folder, blocks_qs2_file)) &&
      !file.exists(file.path(folder, "results.qs2"))
  )
}

# The newest draft manuscript/built/vNNN_mKK of the project in `path`, or of its
# version `version`, relative to `path`. character(0) without one.
newest_draft <- function(path, version = "v[0-9]{3}") {
  folder <- file.path(path, "manuscript/built")
  found <- list.files(folder, pattern = paste0("^", version, "_m[0-9]{2}$"))
  found <- found[dir.exists(file.path(folder, found))]
  newest <- utils::tail(sort(found, method = "radix"), 1)
  return(paste0("manuscript/built/", newest, recycle0 = TRUE))
}

# The scenario folder that the manuscript reads, a list:
# - `draft`: the newest draft, or character(0).
# - `version`: the version of that draft, or else the newest version.
# - `scenario`: the folder of the values that writeit::render_built() recorded. Without
#   a record it is real/, or else fake/ of a one-file version, or else the first
#   folder that is there.
manuscript_source <- function(path, files) {
  draft <- newest_draft(path)
  version <- if (length(draft) == 1) {
    substr(basename(draft), 1, 4)
  } else {
    files$newest
  }
  scenario <- character(0)
  if (length(draft) == 1) {
    values <- writeit::read_rendered(file.path(path, draft))$values
    pattern <- "^results/v[0-9]{3}/([^/]+)/blocks\\.qs2$"
    if (length(values) == 1 && grepl(pattern, values)) {
      scenario <- sub(pattern, "\\1", values)
    }
  }
  there <- if (length(version) == 1) scenario_folders(path, version)
  usual <- intersect(c("real", "fake"), there)
  return(list(
    draft = draft,
    version = version,
    scenario = c(scenario, usual, there, "real")[1]
  ))
}

# The scenario folders that the rules of results, blocks and drawings read, as a
# data.frame with one row for each:
# - `version` and `scenario`: the folder results/<version>/<scenario>/.
# - `draft`: whether the newest draft reads it.
# - `imported`: the value of is_imported().
# - `logged`: whether it is real/ and the run log names a run on real data.
# - `why`: what needs the folder, for the detail of an absent file.
# The rows are the folders of the newest version, the folder of the newest draft, and
# real/ when the run log names a run on real data.
scenario_cases <- function(path, files) {
  newest <- files$newest
  folders <- if (length(newest) == 1) scenario_folders(path, newest)
  out <- data.frame(
    version = rep(newest, length(folders)),
    scenario = as.character(folders),
    why = rep("each scenario folder needs it", length(folders))
  )
  source <- manuscript_source(path, files)
  if (length(source$draft) == 1) {
    out <- rbind(
      out,
      data.frame(
        version = source$version,
        scenario = source$scenario,
        why = paste("the draft", source$draft, "needs it")
      )
    )
  }
  logged <- length(newest) == 1 && log_names_real(path, newest)
  if (logged) {
    out <- rbind(
      out,
      data.frame(
        version = newest,
        scenario = "real",
        why = paste0("results/", newest, "/run.md names a run on real data")
      )
    )
  }
  out <- out[!duplicated(out[c("version", "scenario")]), , drop = FALSE]
  out$draft <- length(source$draft) == 1 &
    out$version %in% source$version &
    out$scenario %in% source$scenario
  out$logged <- logged & out$version %in% newest & out$scenario == "real"
  out$imported <- vapply(
    seq_len(nrow(out)),
    function(i) return(is_imported(path, out$version[i], out$scenario[i])),
    logical(1)
  )
  return(out)
}

# TRUE when the run log of the version `version` names a run on real data: a run with
# the scenario real, and not on fake real data. It reads the section Run, which is the
# last run, and each line of the section History.
log_names_real <- function(path, version) {
  file <- file.path(path, "results", version, "run.md")
  if (!file.exists(file)) {
    return(FALSE)
  }
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  start <- "- Scenarios of this run: "
  last <- lines[startsWith(lines, start)]
  words <- function(x) {
    return(unlist(strsplit(sub("\\.$", "", x), ", | and ")))
  }
  fake <- any(startsWith(lines, "- The scenario `real` ran on fake real data"))
  if (!fake && "real" %in% words(substring(last, nchar(start) + 1))) {
    return(TRUE)
  }
  runs <- read_history(file)
  runs <- runs[!grepl("fake real data", runs$Result, fixed = TRUE), ]
  every <- grepl("^[0-9]+$", runs$Scenarios)
  if ("real" %in% words(runs$Scenarios[!every])) {
    return(TRUE)
  }
  # A number stands for each scenario of CFG$scenarios, which scenarios.csv holds.
  record <- file.path(dirname(file), scenario_record_name)
  return(
    any(every) &&
      file.exists(record) &&
      "real" %in% read_scenario_record(record)$scenario
  )
}

# The rows of the rule `name` of writeit with the function `fn` and the parameters
# `args`, over scenario_cases(). No row means PASS in each folder.
each_scenario_rows <- function(name, fn, path, files, args) {
  cases <- scenario_cases(path, files)
  if (nrow(cases) == 0) {
    return(no_scenario_row(name, files$newest))
  }
  rows <- lapply(seq_len(nrow(cases)), function(i) {
    case <- cases[i, ]
    absent <- absent_file_rows(name, path, case)
    if (nrow(absent) > 0) {
      return(absent)
    }
    if (name == "drawings_current" && !is_drawn(path, case)) {
      return(NULL)
    }
    own <- scenario_args(args, case$scenario, case$imported)
    own$version_pattern <- paste0("^(", case$version, ")$")
    if (case$imported && "results" %in% names(own)) {
      # The absent file is results.qs2, and there are no simulations. `[[` does not take
      # the start of a name, such as results of results_file.
      own[["results"]] <- own[["results"]][1]
    }
    if (!case$draft) {
      # The draft needs the files of its own scenario only.
      own$drafts <- character(0)
    }
    return(do.call(fn, c(list(path, files), own)))
  })
  rows <- Filter(Negate(is.null), rows)
  if (length(rows) == 0) {
    return(project_row(name, "SKIP", "", "no scenario folder has output"))
  }
  return(unique(bind_rows(rows)))
}

# The one SKIP row of the rule `rule` before the first run.
no_scenario_row <- function(rule, version) {
  return(project_row(
    rule,
    "SKIP",
    "",
    if (length(version) == 1) {
      paste0("there is no folder results/", version, "/<scenario>/ yet")
    } else {
      "there is no version vNNN"
    }
  ))
}

# The FAIL row of the rule `rule` when a file that it needs in the folder of `case`,
# one row of scenario_cases(), is absent. The rules of needs_results need the results,
# see results_fault(). check_blocks needs the blocks.qs2 of a folder with results, and
# leaves an absent results.qs2 to the other rules.
absent_file_rows <- function(rule, path, case) {
  folder <- paste0("results/", case$version, "/", case$scenario, "/")
  has <- function(name) return(file.exists(file.path(path, folder, name)))
  file <- paste0(folder, if (case$imported) blocks_qs2_file else "results.qs2")
  why <- NULL
  if (rule %in% needs_results) {
    why <- results_fault(path, case, has("results.qs2"))
  } else if (rule == "check_blocks") {
    if (has("results.qs2") && !has(blocks_qs2_file)) {
      file <- paste0(folder, blocks_qs2_file)
      why <- "there is no such file, and each scenario folder with results needs it"
    }
  }
  return(project_row(
    rule,
    "FAIL",
    file[length(why) > 0],
    paste0(file, ": ", why, recycle0 = TRUE)
  ))
}

# Why the results of `case` count as absent, or NULL. `there` tells whether its
# results.qs2 exists. Imported blocks need none. When the run log names a run on real
# data, values that are not real count as absent.
results_fault <- function(path, case, there) {
  if (!case$imported && !there) {
    return(paste0(
      "there is no such file, and ",
      case$why,
      if (case$scenario == "real" && is_one_file_version(case$version, path)) {
        ", or else the blocks.qs2 of pbn::import_blocks()"
      }
    ))
  }
  if (case$logged && !holds_real_values(path, case)) {
    return(paste0(
      "its values are not real, and results/",
      case$version,
      "/run.md names a run on real data"
    ))
  }
  return(NULL)
}

# What save_results() records on the scenario folder of `case`: the manifest of
# results.qs2, or the stamp of the imported blocks with its manifest_extra. NULL without
# one that R can read.
case_record <- function(path, case) {
  folder <- file.path(path, "results", case$version, case$scenario)
  if (!case$imported) {
    return(results_manifest(folder))
  }
  stamp <- stamp_in_file(file.path(folder, blocks_qs2_file))
  return(c(stamp, stamp[["manifest_extra"]]))
}

# TRUE when the record of `case` has fake FALSE.
holds_real_values <- function(path, case) {
  return(isFALSE(case_record(path, case)[["fake"]]))
}

# TRUE when drawings_current reads the scenario of `case`: its manifest has `output`
# TRUE, also when the files are lost, or there is output of an earlier run, which can be
# older than the values. Without a valid `output`, which results_pbn fails, the scenario
# needs its drawings.
is_drawn <- function(path, case) {
  folder <- file.path(path, "results", case$version, case$scenario)
  earlier <- file.exists(file.path(folder, c(output_folder, drawn_record)))
  return(any(earlier) || !isFALSE(case_record(path, case)[["output"]]))
}
