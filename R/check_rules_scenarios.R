# The rules of check_all() on scenarios: the assertions that save_results() writes, the
# draft of a one-file version, and the names of the output of fake data.

rule_scenario_checks <- function(path, files) {
  rule <- "scenario_checks"
  out <- list()
  for (f in newest_scenario_files(path, files, "check.csv")) {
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

# The rule built_reads_source, for what built_reads_own_version of writeit does not see.
# It reads text and no code, so it does not matter which function reads a file, and a
# comment counts too:
# - The files of resources/ of the newest draft hold no text read_results. That function
#   of pbn reads a results file, and the record of writeit::render_built() does not show
#   whether its numbers are fake.
# - In a one-file version, see is_one_file_version(), with the results/vNNN/real/blocks.qs2
#   of import_blocks(), the newest draft of the newest version reads that file, see
#   real_blocks_rows().
rule_built_reads_source <- function(path, files) {
  rule <- "built_reads_source"
  draft <- newest_draft(path)
  if (length(draft) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  texts <- draft_texts(path, draft)
  bad <- texts[tolower(texts$text) == "read_results", , drop = FALSE]
  return(rbind(
    project_row(
      rule,
      "FAIL",
      bad$file,
      paste0(
        bad$file,
        ":",
        bad$line,
        ": read_results() reads a results file, and nothing shows whether its ",
        "numbers are fake",
        recycle0 = TRUE
      )
    ),
    real_blocks_rows(path, files$newest)
  ))
}

# The findings of built_reads_source on the newest draft of the version `version`, when it
# is a one-file version with imported real blocks. In the .qmd and .R files of resources/,
# at least one piece of text MUST be the path of that file from resources/, character for
# character, where Quarto runs the code. Each other piece that holds .qs2 fails, also in an
# .Rmd file. Blocks from pages of fake data fail the draft.
real_blocks_rows <- function(path, version) {
  rule <- "built_reads_source"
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
  texts <- texts[tolower(texts$text) != "read_results", , drop = FALSE]
  bad <- texts[texts$text != right, , drop = FALSE]
  # writeit::render_built() renders no .Rmd file, so the right path does not count there.
  rendered <- texts$text[!grepl("\\.Rmd$", texts$file, ignore.case = TRUE)]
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
    if (!right %in% rendered) {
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

# The .qmd, .Rmd and .R files in resources/ of the draft `draft` of the project in
# `path`, at any depth and hidden files too, relative to `path`. The case of the
# extension does not matter. These are the extensions that built_reads_own_version of
# writeit reads.
draft_sources <- function(path, draft) {
  files <- list.files(
    file.path(path, draft, "resources"),
    pattern = "\\.(qmd|Rmd|R)$",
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

# The rule fake_data_names: in results/vNNN/<scenario>/output/, the name of each
# file starts with fake_data_ when the values of the scenario are fake, and no
# name does otherwise. An external item holds no value, so it has no prefix. A
# file with the prefix anywhere else fails too, but not the copies in a draft
# folder of manuscript/built/.
rule_fake_data_names <- function(path, files) {
  rule <- "fake_data_names"
  entries <- files$entries
  # git ignores the output of fake data, so the rule reads the disk too.
  files <- union(
    entries[!dir.exists(file.path(path, entries))],
    output_files(path, files$newest)
  )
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
rule_real_results_are_fake <- function(path, files) {
  rule <- "real_results_are_fake"
  found <- newest_scenario_files(path, files, "results.qs2")
  out <- list()
  for (f in found[basename(dirname(found)) == "real"]) {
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
