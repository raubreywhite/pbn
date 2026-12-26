#' Check the file of to_one_file() on this computer
#'
#' `check_one_file()` runs the file `<version>_one_file.R` of the project in a
#' new R session, on copies of the folders of the project. It prints PASS
#' when the real results and their blocks are those of the project, and else
#' stops with the first difference.
#'
#' @param ... Nothing. A call with an argument stops. `check_one_file()`
#'   takes the version and the paths of the server from the last
#'   [initialize_project()] of this R session.
#' @details
#' Run the project as normal first, so that `results/<version>/real/` holds
#' its real results. In a one-file project, that folder is
#' `results/<version>/fake/`, see the section The folder fake/ of
#' [initialize_project()]. The run of the file writes `real/` of its
#' temporary project folder, as on the server. Write the file with [to_one_file()], and call
#' [initialize_project()] again in this R session, with `one_file_home` and
#' `one_file_folders`.
#'
#' `check_one_file()` then does these steps:
#' 1. It makes the lines of [to_one_file()] in memory, with the code of the
#'    project and the paths of the server of the last
#'    [initialize_project()]. It compares them with `<version>_one_file.R` in
#'    the project, line by line. This R session is the one source of the
#'    paths, so a change of `one_file_home` in the run script also makes the
#'    file older. Only the line of the header with the version of pbn and the
#'    date does not count. When a line differs, the file is older than the
#'    code of the project. The error gives the number of the first line
#'    that differs and the line in both files, each cut to 80 characters. It
#'    says to run [to_one_file()] again. A file of an older pbn, with the
#'    argument `one_file`, also stops here, and the text says so. A project
#'    without such a file stops too.
#' 2. Without real results, it stops here. So the file of a project MAY be
#'    checked for ASCII, for a parse and for a left-out function before the
#'    first full run.
#' 3. It compares `source_md5` and `run_script_md5` of the manifest of the real
#'    results with the md5 of the files of the project now.
#'    When they differ, the results of the project are older than its code.
#'    The error names the changed files and says to run
#'    `<version>_run.R` again. It runs nothing.
#' 4. It reads `manifest$failed_fake_checks` of the real results. When it
#'    names a fake scenario with a failed assertion, the error gives the
#'    scenario and its `check.csv`, as [read_results()] does. It runs
#'    nothing.
#' 5. It reads the `blocks.qs2` of the real results with
#'    [writeit::read_blocks()], which stops on values that are older than the
#'    results or the code. It also stops when no block in
#'    `manuscript/blocks.R` has a value.
#' 6. It makes a temporary folder with an empty project folder, and a copy of
#'    each folder of the project with all its files. The empty project folder
#'    stands for the server, where there is no functions folder and no
#'    `pbn.yml`.
#' 7. It writes a copy of the file of the project to the temporary folder. In
#'    the copy, each line with a path of the server gets the temporary path.
#'    These are the lines where [to_one_file()] with the temporary paths
#'    writes another line. It runs the copy with `Rscript` in a new R session.
#'    So the check runs the file that goes into git.
#' 8. It compares `results.qs2` and `results_gitexclude.qs2` of the real
#'    results of the run with those of the project, element by element.
#' 9. It compares the two `blocks.qs2`. The names of the blocks in both MUST be
#'    those of the blocks with a value in `manuscript/blocks.R`. When the two
#'    results are identical, the raw values of the blocks MUST be identical too.
#'    When the results differ within the tolerance below, the raw values have the
#'    same tolerance. The stamps MUST be identical, see
#'    [writeit::blocks_stamp()].
#'
#' The values of eight fields of the manifest MAY differ, and the comparison
#' ignores them:
#' - `run_date`, the date of the run.
#' - `packages`, the loaded packages, because the new R session loads other
#'   packages than the R session of the normal run.
#' - `writer$version`, the version of writeit that wrote the file.
#' - `pbn_version`, the version of pbn that made the results.
#' - the column `from_cache` of `data_cache`, because the copy has no cache.
#' - the column `cache_key` of `data_cache`, because the key holds the version
#'   of pbn. It says which cache file belongs to the results.
#' - `fake`, because the file never runs on fake real data.
#'   See [initialize_project()].
#' - `failed_fake_checks`, because the file runs no fake scenario. Step 4
#'   checks it on the real results of the project.
#'
#' `pbn_version` and `cache_key` MUST be there in both results, so a file
#' without one of them stops the check.
#'
#' The comparison of the stamps ignores the same values, and `results_md5`,
#' because the two results files differ in these fields.
#'
#' Three things have no field of their own, and are compared only through the
#' results: the kind of random number generator, see [RNGkind()], a value of
#' `CFG` from outside the project, such as an environment variable, and the
#' body of a data function from another package.
#'
#' Every other element MUST be the same, also `source_md5` and `data_files`.
#' Two doubles are the same when they differ by at most 1e-6 of
#' the larger absolute value, or by at most `sqrt(.Machine$double.eps)`,
#' about 1.5e-8, the tolerance of [all.equal()], which counts near zero. The same model in two R sessions MAY differ in the last digits,
#' and an iterative fit such as [lme4::lmer()] MAY differ in the eighth
#' digit, because it stops at its own convergence tolerance. No printed
#' number shows it. Every other value
#' MUST be identical, also a double with a class, such as a `Date` or a
#' `POSIXct`. The attributes MUST be identical too, in any order. So the results do not depend on the place of the project
#' and of its folders. The copies keep the modification times of the files,
#' with `file.copy(copy.date = TRUE)`. That is why `data_files`
#' agrees. A copy with new times looks like changed data. The times are whole seconds, so a copy that
#' loses a part of a second, as on Windows, still agrees.
#'
#' The line of the PASS says that the results and the raw values are identical, or
#' gives the largest relative difference of each. It is the difference of two
#' doubles over the larger absolute value, so it can be large for values near zero.
#'
#' Each difference and each earlier fault is an error, whose message starts with
#' `FAIL: `. When the run of the file stops, the message gives the exit status
#' and the last 20 lines of the output of the run. On PASS, `check_one_file()`
#' deletes the temporary folder. After a fault of the run, it keeps it, and the
#' message names the folder with the file and the output of its run.
#'
#' The check copies each folder, so it needs the disk space of the real data
#' once more. These are its limits:
#' - It cannot check what differs on the server, for example the versions of
#'   R and of the packages there.
#' - It runs the file with `Rscript`, and on the server a person pastes it
#'   into an interactive R session. So it does not cover code that depends
#'   on `interactive()`.
#' - The cache does not see a data file that changed in place and kept its size and
#'   its modification time.
#' @return Invisibly, `TRUE`. It stops when the check does not pass.
#' @family one file
#' @seealso `vignette("air-gapped-server")`, "Running on an air-gapped server".
#' @export
check_one_file <- function(...) {
  check_one_file_call("check_one_file", ...length())
  version <- state$version
  disk <- disk_one_file(version)
  if (!is.null(disk$found)) {
    stop_one_file(disk$found)
  }
  local <- scenario_dir(state, "real")
  if (!file.exists(file.path(local, "results.qs2"))) {
    stop(
      "There are no real results in ",
      paste0("results/", version, "/", basename(local), "/"),
      ". The file of pbn::to_one_file() passes the checks that need no ",
      "results: it is the file that pbn::to_one_file() writes now, its code ",
      "is ASCII, it parses, and it uses no function that it leaves out. Run ",
      "the project, then pbn::check_one_file().",
      call. = FALSE
    )
  }
  found <- stale_results(local, version)
  if (is.null(found)) {
    found <- failed_run_of_real(local)
  }
  own <- NULL
  if (is.null(found)) {
    own <- blocks_of_run(local)
    found <- own$found
  }
  if (!is.null(found)) {
    stop_one_file(found)
  }
  tmp <- tempfile("pbn_one_file_")
  create_folder(file.path(tmp, "home"))
  # A temporary path on Windows holds \ and can hold a short name such as
  # RUNNER~1. Each path that goes into the file is the long path with /.
  tmp <- normalizePath(tmp, winslash = "/")
  home <- file.path(tmp, "home")
  copies <- copy_folders(state$folders, file.path(tmp, "folders"))
  file <- file.path(tmp, paste0(version, "_one_file.R"))
  write_lf_lines(local_paths(disk, version, home, copies), file)
  log <- file.path(tmp, "run.log")
  status <- run_rscript(file, log)
  if (!identical(status, 0L)) {
    found <- child_failure(status, log)
  } else {
    # The temporary project folder has no run script, as on the server, so
    # its real results are in real/.
    remote <- scenario_dir(version, "real", home)
    here <- comparable_files(local)
    there <- comparable_files(remote)
    found <- one_file_difference(here, there)
    if (is.null(found)) {
      same <- identical(here, there)
      other <- blocks_of_run(remote)
      found <- blocks_difference(own, other, same)
    }
  }
  if (!is.null(found)) {
    stop_one_file(found, tmp)
  }
  unlink(tmp, recursive = TRUE)
  cat(
    "PASS: the file of pbn::to_one_file() gives the real results of the ",
    "project, apart from manifest$run_date, manifest$packages, ",
    "manifest$writer$version, manifest$pbn_version, ",
    "manifest$data_cache$from_cache, manifest$data_cache$cache_key, ",
    "manifest$fake and ",
    "manifest$failed_fake_checks. It gives the names, the raw values and the ",
    "stamps of ",
    length(own$names),
    if (length(own$names) == 1) " block" else " blocks",
    " too. ",
    if (same) {
      "The results and the raw values are identical."
    } else {
      sprintf(
        paste0(
          "The largest relative difference is %.2g in the results and %.2g in ",
          "the raw values."
        ),
        largest_difference(here, there),
        largest_difference(own$values, other$values)
      )
    },
    "\n",
    sep = ""
  )
  return(invisible(TRUE))
}

# Stops check_one_file() with the text `found`, and names the folder `tmp` of the
# run of the file when there was one.
stop_one_file <- function(found, tmp = NULL) {
  # R prints 1000 characters of an error by default, and the last lines of a run
  # that stopped are longer.
  old <- options(warning.length = 8170L)
  on.exit(options(old), add = TRUE)
  stop(
    "FAIL: ",
    found,
    if (!is.null(tmp)) paste0(" The file and its run are in ", tmp, "."),
    call. = FALSE
  )
}

# The text of check_one_file() when the real results in the folder `local` name a
# fake scenario with a failed assertion, or NULL.
failed_run_of_real <- function(local) {
  return(tryCatch(
    {
      check_run_of_real(
        local,
        file.path(local, "results.qs2"),
        results_manifest(local)
      )
      NULL
    },
    error = function(e) return(conditionMessage(e))
  ))
}

# The blocks of the real run in the folder `folder`, a list: `names`, the names of
# the blocks of manuscript/blocks.R with a value, `values` and `stamp`. `found` is
# the text of the fault, or NULL: no block has a value, or writeit::read_blocks() stops, because the values are
# absent or do not come from the results and the code.
blocks_of_run <- function(folder) {
  code <- file.path(state$home, blocks_r_file)
  values <- tryCatch(
    writeit::read_blocks(file.path(folder, blocks_qs2_file), code),
    error = function(e) return(e)
  )
  if (inherits(values, "error")) {
    return(list(found = conditionMessage(values)))
  }
  declared <- valued_blocks(code)
  if (length(declared) == 0) {
    return(list(
      found = paste0(
        "no block of ",
        blocks_r_file,
        " has a value, so there is nothing to compare."
      )
    ))
  }
  stamp <- blocks_stamp_of(values)
  attr(values, "writeit_blocks") <- NULL
  return(list(names = declared, values = values, stamp = stamp, found = NULL))
}

# The names of the blocks of the file `file` that have a value, so a function `fn`.
# writeit::read_blocks() checked the shape of the file.
valued_blocks <- function(file) {
  env <- new.env(parent = parent.env(globalenv()))
  sys.source(file, envir = env)
  has <- vapply(
    env[["blocks"]],
    function(b) return(!is.null(b[["fn"]])),
    logical(1)
  )
  return(as.character(names(env[["blocks"]])[has]))
}

# The first difference between the blocks `own` of the project and `other` of the
# file of to_one_file(), two values of blocks_of_run(), as text, or NULL. The names
# of both MUST be those of the declarations. With `same` TRUE the results of the two
# runs are identical, and then the raw values MUST be identical too. Otherwise the
# raw values have the tolerance of the results. The stamps MUST be identical apart
# from the elements that comparable_stamp() leaves out.
blocks_difference <- function(own, other, same) {
  if (!is.null(other$found)) {
    return(other$found)
  }
  for (side in list(own, other)) {
    if (!identical(names(side$values), own$names)) {
      return(paste0(
        "blocks.qs2 holds the blocks ",
        toString(names(side$values)),
        ", and ",
        blocks_r_file,
        " declares ",
        toString(own$names),
        "."
      ))
    }
  }
  found <- first_difference(
    own$values,
    other$values,
    blocks_qs2_file,
    if (same) no_tolerance else one_file_tolerance
  )
  if (!is.null(found)) {
    return(found)
  }
  return(first_difference(
    comparable_stamp(own$stamp),
    comparable_stamp(other$stamp),
    "the stamp of blocks.qs2",
    no_tolerance
  ))
}

# The stamp `stamp` without the elements that MAY differ between the normal run and
# the run of the file of to_one_file(). writeit::read_blocks() compared
# results_md5 with the results file of each run.
comparable_stamp <- function(stamp) {
  stamp[c("results_md5", "fake")] <- NULL
  stamp$manifest_extra <- comparable_manifest(stamp$manifest_extra)
  return(stamp)
}

# The file <version>_one_file.R of the project, against the lines that
# to_one_file() writes now, with the paths of the server of the last
# initialize_project(). The R session is the one source of the paths, so a
# file with other paths is older than the run script. The line of the header
# with the version of pbn and the date does not count. Returns a list.
# `found` is the text of the FAIL, or NULL. On NULL, the list also holds
# `lines`, the lines of the file, and `now`, the lines that to_one_file()
# writes now.
disk_one_file <- function(version) {
  name <- paste0(version, "_one_file.R")
  path <- file.path(state$home, name)
  if (!file.exists(path)) {
    return(list(
      found = paste0(
        "there is no file ",
        name,
        " in the project. Run pbn::to_one_file() first, then ",
        "pbn::check_one_file()."
      )
    ))
  }
  lines <- sub("\r$", "", readLines(path, warn = FALSE))
  stale <- paste0(
    "the file ",
    name,
    " in the project is older than the code of the project: run ",
    "pbn::to_one_file() again, then check."
  )
  now <- one_file_lines(version, state$one_file_home, state$one_file_folders)
  differs <- first_line_difference(lines, now)
  if (!is.null(differs)) {
    if (any(grepl("^[[:space:]]*one_file = list\\($", lines))) {
      stale <- paste0(
        stale,
        " An older pbn wrote it, with the argument one_file that this pbn ",
        "does not read."
      )
    }
    return(list(found = paste(stale, differs)))
  }
  return(list(found = NULL, lines = lines, now = now))
}

# The first line where the lines `disk`, of the file in the project, and
# `now`, of to_one_file() now, differ, as text, or NULL. The line of the
# header with the version of pbn and the date does not count.
first_line_difference <- function(disk, now) {
  generated <- paste0(
    "^# pbn [^ ]+ generated it on [0-9]{4}-[0-9]{2}-[0-9]{2} from the ",
    "project folder "
  )
  n <- min(length(disk), length(now))
  same <- disk[seq_len(n)] == now[seq_len(n)] |
    (grepl(generated, disk[seq_len(n)]) & grepl(generated, now[seq_len(n)]))
  i <- which(!same)[1]
  if (is.na(i) && length(disk) == length(now)) {
    return(NULL)
  }
  if (is.na(i)) {
    return(paste0(
      "The file has ",
      length(disk),
      " lines, and pbn::to_one_file() writes ",
      length(now),
      " lines now."
    ))
  }
  return(paste0(
    "The first line that differs is line ",
    i,
    ". The file has ",
    quoted_line(disk[i]),
    ", and pbn::to_one_file() writes ",
    quoted_line(now[i]),
    " now."
  ))
}

# The line `x` in double quotes. A line of more than 80 characters is cut
# to its first 80, and " [...]" follows the quotes.
quoted_line <- function(x) {
  if (nchar(x) <= 80) {
    return(encodeString(x, quote = "\""))
  }
  return(paste0(encodeString(substr(x, 1, 80), quote = "\""), " [...]"))
}

# The lines of the file of the project in `disk`, a value of
# disk_one_file(), with the temporary folder `home` and the copies `copies`
# in place of the paths of the server. A line of a path is a line where
# to_one_file() writes another line with the temporary paths. Such a line
# takes the line with the temporary paths. Every other line is the line of
# the file in the project.
local_paths <- function(disk, version, home, copies) {
  here <- one_file_lines(version, home, copies[names(state$one_file_folders)])
  if (length(here) != length(disk$now)) {
    stop(
      "pbn cannot put the temporary paths into the file: it gets ",
      length(here),
      " lines with them and ",
      length(disk$now),
      " lines with the paths of the server.",
      call. = FALSE
    )
  }
  out <- disk$lines
  swap <- here != disk$now
  out[swap] <- here[swap]
  return(out)
}

# The text of check_one_file() when the real results in the folder `local`
# come from other code than the files of the project on the disk now, or
# NULL. The comparison would then show the age of the results, and no fault of
# the file.
stale_results <- function(local, version) {
  recorded <- recorded_md5(results_manifest(local))
  if (!is_data_md5(recorded)) {
    return(NULL)
  }
  now <- source_md5(state$home, version)
  both <- intersect(names(now), names(recorded))
  changed <- c(
    setdiff(union(names(now), names(recorded)), both),
    both[now[both] != recorded[both]]
  )
  if (length(changed) == 0) {
    return(NULL)
  }
  return(paste0(
    "the results of the project are older than its code. These files ",
    "changed after the run that made them: ",
    paste(sort(changed, method = "radix"), collapse = ", "),
    ". Run ",
    version,
    "_run.R again, then pbn::check_one_file()."
  ))
}

# The text of check_one_file() for a run of the file that stopped with the
# exit status `status`: the status, and the last 20 lines of the output in
# `log`, each indented, because the folder of the run can be gone later, for
# example after R CMD build.
child_failure <- function(status, log) {
  out <- if (file.exists(log)) readLines(log, warn = FALSE) else character(0)
  out <- sub("\r$", "", out)
  out <- utils::tail(out, 20)
  return(paste0(
    "the file of pbn::to_one_file() stopped in its new R session with the ",
    "exit status ",
    status,
    ", so there are no results to compare. The last ",
    length(out),
    " lines of its output:\n",
    paste0("    ", out, "\n", collapse = ""),
    "Its whole output is in ",
    log,
    "."
  ))
}

# Copies each folder of the named paths `folders` with all its files into
# `root`/<folder name>, and returns the named paths of the copies. A folder
# that does not exist gets a path, and no copy.
copy_folders <- function(folders, root) {
  out <- stats::setNames(file.path(root, names(folders)), names(folders))
  for (nm in names(folders)) {
    if (!dir.exists(folders[[nm]])) {
      next
    }
    create_folder(out[[nm]])
    inner <- list.files(
      folders[[nm]],
      full.names = TRUE,
      all.files = TRUE,
      no.. = TRUE
    )
    file.copy(inner, out[[nm]], recursive = TRUE, copy.date = TRUE)
  }
  return(out)
}

# Runs the R script `file` with Rscript in a new R session, with the library
# paths of this R session, and writes its output to `log`. Returns the exit
# status.
run_rscript <- function(file, log) {
  rscript <- file.path(
    R.home("bin"),
    if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript"
  )
  old <- Sys.getenv("R_LIBS", unset = NA)
  on.exit(
    if (is.na(old)) Sys.unsetenv("R_LIBS") else Sys.setenv(R_LIBS = old),
    add = TRUE
  )
  # R_LIBS is a transport between pbn's own processes, not a configuration.
  Sys.setenv(R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep))
  # The new session also sets the library paths itself. Under R CMD check on
  # Windows the start-up of R sets other paths, so R_LIBS alone is not enough.
  launcher <- file.path(dirname(log), "launch_one_file.R")
  # The option carries real_data_is_fake() of this R session to the run of
  # the file, so that both runs choose the same settings. It is a transport
  # between pbn's own processes, not a configuration.
  fake <- isTRUE(state$real_data_is_fake)
  writeLines(
    c(
      paste0(".libPaths(", paste(deparse(.libPaths()), collapse = ""), ")"),
      paste0("options(pbn.one_file_check_fake = ", fake, ")"),
      paste0("source(", encodeString(file, quote = "\""), ")")
    ),
    launcher
  )
  status <- suppressWarnings(system2(
    rscript,
    shQuote(launcher),
    stdout = log,
    stderr = log
  ))
  return(as.integer(status))
}

# The real results in the folder `folder` for the comparison: results.qs2 and
# results_gitexclude.qs2, each that is there, by name, without the fields of the
# manifest that MAY differ.
comparable_files <- function(folder) {
  files <- c("results.qs2", gitexclude_file)
  files <- files[file.exists(file.path(folder, files))]
  out <- lapply(files, function(f) {
    return(comparable_results(qs2::qs_read(file.path(folder, f))))
  })
  names(out) <- files
  return(out)
}

# The first difference between the results `local` of the project and `remote` of
# the file of to_one_file(), two values of comparable_files(), as text, or NULL.
one_file_difference <- function(local, remote) {
  for (f in union(names(local), names(remote))) {
    if (is.null(local[[f]]) || is.null(remote[[f]])) {
      return(paste0(
        "the ",
        if (is.null(remote[[f]])) "project" else "file of pbn::to_one_file()",
        " has a ",
        f,
        ", and the other has none."
      ))
    }
    found <- first_difference(local[[f]], remote[[f]], f)
    if (!is.null(found)) {
      return(found)
    }
  }
  return(NULL)
}

# The results `x` without the fields of the manifest that MAY differ between
# the normal run and the run of the file of to_one_file().
comparable_results <- function(x) {
  if (!is.list(x) || !is.list(x$manifest)) {
    return(x)
  }
  # The manifest is last in the file. Its differences come first.
  x <- x[order(names(x) != "manifest")]
  x$manifest <- comparable_manifest(x$manifest)
  return(x)
}

# The elements `m` of a manifest without the values that MAY differ.
comparable_manifest <- function(m) {
  # check_one_file() refuses real results with a failed fake scenario
  # before the run, and the file runs no fake scenario.
  m[c("run_date", "packages", "fake", "failed_fake_checks")] <- NULL
  # pbn_version and cache_key, which holds that version, say who made the
  # results and which cache file belongs to them. Each keeps its place with one
  # fixed value, so a manifest without the field still differs.
  if ("pbn_version" %in% names(m)) {
    m$pbn_version <- "any"
  }
  # An update of writeit changes no result, as an update of a package in `packages`.
  if (is.list(m$writer)) {
    m$writer$version <- NULL
  }
  if (is.data.frame(m$data_cache)) {
    m$data_cache$from_cache <- NULL
    if ("cache_key" %in% names(m$data_cache)) {
      m$data_cache$cache_key <- rep("any", nrow(m$data_cache))
    }
  }
  return(m)
}

# The tolerance of first_difference() for doubles: `relative` to the larger absolute
# value, and `near_zero`, an absolute limit. The same computation in two R sessions
# MAY differ in the last digits, for example through the order of a sum. An iterative
# fit, such as lme4::lmer(), stops at its own convergence tolerance, so it MAY differ
# in the eighth digit. The limit near zero is the tolerance of all.equal(), so two
# small p-values MUST still agree closely.
one_file_tolerance <- c(relative = 1e-6, near_zero = sqrt(.Machine$double.eps))

# The tolerance of first_difference() for values that MUST be identical.
no_tolerance <- c(relative = 0, near_zero = 0)

# The largest relative difference between the finite plain doubles of `a` and `b`,
# for which first_difference() is NULL: abs(x - y) / max(abs(x), abs(y)).
largest_difference <- function(a, b) {
  if (is.list(a)) {
    parts <- vapply(
      seq_along(a),
      function(i) return(largest_difference(a[[i]], b[[i]])),
      numeric(1)
    )
    return(max(0, parts))
  }
  if (!is.double(a) || !is.double(b) || is.object(a)) {
    return(0)
  }
  x <- as.vector(a)
  y <- as.vector(b)
  other <- is.finite(x) & is.finite(y) & x != y
  return(max(0, (abs(x - y) / pmax(abs(x), abs(y)))[other]))
}

# The first place where `a`, of the project, and `b`, of the file of
# to_one_file(), differ, as text that starts with the path `path`, or NULL
# when they are the same. Lists and data.frames are compared element by
# element, and an atomic vector value by value. Two doubles are the same within
# `tolerance`, a value such as one_file_tolerance.
# Every other value MUST be identical, also a double with a class, and so
# MUST the attributes.
first_difference <- function(a, b, path, tolerance = one_file_tolerance) {
  if (identical(a, b)) {
    return(NULL)
  }
  if (is.list(a) && is.list(b)) {
    return(list_difference(a, b, path, tolerance))
  }
  same_shape <- is.atomic(a) &&
    is.atomic(b) &&
    length(a) == length(b) &&
    identical(class(a), class(b))
  if (same_shape) {
    return(value_difference(a, b, path, tolerance))
  }
  return(paste0(path, " differs in its type or its length."))
}

# The first difference of the lists `a` and `b`, which are not identical,
# element by element, as first_difference() gives it.
list_difference <- function(a, b, path, tolerance) {
  if (!identical(names(a), names(b)) || length(a) != length(b)) {
    return(paste0(path, " has other names or another length."))
  }
  for (i in seq_along(a)) {
    nm <- names(a)[i]
    where <- if (is.null(nm) || !nzchar(nm)) {
      paste0(path, "[[", i, "]]")
    } else {
      paste0(path, "$", nm)
    }
    found <- first_difference(a[[i]], b[[i]], where, tolerance)
    if (!is.null(found)) {
      return(found)
    }
  }
  return(attributes_difference(a, b, path))
}

# The first value that differs in the atomic vectors `a` and `b` of the same
# class and length, which are not identical, as first_difference() gives it.
value_difference <- function(a, b, path, tolerance) {
  same <- vapply(
    seq_along(a),
    function(i) return(identical(a[i], b[i])),
    logical(1)
  )
  # A double with a class, such as a Date or a POSIXct, MUST be identical.
  if (is.double(a) && is.double(b) && !is.object(a)) {
    x <- as.vector(a)
    y <- as.vector(b)
    ok <- is.finite(x) & is.finite(y)
    size <- pmax(abs(x), abs(y))
    limit <- pmax(tolerance[["relative"]] * size, tolerance[["near_zero"]])
    same <- same | (ok & abs(x - y) <= limit)
  }
  if (all(same)) {
    return(attributes_difference(a, b, path))
  }
  i <- which(!same)[1]
  # Two doubles that differ in their last bit have the same 15 digits.
  digits <- if (format(a[i], digits = 15) == format(b[i], digits = 15)) {
    17
  } else {
    15
  }
  return(paste0(
    path,
    "[",
    i,
    "] is ",
    format(a[i], digits = digits),
    " in the project and ",
    format(b[i], digits = digits),
    " in the file of pbn::to_one_file()."
  ))
}

# NULL when the attributes of `a` and `b` are identical, or else the text
# that they differ. As for identical(), the order of the attributes does not
# count.
attributes_difference <- function(a, b, path) {
  x <- attributes(a)
  y <- attributes(b)
  if (!is.null(x)) {
    x <- x[order(names(x), method = "radix")]
  }
  if (!is.null(y)) {
    y <- y[order(names(y), method = "radix")]
  }
  if (identical(x, y)) {
    return(NULL)
  }
  return(paste0(path, " has other attributes."))
}

# The md5 of the functions folder and of the run script in the manifest
# `manifest`, as source_md5() gives them, or NULL without a manifest.
recorded_md5 <- function(manifest) {
  if (!is.list(manifest)) {
    return(NULL)
  }
  script <- manifest[["run_script_md5"]]
  if (length(script) == 1) {
    names(script) <- paste0(manifest[["version"]], "_run.R")
  }
  return(c(manifest[["source_md5"]], script))
}
