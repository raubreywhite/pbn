# The rule no_nonum_outputs of check_project().

display_nonum_pattern <- "^nonum_"

# The newest run version vNNN of the files `files`, or NA without a run
# script.
display_newest_run <- function(files) {
  runs <- files[grepl(run_script_pattern, files)]
  if (length(runs) == 0) {
    return(NA_character_)
  }
  return(sprintf("v%03d", max(version_number(runs))))
}

# The files of `files` in the output folders of the run version `version`,
# as a data.frame: `file`, its path; and `name`, its name without the prefix
# fake_data_.
display_output_files <- function(files, version) {
  out <- files[startsWith(files, paste0("results/", version, "/"))]
  out <- out[grepl(scenario_output_pattern, out)]
  return(data.frame(file = out, name = sub("^fake_data_", "", basename(out))))
}

# The rule no_nonum_outputs. It fails each
# output file of the newest run version whose name starts with nonum_, after
# the prefix fake_data_. It also fails each sheet nonum_ of another .xlsx
# output file. The prefix matches in any case, such as Nonum_ or NONUM_,
# because lower_case_names does not read sheet names. The rule is locked, so it
# reads the folders of ignore too. It does not read the copies in the drafts of
# manuscript/built/.
rule_no_nonum_outputs <- function(path) {
  entries <- project_entries(path, ignore = character(0))
  files <- entries[!dir.exists(file.path(path, entries))]
  outputs <- display_output_files(files, display_newest_run(files))
  nonum <- grepl(display_nonum_pattern, outputs$name, ignore.case = TRUE)
  books <- outputs$file[
    !nonum & grepl("\\.xlsx$", outputs$name, ignore.case = TRUE)
  ]
  sheets <- lapply(books, function(f) {
    s <- xlsx_sheets(file.path(path, f))
    s <- s[grepl(display_nonum_pattern, s, ignore.case = TRUE)]
    return(data.frame(file = rep(f, length(s)), sheet = as.character(s)))
  })
  sheets <- do.call(
    rbind,
    c(list(data.frame(file = character(0), sheet = character(0))), sheets)
  )
  bad <- outputs$file[nonum]
  return(rbind(
    project_row(
      "no_nonum_outputs",
      "FAIL",
      bad,
      paste0(bad, ": the output name starts with nonum_", recycle0 = TRUE)
    ),
    project_row(
      "no_nonum_outputs",
      "FAIL",
      sheets$file,
      paste0(
        sheets$file,
        ": the sheet \"",
        sheets$sheet,
        "\" starts with nonum_",
        recycle0 = TRUE
      )
    )
  ))
}

# The sheet names of the .xlsx file `file`, from xl/workbook.xml, or NULL
# when the file is not a zip file with xl/workbook.xml.
xlsx_sheets <- function(file) {
  tmp <- tempfile("pbn_xlsx")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  got <- suppressWarnings(tryCatch(
    utils::unzip(file, files = "xl/workbook.xml", exdir = tmp),
    error = function(e) return(character(0))
  ))
  xml_file <- file.path(tmp, "xl", "workbook.xml")
  if (length(got) == 0 || !file.exists(xml_file)) {
    return(NULL)
  }
  xml <- paste(
    readLines(xml_file, warn = FALSE, encoding = "UTF-8"),
    collapse = "\n"
  )
  tags <- regmatches(
    xml,
    gregexpr("<([A-Za-z0-9]+:)?sheet\\s[^>]*>", xml, perl = TRUE)
  )[[1]]
  names <- sub("^.*\\sname=([\"'])(.*?)\\1.*$", "\\2", tags, perl = TRUE)
  return(xml_decode(names))
}

# The text `x` of an XML attribute with its character references decoded.
xml_decode <- function(x) {
  x <- gsub("&lt;", "<", x, fixed = TRUE)
  x <- gsub("&gt;", ">", x, fixed = TRUE)
  x <- gsub("&quot;", "\"", x, fixed = TRUE)
  x <- gsub("&apos;", "'", x, fixed = TRUE)
  pattern <- "&#([0-9]+|x[0-9A-Fa-f]+);"
  refs <- regmatches(x, gregexpr(pattern, x))
  regmatches(x, gregexpr(pattern, x)) <- lapply(refs, function(r) {
    hex <- startsWith(r, "&#x")
    num <- ifelse(hex, substr(r, 4, nchar(r) - 1), substr(r, 3, nchar(r) - 1))
    code <- ifelse(hex, strtoi(num, 16L), strtoi(num, 10L))
    return(vapply(code, intToUtf8, character(1)))
  })
  x <- gsub("&amp;", "&", x, fixed = TRUE)
  return(x)
}
