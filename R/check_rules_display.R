# The rules no_nonum_outputs and fake_displays of check_all().

display_nonum_pattern <- "^nonum_"

# The rule no_nonum_outputs. It fails each
# output file of the newest run version whose name starts with nonum_, after
# the prefix fake_data_. It also fails each sheet nonum_ of another .xlsx
# output file. The prefix matches in any case, such as Nonum_ or NONUM_,
# because lower_case_names does not read sheet names. The rule is locked, so it
# reads the folders of ignore too. It does not read the copies in the drafts of
# manuscript/built/.
rule_no_nonum_outputs <- function(path, files) {
  file <- output_files(path, files$newest)
  outputs <- data.frame(
    file = file,
    name = sub("^fake_data_", "", basename(file))
  )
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

# The rule fake_displays. When the blocks declare a figure or a table, one results folder of
# fake data or more has the output that make_outputs() drew. drawings_current checks that
# this output is complete and new. git ignores the results of fake data, so a clone has none.
rule_fake_displays <- function(path, files) {
  rule <- "fake_displays"
  version <- files$newest
  if (declared_displays(path) == 0) {
    return(project_row(
      rule,
      "SKIP",
      "",
      paste(blocks_r_file, "declares no figure and no table")
    ))
  }
  results <- newest_scenario_files(path, files, "results.qs2")
  folders <- dirname(results)
  fake <- vapply(file.path(path, folders), holds_fake_values, logical(1))
  folders <- folders[fake]
  if (length(folders) == 0) {
    return(project_row(
      rule,
      "SKIP",
      "",
      paste(
        "there are no results of fake data, as in a clone or after a run of the",
        "scenario real alone"
      )
    ))
  }
  drawn <- vapply(
    file.path(path, folders),
    function(f) {
      return(
        file.exists(file.path(f, drawn_record)) &&
          length(list.files(file.path(f, output_folder))) > 0
      )
    },
    logical(1)
  )
  none <- !any(drawn)
  return(project_row(
    rule,
    "FAIL",
    paste0("results/", version)[none],
    paste0(
      "results/",
      version,
      ": ",
      blocks_r_file,
      " declares a figure or a table, and no results folder of fake data has output. ",
      "The folders are: ",
      paste(basename(folders), collapse = ", ")
    )[none]
  ))
}

# The number of figures and tables that manuscript/blocks.R of the project in `path`
# declares. 0 without a file that R can parse, which blocks_list of writeit finds.
declared_displays <- function(path) {
  file <- file.path(path, blocks_r_file)
  if (!file.exists(file)) {
    return(0L)
  }
  declares <- list(
    quote(writeit::figure),
    quote(writeit::table_sheet),
    quote(writeit::external)
  )
  found <- find_calls(parse_or_null(file), function(cl) {
    return(any(vapply(declares, identical, logical(1), cl[[1]])))
  })
  return(length(found))
}
