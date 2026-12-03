# The compatibility baseline of pbn (raubreywhite/pbn#2, phase 0).
#
# Usage, from the top folder of pbn:
#   Rscript compat/baseline.R --record  --study <path> [--lib <path>] [--out <dir>]
#   Rscript compat/baseline.R --compare --study <path> [--lib <path>] [--out <dir>]
#
# The script runs the installed pbn on three fixtures and writes what a
# project sees into text files in --out. With --record, it copies the
# synthetic files into compat/baseline/ and writes only md5 values of the
# study files, because pbn is a public repository and the study project is
# private. With --compare, it compares the new files with compat/baseline/.
#
# Exit status:
#   0  every output is equal to the record (--compare), or the record is
#      written (--record).
#   1  --compare found an output that differs, is missing or is new.
#   2  --compare found a study input file whose md5 differs from
#      compat/baseline/study_inputs.md5 ("study inputs changed").
#   3  the script stopped on an error, so it compared nothing.
#
# Choices that the contract leaves open:
# - Volatile fields: only those of the contract. Each removal applies at
#   every depth: the fields run_date, pbn_version, r_version and packages of
#   each list element named "manifest", and each attribute .internal.selfref.
#   No field was added, because two --record runs gave identical files.
# - check_project() runs in a callr child process with the same library
#   paths. Without an interactive session, check_project() quits R with
#   status 1 when a finding is FAIL. In a child, that quit is caught and
#   recorded as the text of the output, so the output is named as changed.
# - The study fixture is checked out at f742b93 on a detached HEAD.
# - synthetic_2026_11_17 is built as synthetic_2026_12_02. Then pbn.yml is
#   changed to `extends: house_2026_11_17` and committed in a second commit.
# - The git commits use a fixed author, committer and date, branch main, and
#   no signature, so the git rules check the same repository on each run.
# - Before the fixtures, the script also renders a small .qmd with Quarto in
#   a callr child, as render_built() does, and stops when the R session of
#   Quarto loads pbn from another folder.
# - render_built() and make_checklists(): with --record, a stop or a deleted
#   file that is not written again stops the script (exit 3). With --compare,
#   the script prints the log of the step and goes on, and each file not
#   written is a missing output (exit 1). A pbn that changes txt() can make
#   a project's own check in its .qmd stop the render, and that is a changed
#   output, not a failure of the script.
# - txt(): a block is read with col = NULL when txt(name, 1, 1) stops with the
#   message of a formatter that returns a character vector. A block whose
#   first row is missing has no cell, and the script stops.

study_commit <- "f742b93"
study_version <- "v02"
study_inputs <- as.vector(outer(
  c("real", "null", "mediated"),
  c("results", "blocks"),
  function(s, f) file.path("v02_results", s, paste0(f, ".qs2"))
))
record_mode <- TRUE
volatile_manifest <- c("run_date", "pbn_version", "r_version", "packages")

# The arguments ----------------------------------------------------------

parse_args <- function(args) {
  out <- list(
    mode = NULL,
    study = NULL,
    lib = NULL,
    out = NULL
  )
  i <- 1
  while (i <= length(args)) {
    a <- args[[i]]
    if (a %in% c("--record", "--compare")) {
      if (!is.null(out$mode)) {
        stop("Give exactly one of --record and --compare.", call. = FALSE)
      }
      out$mode <- sub("^--", "", a)
      i <- i + 1
    } else if (a %in% c("--study", "--lib", "--out")) {
      if (i == length(args)) {
        stop(a, " needs a value.", call. = FALSE)
      }
      out[[sub("^--", "", a)]] <- args[[i + 1]]
      i <- i + 2
    } else {
      stop("Unknown argument ", a, ".", call. = FALSE)
    }
  }
  if (is.null(out$mode)) {
    stop("Give exactly one of --record and --compare.", call. = FALSE)
  }
  if (is.null(out$study)) {
    stop("Give --study <path>, the folder of the study project.", call. = FALSE)
  }
  out$study <- normalizePath(out$study, mustWork = TRUE)
  if (!is.null(out$lib)) {
    out$lib <- normalizePath(out$lib, mustWork = TRUE)
  }
  if (is.null(out$out)) {
    out$out <- tempfile("baseline_out_")
  }
  return(out)
}

# The folder of this script: compat/.
script_dir <- function() {
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) != 1) {
    stop("Run the script with Rscript.", call. = FALSE)
  }
  return(dirname(normalizePath(f, mustWork = TRUE)))
}

# Helpers ------------------------------------------------------------------

run <- function(cmd, args, wd = NULL, env = character()) {
  if (!is.null(wd)) {
    owd <- setwd(wd)
    on.exit(setwd(owd))
  }
  log <- tempfile("run_")
  status <- system2(cmd, args, stdout = log, stderr = log, env = env)
  if (!identical(as.integer(status), 0L)) {
    stop(
      cmd,
      " ",
      paste(args, collapse = " "),
      " exited with status ",
      status,
      ":\n",
      paste(readLines(log, warn = FALSE), collapse = "\n"),
      call. = FALSE
    )
  }
  return(invisible(readLines(log, warn = FALSE)))
}

# Fixed identity and date for each git commit of a synthetic fixture.
git_env <- c(
  "GIT_AUTHOR_NAME=pbn-baseline",
  "GIT_AUTHOR_EMAIL=baseline@example.org",
  "GIT_AUTHOR_DATE=2026-12-02T12:00:00+0000",
  "GIT_COMMITTER_NAME=pbn-baseline",
  "GIT_COMMITTER_EMAIL=baseline@example.org",
  "GIT_COMMITTER_DATE=2026-12-02T12:00:00+0000"
)

git_commit <- function(home, message) {
  run("git", c("-C", shQuote(home), "add", "-A"))
  run(
    "git",
    c(
      "-C",
      shQuote(home),
      "-c",
      "commit.gpgsign=false",
      "commit",
      "-q",
      "-m",
      shQuote(message)
    ),
    env = git_env
  )
}

# Removes the volatile fields at every depth.
strip <- function(x) {
  if (is.list(x)) {
    at <- attributes(x)
    at[[".internal.selfref"]] <- NULL
    y <- lapply(x, strip)
    attributes(y) <- at
    k <- which(names(y) == "manifest")
    for (i in k) {
      if (is.list(y[[i]])) {
        keep <- !names(y[[i]]) %in% volatile_manifest
        m <- y[[i]]
        ma <- attributes(m)
        m <- m[keep]
        ma$names <- names(m)
        attributes(m) <- ma
        y[[i]] <- m
      }
    }
    return(y)
  }
  attr(x, ".internal.selfref") <- NULL
  return(x)
}

write_dput <- function(x, file) {
  con <- textConnection("lines", "w", local = TRUE)
  dput(x, con)
  close(con)
  writeLines(lines, file)
}

md5 <- function(files) {
  return(unname(tools::md5sum(files)))
}

# The outputs --------------------------------------------------------------

out_check_project <- function(home, dir) {
  f <- tryCatch(
    callr::r(
      function(h) {
        res <- NULL
        utils::capture.output(res <- pbn::check_project(h))
        return(as.data.frame(res))
      },
      args = list(home),
      libpath = .libPaths()
    ),
    error = function(e) e
  )
  file <- file.path(dir, "check_project.txt")
  if (inherits(f, "error")) {
    writeLines(paste("check_project() stopped:", conditionMessage(f)), file)
    return(invisible())
  }
  roots <- unique(c(home, normalizePath(home)))
  for (j in seq_along(f)) {
    if (is.character(f[[j]])) {
      for (r in roots) {
        f[[j]] <- gsub(r, "<HOME>", f[[j]], fixed = TRUE)
      }
    }
  }
  keys <- intersect(c("rule", "path", "status", "detail"), names(f))
  f <- f[do.call(order, unname(as.list(f[keys]))), , drop = FALSE]
  utils::write.csv(f, file, row.names = FALSE)
}

out_read_results <- function(version, home, dir) {
  rd <- file.path(home, paste0(version, "_results"))
  scenarios <- sort(list.dirs(rd, recursive = FALSE, full.names = FALSE))
  for (s in scenarios) {
    r <- pbn::read_results(version, s, home = home)
    write_dput(strip(r), file.path(dir, paste0("read_results_", s, ".txt")))
  }
  return(scenarios)
}

# One line per cell of each block: name, row, column, string.
out_txt <- function(names, version, home, dir) {
  vector_msg <- "returns a character vector, so col MUST be NULL"
  row_msg <- ", so it has no row "
  col_msg <- " has no column "
  lines <- character()
  for (n in names) {
    call_txt <- function(i, j) {
      tryCatch(
        pbn::txt(n, row = i, col = j, version = version, home = home),
        error = function(e) e
      )
    }
    first <- call_txt(1, 1)
    cols <- list(1L)
    if (inherits(first, "error") && grepl(vector_msg, conditionMessage(first), fixed = TRUE)) {
      cols <- list(NULL)
    }
    cells <- 0
    j <- if (is.null(cols[[1]])) NULL else 1L
    repeat {
      i <- 1L
      repeat {
        x <- call_txt(i, j)
        if (inherits(x, "error")) {
          m <- conditionMessage(x)
          if (grepl(row_msg, m, fixed = TRUE) || grepl(col_msg, m, fixed = TRUE)) {
            break
          }
          x <- paste0("ERROR: ", m)
        }
        lines <- c(
          lines,
          paste(n, i, if (is.null(j)) "NULL" else j, x, sep = "\t")
        )
        cells <- cells + 1
        i <- i + 1L
      }
      # A missing column, a column with no row, or the single column of a
      # character vector ends the block.
      if (is.null(j) || i == 1L) {
        break
      }
      j <- j + 1L
    }
    if (cells == 0) {
      stop("txt() gives no cell of the block ", n, ".", call. = FALSE)
    }
  }
  writeLines(lines, file.path(dir, "txt.txt"))
}

# A step that writes too few files. With --record it stops. With --compare it
# prints the log of the step, and the files it did not write are missing
# outputs, so the compare names them and exits 1.
step_failed <- function(what, err, missing, log) {
  msg <- paste0(
    what,
    if (inherits(err, "error")) paste0(" stopped: ", conditionMessage(err)) else "",
    if (length(missing) > 0) {
      paste0(" did not write ", paste(basename(missing), collapse = ", "))
    } else {
      ""
    }
  )
  if (record_mode) {
    stop(msg, call. = FALSE)
  }
  writeLines(utils::tail(log, 40))
  message(msg)
}

out_render <- function(version, home, dir) {
  res <- file.path(home, "manuscript", "built", version, "resources")
  stems <- sub("\\.qmd$", "", list.files(res, pattern = "\\.qmd$"))
  md <- file.path(res, paste0(stems, ".md"))
  unlink(md)
  err <- NULL
  log <- utils::capture.output(
    err <- tryCatch(pbn::render_built(version, home), error = function(e) e)
  )
  ok <- file.exists(md)
  if (inherits(err, "error") || !all(ok)) {
    step_failed("render_built()", err, md[!ok], log)
  }
  file.copy(md[ok], file.path(dir, paste0("render_md_", stems[ok], ".txt")))
  return(stems)
}

out_checklists <- function(version, home, dir) {
  res <- file.path(home, "manuscript", "built", version, "resources")
  old <- list.files(res, pattern = "^checklist_.*\\.md$", full.names = TRUE)
  unlink(old)
  err <- NULL
  log <- utils::capture.output(
    err <- tryCatch(
      pbn::make_checklists(version, home = home),
      error = function(e) e
    )
  )
  ok <- file.exists(old)
  if (inherits(err, "error") || !all(ok)) {
    step_failed("make_checklists()", err, old[!ok], log)
  }
  new <- list.files(res, pattern = "^checklist_.*\\.md$", full.names = TRUE)
  file.copy(new, file.path(dir, sub("\\.md$", ".txt", basename(new))))
}

# The fixtures -------------------------------------------------------------

check_study_inputs <- function(study, record_file, mode) {
  now <- paste0(md5(file.path(study, study_inputs)), "  ", study_inputs)
  if (mode == "record") {
    return(now)
  }
  was <- readLines(record_file)
  changed <- study_inputs[!now %in% was]
  if (length(changed) > 0 || length(was) != length(now)) {
    message("study inputs changed: ", paste(changed, collapse = ", "))
    quit(save = "no", status = 2)
  }
  return(now)
}

fixture_study <- function(study, dir) {
  home <- tempfile("study_")
  run("git", c("clone", "-q", shQuote(study), shQuote(home)))
  run("git", c("-C", shQuote(home), "checkout", "-q", study_commit))
  for (f in study_inputs) {
    ok <- file.copy(file.path(study, f), file.path(home, f), overwrite = TRUE)
    if (!ok) {
      stop("Cannot copy ", f, ".", call. = FALSE)
    }
  }
  out_check_project(home, dir)
  out_read_results(study_version, home, dir)
  blocks <- pbn::read_blocks(study_version, home)
  write_dput(strip(blocks), file.path(dir, "read_blocks.txt"))
  out_txt(names(blocks), study_version, home, dir)
  out_render(study_version, home, dir)
  out_checklists(study_version, home, dir)
  return(home)
}

new_synthetic <- function() {
  home <- tempfile("synthetic_")
  dir.create(home)
  utils::capture.output(pbn::create_project(home))
  run("Rscript", "v01_run.R", wd = home)
  run("git", c("-C", shQuote(home), "init", "-q", "-b", "main"))
  git_commit(home, "synthetic fixture")
  return(home)
}

fixture_synthetic_2026_12_02 <- function(dir) {
  home <- new_synthetic()
  out_check_project(home, dir)
  out_read_results("v01", home, dir)
  return(home)
}

fixture_synthetic_2026_11_17 <- function(dir) {
  home <- new_synthetic()
  yml <- file.path(home, "pbn.yml")
  l <- readLines(yml)
  if (sum(grepl("^extends:", l)) != 1) {
    stop("pbn.yml of create_project() has no single line extends:.", call. = FALSE)
  }
  writeLines(sub("^extends:.*$", "extends: house_2026_11_17", l), yml)
  git_commit(home, "extends house_2026_11_17")
  out_check_project(home, dir)
  return(home)
}

# The library of each child ------------------------------------------------

check_children <- function(own) {
  child <- run("Rscript", c("-e", shQuote("cat(find.package(\"pbn\"))")))
  if (!identical(paste(child, collapse = ""), own)) {
    stop("A child Rscript loads pbn from ", child, ", not ", own, ".", call. = FALSE)
  }
  # The R session of Quarto, started as render_built() starts it.
  probe <- tempfile("quarto_probe_")
  dir.create(probe)
  writeLines(
    c(
      "---",
      "format: md",
      "---",
      "",
      "```{r}",
      "cat(find.package(\"pbn\"), file = \"pbn_path.txt\")",
      "```"
    ),
    file.path(probe, "probe.qmd")
  )
  callr::r(
    function(q) system2(q, c("render", "probe.qmd"), stdout = FALSE, stderr = FALSE),
    args = list(unname(Sys.which("quarto"))),
    wd = probe
  )
  pf <- file.path(probe, "pbn_path.txt")
  quarto_pbn <- if (file.exists(pf)) readLines(pf, warn = FALSE) else "<nothing>"
  if (!identical(paste(quarto_pbn, collapse = ""), own)) {
    stop("The R session of Quarto loads pbn from ", quarto_pbn, ", not ", own, ".", call. = FALSE)
  }
  cat("children: Rscript and Quarto load pbn from", own, "\n")
}

# Compare ------------------------------------------------------------------

compare_synthetic <- function(base, new, fixture) {
  a <- list.files(base)
  b <- list.files(new)
  bad <- character()
  for (f in setdiff(a, b)) {
    bad <- c(bad, paste0(fixture, "/", f, ": missing"))
  }
  for (f in setdiff(b, a)) {
    bad <- c(bad, paste0(fixture, "/", f, ": new"))
  }
  for (f in intersect(a, b)) {
    if (md5(file.path(base, f)) != md5(file.path(new, f))) {
      bad <- c(bad, paste0(fixture, "/", f, ": differs"))
      system2("diff", c("-u", shQuote(file.path(base, f)), shQuote(file.path(new, f))))
    }
  }
  return(bad)
}

compare_study <- function(record_file, new) {
  was <- readLines(record_file)
  was_md5 <- sub("  .*$", "", was)
  names(was_md5) <- sub("^[^ ]*  ", "", was)
  files <- list.files(new)
  now <- md5(file.path(new, files))
  names(now) <- sub("\\.txt$", "", files)
  bad <- character()
  for (o in setdiff(names(was_md5), names(now))) {
    bad <- c(bad, paste0("study/", o, ": missing"))
  }
  for (o in setdiff(names(now), names(was_md5))) {
    bad <- c(bad, paste0("study/", o, ": new, see ", file.path(new, paste0(o, ".txt"))))
  }
  for (o in intersect(names(now), names(was_md5))) {
    if (now[[o]] != was_md5[[o]]) {
      bad <- c(bad, paste0("study/", o, ": differs, see ", file.path(new, paste0(o, ".txt"))))
    }
  }
  return(bad)
}

# Main ---------------------------------------------------------------------

main <- function() {
  args <- parse_args(commandArgs(TRUE))
  record_mode <<- args$mode == "record"
  base <- file.path(script_dir(), "baseline")
  if (!is.null(args$lib)) {
    .libPaths(c(args$lib, .libPaths()))
  }
  Sys.setenv(R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep))
  suppressPackageStartupMessages(library(pbn))
  own <- find.package("pbn")
  cat("pbn", as.character(utils::packageVersion("pbn")), "from", own, "\n")
  cat("out:", args$out, "\n")
  inputs <- check_study_inputs(
    args$study,
    file.path(base, "study_inputs.md5"),
    args$mode
  )
  check_children(own)

  fixtures <- c("study", "synthetic_2026_12_02", "synthetic_2026_11_17")
  dirs <- file.path(args$out, fixtures)
  names(dirs) <- fixtures
  for (d in dirs) {
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
  }
  fixture_study(args$study, dirs[["study"]])
  fixture_synthetic_2026_12_02(dirs[["synthetic_2026_12_02"]])
  fixture_synthetic_2026_11_17(dirs[["synthetic_2026_11_17"]])

  study_files <- list.files(dirs[["study"]])
  study_md5 <- paste0(
    md5(file.path(dirs[["study"]], study_files)),
    "  ",
    sub("\\.txt$", "", study_files)
  )

  if (args$mode == "record") {
    dir.create(base, showWarnings = FALSE)
    for (fx in fixtures[-1]) {
      unlink(file.path(base, fx), recursive = TRUE)
      dir.create(file.path(base, fx))
      file.copy(list.files(dirs[[fx]], full.names = TRUE), file.path(base, fx))
    }
    writeLines(study_md5, file.path(base, "study.md5"))
    writeLines(inputs, file.path(base, "study_inputs.md5"))
    cat("recorded", length(study_files), "study outputs and the synthetic outputs in", base, "\n")
    return(0L)
  }

  bad <- compare_study(file.path(base, "study.md5"), dirs[["study"]])
  for (fx in fixtures[-1]) {
    bad <- c(bad, compare_synthetic(file.path(base, fx), dirs[[fx]], fx))
  }
  if (length(bad) > 0) {
    cat("DIFFERENT:\n", paste0("  ", bad, "\n"), sep = "")
    return(1L)
  }
  n <- length(study_files) + sum(lengths(lapply(dirs[-1], list.files)))
  cat("EQUAL: all", n, "outputs are equal to the record.\n")
  return(0L)
}

status <- tryCatch(main(), error = function(e) {
  message("baseline.R stopped: ", conditionMessage(e))
  3L
})
quit(save = "no", status = status)
