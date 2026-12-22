# The rule no_nonum_outputs of check_all().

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
