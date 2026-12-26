# The output of a run: make_outputs().

#' Draw the figures and the tables of the blocks
#'
#' `make_outputs()` draws the blocks of `"real"`, and of each fake scenario
#' with `output = TRUE` in `CFG$scenarios`, with [writeit::draw_blocks()].
#' Without an argument, it draws again after a change in `manuscript/`,
#' without a run of the analysis.
#'
#' @param scenarios The scenarios of the run, from [scenarios()], or `NULL`,
#'   the default.
#' @details
#' For each of these scenarios, `make_outputs()` does these steps:
#' 1. It makes `results/<version>/<scenario>/blocks.qs2` again when the file is
#'    older than the code of the values in `manuscript/blocks.R`, with the
#'    results on the disk. See step 7 of [save_results()].
#' 2. It calls [writeit::draw_blocks()], which writes the figures, `tables.xlsx`
#'    and `data_behind_figures.xlsx` into
#'    `results/<version>/<scenario>/output/`. The name of each file of fake
#'    values starts with `fake_data_`, and each figure has the label
#'    "FAKE DATA". The element `fake` of the manifest decides, and never this
#'    R session. writeit writes a file only when its values or its code changed, and
#'    removes each file that no block names any more.
#' 3. It prints one line with the folder and the number of files.
#'
#' For a scenario with more than 1 simulation, the blocks and so the output
#' show simulation 1. A project without `manuscript/blocks.R` has no output.
#'
#' `make_outputs()` does not change the output of a scenario whose `output` is now
#' `FALSE`. The rule `drawings_current` of [check_all()] fails it when it is old. Then
#' delete its folder `output/` and the file `output.drawn.tsv`.
#'
#' With `scenarios`, call [initialize_project()] first. After [save_results()]
#' in the same R session, `make_outputs()` adds a section to the run log
#' `results/<version>/run.md`. It holds the files, the seconds and the number of
#' warnings of each scenario. A warning still reaches the console, and the log
#' holds no text of it. When `make_outputs()` stops, the result of the log says
#' so, and the errors file of the log holds the error. In another R session it
#' does not change the run log.
#'
#' **Without an argument**, `make_outputs()` needs no other call before it. It
#' takes the project folder and the version of the last [initialize_project()]
#' of this R session, and else the working directory and its newest version. It
#' sources the functions folder again with the call `pbn::initialize_project()`
#' of the run script, into a new environment, and takes the scenarios of its
#' `CFG`. It runs nothing else of the run script, and it does not change the
#' run log. It stops when a file of the functions folder changed after the run,
#' because the results are then old. In a one-file version, it also draws
#' `results/<version>/real/`, when [import_blocks()] wrote its `blocks.qs2`.
#'
#' `make_outputs()` skips a scenario with one printed line when its
#' `results.qs2` does not exist, or when its `check.csv` holds an assertion
#' that did not pass. Then it deletes the output folder of the scenario, so
#' no output of an earlier run stays beside absent or failed results. A
#' `"real"` without `check.csv` is not skipped, because `expect_real()` is
#' optional. It also skips `"real"` when its `manifest$failed_fake_checks`
#' names a fake scenario with a failed assertion. [read_results()] has the
#' same rule.
#'
#' When one scenario fails, `make_outputs()` stops with an error that names the
#' scenario. The output of the scenarios before it stays.
#'
#' With `scenarios`, `make_outputs()` is the last step of a run. So it then runs the rules of
#' [check_all()], and prints each FAIL, at most five WARN of each rule and the count of each
#' status. A finding does not stop the run or change its exit status, and an error of a rule
#' gives one message.
#' The rules took 1 to 30 seconds in seven projects. The slowest is `word_pages`, which counts
#' the pages of each manuscript with LibreOffice: 6 to 11 seconds in a project with drafts.
#' `make_outputs()` does not do this without an argument, in a run of [verify()], which runs the
#' rules itself, and in the file of [to_one_file()].
#' @return Invisibly, a data.frame with the columns `scenario` and `file`, one
#'   row for each file of the output. `file` is relative to the project folder.
#' @examples
#' # See vignette("manuscripts"), which draws a figure and a table.
#' @family output
#' @export
make_outputs <- function(scenarios = NULL) {
  if (is.null(scenarios)) {
    return(invisible(draw_again()))
  }
  check_state("make_outputs")
  table <- check_scenario_table(scenarios, "`scenarios`")
  done <- draw_scenarios(output_scenarios(table))
  log_outputs(done)
  if (!is.null(done$error)) {
    stop(done$error)
  }
  check_after_run()
  return(invisible(output_table(done)))
}

# Prints the findings of check_all() at the end of a run: each FAIL, at most five WARN of each
# rule, and the count of each status. It never stops the run. A run of verify() leaves them to verify(), and the file
# of to_one_file() has no project to check.
check_after_run <- function() {
  if (isTRUE(state$generated) || verify_mark %in% commandArgs(TRUE)) {
    return(invisible(NULL))
  }
  found <- tryCatch(run_checks(state$home), error = function(e) return(e))
  if (inherits(found, "error")) {
    message("pbn: check_all() did not run: ", conditionMessage(found))
    return(invisible(NULL))
  }
  warn <- found$status == "WARN"
  nth <- stats::ave(seq_along(warn), found$rule, warn, FUN = seq_along)
  open <- found[found$status == "FAIL" | (warn & nth <= 5), , drop = FALSE]
  more <- table(found$rule[warn & nth > 5])
  cat(
    paste0(open$status, "  ", open$rule, "  ", open$detail, recycle0 = TRUE),
    paste0(
      "WARN  ",
      names(more),
      "  ",
      more,
      " more, see pbn::check_all()",
      recycle0 = TRUE
    ),
    sep = "\n"
  )
  if (nrow(open) > 0) {
    cat("\n")
  }
  n <- table(factor(found$status, c("PASS", "WARN", "FAIL", "SKIP", "OFF")))
  cat("pbn: check_all(): ", paste(n, names(n), collapse = ", "), "\n", sep = "")
  return(invisible(NULL))
}

# The name of the output folder of each scenario.
output_folder <- "output"

# The record of writeit::draw_blocks() beside that folder.
drawn_record <- paste0(output_folder, ".drawn.tsv")

# The scenarios of `table` whose blocks make_outputs() draws.
output_scenarios <- function(table) {
  chosen <- table$scenario == "real"
  if (!is.null(table$output)) {
    chosen <- chosen | table$output
  }
  return(table$scenario[chosen])
}

# Draws the scenarios `scenarios`, and stops at the first that fails. Returns
# the record for the run log: `files`, `notes`, `seconds` and `warnings` by
# scenario, and after a failure `failed`, its scenario and message, and
# `error`.
draw_scenarios <- function(scenarios) {
  done <- list(
    files = list(),
    notes = list(),
    seconds = numeric(0),
    warnings = list()
  )
  for (s in scenarios) {
    start <- proc.time()[["elapsed"]]
    got <- tryCatch(output_scenario(s), error = function(e) return(e))
    done$seconds[[s]] <- elapsed_since(start)
    if (inherits(got, "error")) {
      done$failed <- list(scenario = s, message = conditionMessage(got))
      done$error <- got
      return(done)
    }
    done$files[[s]] <- got$files
    done$notes[s] <- list(got$note)
    done$warnings[s] <- list(got$warnings)
  }
  return(done)
}

# The files of the record `done` of draw_scenarios(), as one data.frame.
output_table <- function(done) {
  out <- do.call(
    rbind,
    c(
      list(data.frame(scenario = character(0), file = character(0))),
      unname(done$files)
    )
  )
  rownames(out) <- NULL
  return(out)
}

# make_outputs() without an argument. The state of the project is the same
# after it, so a run in this R session goes on with its own objects.
draw_again <- function() {
  home <- if (is.null(state$home)) "." else state$home
  version <- state$version
  if (is.null(version)) {
    version <- newest_version(home)
  }
  if (length(version) == 0) {
    stop(
      "There is no run script vNNN_run.R in ",
      normalizePath(home, winslash = "/"),
      ". Call pbn::make_outputs() in the folder of the project.",
      call. = FALSE
    )
  }
  before <- as.list(state, all.names = TRUE)
  on.exit(
    {
      rm(list = ls(state, all.names = TRUE), envir = state)
      list2env(before, envir = state)
    },
    add = TRUE
  )
  env <- initialize_again(home, version)
  cfg <- get0("CFG", envir = env, inherits = FALSE)
  table <- check_scenario_table(cfg[["scenarios"]], "CFG$scenarios")
  done <- draw_scenarios(output_scenarios(table))
  if (!is.null(done$error)) {
    stop(done$error)
  }
  imported <- file.path(state$results, "real")
  if (state$one_file && file.exists(file.path(imported, blocks_qs2_file))) {
    # Without a name, so it replaces the files of no scenario.
    files <- draw_folder("real", imported, blocks_only = TRUE)
    done$files <- c(done$files, list(files))
  }
  return(output_table(done))
}

# Runs the call pbn::initialize_project() of the run script of `version` in
# `home` again, with a new environment for the functions folder, and returns
# that environment.
initialize_again <- function(home, version) {
  script <- file.path(home, paste0(version, "_run.R"))
  calls <- Filter(
    function(e) {
      return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
    },
    as.list(parse_or_null(script))
  )
  if (length(calls) != 1) {
    stop(
      "pbn::make_outputs() needs one top-level call pbn::initialize_project() ",
      "in ",
      script,
      ", and it found ",
      length(calls),
      ".",
      call. = FALSE
    )
  }
  args <- as.list(match.call(initialize_project, calls[[1]]))[-1]
  args <- lapply(args, eval, envir = new.env(parent = parent.env(globalenv())))
  args$home <- home
  args$env <- new.env(parent = parent.env(globalenv()))
  do.call(initialize_project, args)
  return(args$env)
}

# The output of one scenario. Returns a list: `files`, the files of the output
# relative to the project, `note`, the printed line when pbn skipped the
# scenario, or NULL, and `warnings`, the number of warnings.
output_scenario <- function(s) {
  folder <- scenario_dir(state, s)
  note <- skip_scenario(folder, s)
  if (!is.null(note)) {
    return(list(files = NULL, note = note))
  }
  warned <- 0L
  files <- withCallingHandlers(
    tryCatch(
      {
        if (!blocks_are_current(folder)) {
          make_scenario_blocks(s)
        }
        draw_folder(s, folder)
      },
      error = function(e) {
        stop(
          "The output of the scenario \"",
          s,
          "\" failed: ",
          conditionMessage(e),
          call. = FALSE
        )
      }
    ),
    warning = function(w) {
      warned <<- warned + 1L
      return(invisible(NULL))
    }
  )
  return(list(files = files, note = NULL, warnings = warned))
}

# TRUE when the blocks.qs2 of the scenario folder `folder` holds the values of
# the results and of the code of the values on the disk now.
blocks_are_current <- function(folder) {
  return(tryCatch(
    {
      writeit::read_blocks(
        file.path(folder, blocks_qs2_file),
        file.path(code_folder(), blocks_r_file)
      )
      TRUE
    },
    error = function(e) return(FALSE)
  ))
}

# Draws the blocks.qs2 of the scenario folder `folder` of the scenario `s`
# into its folder output/, and prints one line. Returns the files as a
# data.frame. `blocks_only` TRUE is for blocks without their results file.
draw_folder <- function(s, folder, blocks_only = FALSE) {
  dir <- file.path(folder, output_folder)
  files <- writeit::draw_blocks(
    file.path(folder, blocks_qs2_file),
    file.path(code_folder(), blocks_r_file),
    dir,
    blocks_only = blocks_only,
    home = code_folder()
  )
  cat(
    "pbn: the output of the scenario \"",
    s,
    "\" is in ",
    project_path(dir),
    "/: ",
    length(files),
    if (length(files) == 1) " file.\n" else " files.\n",
    sep = ""
  )
  return(data.frame(
    scenario = rep(s, length(files)),
    file = file.path(project_path(dir), basename(files))
  ))
}

# The paths `x` in the project folder of this R session, relative to it.
project_path <- function(x) {
  return(file.path(
    "results",
    state$version,
    substring(x, nchar(state$results) + 2)
  ))
}

# Deletes the output folders `dirs` with the record of writeit::draw_blocks()
# beside each.
delete_output <- function(dirs) {
  delete_paths(dirs, recursive = TRUE)
  delete_paths(paste0(dirs, ".drawn.tsv"))
  return(invisible(NULL))
}

# The printed line when make_outputs() does not draw the scenario `s` in
# `folder`: the project has no blocks, the scenario has no results.qs2, its
# check.csv holds a failure, or the manifest of "real" names a fake scenario
# with a failed assertion. It also deletes the output folder. NULL otherwise.
skip_scenario <- function(folder, s) {
  problem <- assertion_problem(folder)
  reason <- if (!file.exists(file.path(code_folder(), blocks_r_file))) {
    paste("the project has no", blocks_r_file)
  } else if (!file.exists(file.path(folder, "results.qs2"))) {
    "it has no results.qs2. Run the scenario first"
  } else if (!is.null(problem)) {
    paste0("its check.csv ", problem)
  } else if (s == "real") {
    # read_results() refuses real results whose manifest names a fake
    # scenario with a failed assertion.
    clause <- failed_fakes_clause(results_manifest(folder))
    if (!is.null(clause)) paste("its manifest$failed_fake_checks", clause)
  }
  if (is.null(reason)) {
    return(NULL)
  }
  dir <- file.path(folder, output_folder)
  existed <- dir.exists(dir)
  delete_output(dir)
  line <- paste0(
    "pbn: no output for the scenario \"",
    s,
    "\", because ",
    reason,
    if (existed) {
      paste0(
        ". pbn deleted ",
        project_path(dir),
        "/, so no earlier output stays"
      )
    },
    "."
  )
  cat(line, "\n", sep = "")
  return(line)
}
