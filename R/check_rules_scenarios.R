# The project rules about scenarios: the assertions that save_results()
# writes, the manuscript that MUST read the real results only, and the names
# of the output of fake data. The rules of the one version counter of the
# manuscripts are here too: built_has_run and manual_not_ahead.

rule_scenario_checks <- function(path) {
  rule <- "scenario_checks"
  entries <- newest_only(path, project_entries(path))
  files <- entries[
    grepl("^results/v[0-9]{3}/[^/]+/check\\.csv$", entries) &
      !dir.exists(file.path(path, entries))
  ]
  out <- list()
  for (f in files) {
    found <- tryCatch(
      utils::read.csv(file.path(path, f), stringsAsFactors = FALSE),
      error = function(e) return(NULL)
    )
    fault <- check_csv_fault(found)
    if (!is.null(fault)) {
      out[[f]] <- project_row(rule, "FAIL", f, paste0(f, ": ", fault))
      next
    }
    bad <- !found$pass %in% TRUE
    if (any(bad)) {
      what <- if ("assertion" %in% names(found)) {
        found$assertion[bad]
      } else {
        paste("row", which(bad))
      }
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(f, ": these assertions failed: ", paste(what, collapse = "; "))
      )
    }
  }
  return(bind_rows(out))
}

# Why the content `found` of a check.csv checks nothing: R could not read the
# file, so `found` is not a data.frame, it has no column pass, or it has no
# row. NULL for a file with assertions. The rule scenario_checks and verify()
# share it, so verify() finds the fault also with the rule at `off`.
check_csv_fault <- function(found) {
  if (!is.data.frame(found) || !"pass" %in% names(found)) {
    return("R cannot read a column pass in it")
  }
  if (nrow(found) == 0) {
    return("it holds no assertion")
  }
  return(NULL)
}

# A file or a folder of a draft manuscript/built/vNNN_mKK/, or that folder
# itself.
built_version_pattern <- "^manuscript/built/(v[0-9]{3})_m[0-9]{2}(/.*)?$"

# The number NNN of each version vNNN at the start of `x`, such as 17 for
# "v017_run.R" or "v017_m01_AB.docx".
version_number <- function(x) {
  return(as.integer(substr(x, 2, 4)))
}

# The rule built_reads_source: in a one-file version, see
# is_one_file_version(), with the results/vNNN/real/blocks.qs2 of
# import_blocks(), the newest draft reads that file. The rule applies to the
# newest version only, and to no other project. It reads text and no code, so it
# does not matter which function reads a file. In the .qmd and .R files of
# resources/, at least one piece of text MUST be the path of that file from
# resources/, character for character, where Quarto runs the code. Each other
# piece that holds .qs2 fails, and so does the text read_results, because the
# results of this computer are fake. A comment counts too. Blocks from pages of
# fake data fail the draft.
rule_built_reads_source <- function(path) {
  rule <- "built_reads_source"
  version <- newest_version(path)
  none <- project_row(rule, "FAIL", character(0), character(0))
  if (length(version) == 0 || !is_one_file_version(version, path)) {
    return(none)
  }
  real <- paste0("results/", version, "/real/", blocks_qs2_file)
  draft <- newest_draft(path, version)
  if (!file.exists(file.path(path, real)) || length(draft) == 0) {
    return(none)
  }
  right <- paste0("../../../../", real)
  texts <- draft_texts(path, draft)
  bad <- texts[texts$text != right, , drop = FALSE]
  return(rbind(
    project_row(
      rule,
      "FAIL",
      bad$file,
      paste0(
        bad$file,
        ":",
        bad$line,
        ": ",
        encodeString(bad$text, quote = "\""),
        " is not ",
        encodeString(right, quote = "\""),
        ", the real blocks of the server",
        recycle0 = TRUE
      )
    ),
    if (!right %in% texts$text) {
      project_row(
        rule,
        "FAIL",
        draft,
        paste0(
          draft,
          ": no file of resources/ names ",
          encodeString(right, quote = "\""),
          ", the real blocks of the server"
        )
      )
    },
    if (isTRUE(stamp_in_file(file.path(path, real))[["fake"]])) {
      project_row(
        rule,
        "FAIL",
        draft,
        paste0(
          draft,
          ": ",
          real,
          " comes from the pages of fake data of pbn::export_blocks(), so the ",
          "numbers of the draft are fake"
        )
      )
    }
  ))
}

# The newest draft manuscript/built/vNNN_mKK of the version `version` of the
# project in `path`, relative to `path`, or character(0) without one.
newest_draft <- function(path, version) {
  found <- list.files(
    file.path(path, "manuscript/built"),
    pattern = paste0("^", version, "_m[0-9]{2}$")
  )
  newest <- utils::tail(sort(found, method = "radix"), 1)
  return(paste0("manuscript/built/", newest, recycle0 = TRUE))
}

# The .qmd and .R files in resources/ of the draft `draft` of the project in
# `path`, at any depth and hidden files too, relative to `path`. The case of the
# extension does not matter. writeit::render_built() renders no .Rmd file, so
# such a file does not count.
draft_sources <- function(path, draft) {
  files <- list.files(
    file.path(path, draft, "resources"),
    pattern = "\\.(qmd|R)$",
    recursive = TRUE,
    all.files = TRUE,
    ignore.case = TRUE
  )
  return(paste0(draft, "/resources/", files, recycle0 = TRUE))
}

# Each piece of text of the files of draft_sources() of the draft `draft` that holds .qs2 or read_results, as a data.frame with `file`, relative
# to `path`, `line` and `text`. A piece with .qs2 is a whole run of characters
# without a space or a quote, such as blocks.qs2.bak. The files are those on the
# disk, because git can ignore one that the draft reads.
draft_texts <- function(path, draft) {
  rows <- lapply(draft_sources(path, draft), function(f) {
    lines <- readLines(file.path(path, f), warn = FALSE, encoding = "UTF-8")
    found <- regmatches(
      lines,
      gregexpr(
        "[^\\s\"'`]*\\.qs2[^\\s\"'`]*|read_results",
        lines,
        perl = TRUE,
        ignore.case = TRUE
      )
    )
    line <- rep(seq_along(lines), lengths(found))
    return(data.frame(
      file = rep(f, length(line)),
      line = line,
      text = as.character(unlist(found))
    ))
  })
  none <- data.frame(
    file = character(0),
    line = integer(0),
    text = character(0)
  )
  return(do.call(rbind, c(list(none), rows)))
}

# The rule built_has_run: each draft manuscript/built/vNNN_mKK/ has the run
# script vNNN_run.R at the top level.
rule_built_has_run <- function(path) {
  rule <- "built_has_run"
  entries <- project_entries(path)
  drafts <- unique(sub(
    "^(manuscript/built/v[0-9]{3}_m[0-9]{2})/.*$",
    "\\1",
    entries[grepl(built_version_pattern, entries)]
  ))
  run <- paste0(
    sub(built_version_pattern, "\\1", drafts),
    "_run.R",
    recycle0 = TRUE
  )
  missing <- !run %in% run_scripts(path)
  return(project_row(
    rule,
    "FAIL",
    drafts[missing],
    paste0(drafts[missing], ": there is no ", run[missing], recycle0 = TRUE)
  ))
}

# The files manuscript/manual/vNNN_mKK_<INITIALS>.docx of the project in `path`
# whose names match manual_pattern. manual_manuscript_names fails the other
# names.
manual_files <- function(path) {
  entries <- project_entries(path)
  return(entries[
    dirname(entries) == "manuscript/manual" &
      grepl(manual_pattern, basename(entries)) &
      !dir.exists(file.path(path, entries))
  ])
}

# The versions vNNN of the files of manual_files(), sorted.
manual_versions <- function(path) {
  versions <- unique(substr(basename(manual_files(path)), 1, 4))
  return(sort(versions, method = "radix"))
}

# The rule manual_not_ahead: each file vNNN_mKK_<INITIALS>.docx is an edit of a
# draft of the run version NNN, so NNN is at most the newest run version.
# Without a run script there is nothing to compare.
rule_manual_not_ahead <- function(path) {
  rule <- "manual_not_ahead"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(
      rule,
      "PASS",
      "",
      "there is no vNNN_run.R, so nothing to compare"
    ))
  }
  newest <- max(version_number(runs))
  files <- manual_files(path)
  n <- version_number(basename(files))
  ahead <- n > newest
  return(project_row(
    rule,
    "FAIL",
    files[ahead],
    sprintf(
      "manual v%03d is ahead of the newest run v%03d: there is no v%03d_run.R",
      n[ahead],
      newest,
      n[ahead]
    )
  ))
}

# The main files and the supplements of manual_files() in the project in
# `path`. A main file is vNNN_mKK_<INITIALS>.docx, and a supplement is
# vNNN_mKK_<INITIALS>_si.docx. A file with another suffix is neither.
manual_main_files <- function(path) {
  files <- manual_files(path)
  return(files[!grepl("_[a-z0-9]+\\.docx$", basename(files))])
}

manual_si_files <- function(path) {
  files <- manual_files(path)
  return(files[grepl("_si\\.docx$", basename(files))])
}

# The rule manual_has_supplement: each main file vNNN_mKK_X.docx of the newest
# manual version NNN in manuscript/manual/ has a supplement vMMM_mKK_Y_si.docx with
# MMM at or below NNN, whatever the initials Y. An older manual cannot change,
# so the rule does not read it.
rule_manual_has_supplement <- function(path) {
  rule <- "manual_has_supplement"
  main <- manual_main_files(path)
  n <- version_number(basename(main))
  main <- main[n %in% max(n, 0L)]
  n <- version_number(basename(main))
  si <- version_number(basename(manual_si_files(path)))
  bad <- main[vapply(n, function(x) return(!any(si <= x)), logical(1))]
  return(project_row(
    rule,
    "FAIL",
    bad,
    sprintf(
      paste0(
        "%s: there is no supplement manuscript/manual/vMMM_mKK_<INITIALS>_si.docx ",
        "of any initials with MMM at or below %s"
      ),
      bad,
      substr(basename(bad), 2, 4)
    )
  ))
}

# The rule manual_si_has_main: each
# supplement vNNN_mKK_X_si.docx of manuscript/manual/ has the main file
# vNNN_mKK_X.docx, with the same version and the same initials.
rule_manual_si_has_main <- function(path) {
  rule <- "manual_si_has_main"
  si <- manual_si_files(path)
  main <- sub("_si\\.docx$", ".docx", si)
  bad <- !main %in% manual_main_files(path)
  return(project_row(
    rule,
    "FAIL",
    si[bad],
    paste0(si[bad], ": there is no main file ", main[bad], recycle0 = TRUE)
  ))
}

# The rule fake_data_names: in results/vNNN/<scenario>/output/, the name of each
# file starts with fake_data_ when the values of the scenario are fake, and no
# name does otherwise. An external item holds no value, so it has no prefix. A
# file with the prefix anywhere else fails too, but not the copies in a draft
# folder of manuscript/built/.
rule_fake_data_names <- function(path) {
  rule <- "fake_data_names"
  entries <- project_entries(path, ignore = character(0))
  files <- entries[!dir.exists(file.path(path, entries))]
  files <- files[!grepl(built_version_pattern, files)]
  folder <- sub(scenario_output_pattern, "\\1", files)
  inside <- grepl(scenario_output_pattern, files)
  folders <- unique(folder[inside])
  fake <- folders[vapply(
    file.path(path, folders),
    holds_fake_values,
    logical(1)
  )]
  prefixed <- startsWith(basename(files), "fake_data_")
  no_prefix <- files[inside & folder %in% fake & !prefixed]
  no_prefix <- no_prefix[!is_external_item(no_prefix, files)]
  outside <- files[prefixed & !(inside & folder %in% fake)]
  return(rbind(
    project_row(
      rule,
      "FAIL",
      no_prefix,
      paste0(
        no_prefix,
        ": it is output of fake data, so its name MUST start with fake_data_",
        recycle0 = TRUE
      )
    ),
    project_row(
      rule,
      "FAIL",
      outside,
      paste0(
        outside,
        ": a name that starts with fake_data_ is for the output of a ",
        "scenario with fake data only",
        recycle0 = TRUE
      )
    )
  ))
}

# A file in the output folder of a scenario, with the folder of the scenario.
scenario_output_pattern <- "^(results/v[0-9]{3}/[^/]+)/output/.*$"

# TRUE when the values of the scenario folder `folder` are fake: `fake` of the
# stamp of its blocks.qs2, or of the manifest of its results.qs2. Without both,
# each scenario but "real" is fake.
holds_fake_values <- function(folder) {
  stamp <- stamp_in_file(file.path(folder, blocks_qs2_file))
  fake <- c(stamp[["fake"]], results_manifest(folder)[["fake"]])
  if (length(fake) == 0) {
    return(basename(folder) != "real")
  }
  return(isTRUE(fake[1]))
}

# The stamp of the blocks.qs2 `file`, or NULL without a file that R can read.
stamp_in_file <- function(file) {
  if (!file.exists(file)) {
    return(NULL)
  }
  values <- tryCatch(qs2::qs_read(file), error = function(e) return(NULL))
  return(blocks_stamp_of(values))
}

# The stamp that writeit gives the values `values` of a blocks.qs2, or NULL.
blocks_stamp_of <- function(values) {
  return(attr(values, "writeit_blocks", exact = TRUE))
}

# TRUE for each file of `x` that belongs to a writeit::external(): the note
# <name>_external.txt, or the image <name>.<extension> beside it.
is_external_item <- function(x, files) {
  note <- paste0(sub("\\.[^./]+$", "", x), "_external.txt")
  return(endsWith(x, "_external.txt") | note %in% files)
}

# The rule real_results_are_fake: a finding for the
# results/vNNN/real/results.qs2 of the newest version, see newest_only(),
# whose manifest has fake TRUE. The
# run of such results had initialize_project(fake_real_data = TRUE), so its
# numbers are not the numbers of the real data.
rule_real_results_are_fake <- function(path) {
  rule <- "real_results_are_fake"
  entries <- newest_only(path, project_entries(path))
  files <- entries[grepl("^results/v[0-9]{3}/real/results\\.qs2$", entries)]
  out <- list()
  for (f in files) {
    m <- tryCatch(
      qs2::qs_read(file.path(path, f))$manifest,
      error = function(e) return(NULL)
    )
    if (isTRUE(m[["fake"]])) {
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(
          f,
          ": the real results come from fake real data, because the run had ",
          "fake_real_data = TRUE. They are not the numbers of the real data"
        )
      )
    }
  }
  return(bind_rows(out))
}

# The rule results_current: a finding for each
# results/vNNN/<scenario>/results.qs2 of the newest version on the disk, see
# newest_results_on_disk(), whose manifest names other code than the files on
# the disk now: source_md5 for the functions folder, and run_script_md5 for the
# run script. first_changed_file() only names the file. The rule keeps only the
# manifest of results.qs2, and never reads a file results_gitexclude.qs2, which
# MAY hold data for each person. A file that qs2 cannot read, or a manifest
# without md5 values, gives no finding here, because results_contract checks
# the shape.
rule_results_current <- function(path) {
  rule <- "results_current"
  files <- newest_results_on_disk(path)
  out <- list()
  for (f in files) {
    version <- sub("^results/(v[0-9]{3})/.*$", "\\1", f)
    recorded <- recorded_md5(results_manifest(dirname(file.path(path, f))))
    if (!is_data_md5(recorded)) {
      next
    }
    now <- source_md5(path, version)
    if (!identical(by_name(recorded), by_name(now))) {
      first <- first_changed_file(recorded, now)
      out[[f]] <- project_row(
        rule,
        "FAIL",
        f,
        paste0(
          f,
          ": the results of the scenario ",
          basename(dirname(f)),
          " come from other code than the files on the disk now. The first ",
          "file that differs is ",
          first
        )
      )
    }
  }
  return(bind_rows(out))
}

# The results/vNNN/<scenario>/results.qs2 files of the newest version of
# the project in `path`, relative to `path`, as list.files() finds them on
# the disk. git does not decide: a file that git ignores is there too. A
# project without a version has none.
newest_results_on_disk <- function(path) {
  newest <- newest_version(path)
  if (length(newest) == 0) {
    return(character(0))
  }
  folder <- paste0("results/", newest)
  scenarios <- list.files(file.path(path, folder))
  files <- file.path(folder, scenarios, "results.qs2", fsep = "/")
  keep <- file.exists(file.path(path, files)) &
    !dir.exists(file.path(path, files))
  return(sort(files[keep], method = "radix"))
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

# The named md5 values `x` sorted by name in the C locale. Two values of
# one name keep their order.
by_name <- function(x) {
  return(x[order(names(x), method = "radix")])
}

# The first path, in the C locale, of the named md5 values `recorded` and
# `now` that is in one of them only, that comes twice in one of them, or
# that has two different md5 values. Empty when there is no such path.
first_changed_file <- function(recorded, now) {
  both <- intersect(names(now), names(recorded))
  changed <- c(
    setdiff(union(names(now), names(recorded)), both),
    names(recorded)[duplicated(names(recorded))],
    names(now)[duplicated(names(now))],
    both[now[both] != recorded[both]]
  )
  return(utils::head(sort(changed, method = "radix"), 1))
}
