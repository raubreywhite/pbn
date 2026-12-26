#' Take the blocks off a server as text, and read them back
#'
#' `export_blocks()` prints the raw value of each block as R code, in pages
#' with a checksum. `import_blocks()` reads the captured pages into
#' `results/<version>/real/blocks.qs2`, with the stamp of writeit.
#'
#' @param version The version, for example `"v001"`. For `export_blocks()`,
#'   the default `NULL` is the version of the last [initialize_project()]
#'   in this R session.
#' @param home The project folder. The default `"."` is the working folder.
#' @param hex `TRUE` prints the pages compressed, as lines of hex with a
#'   checksum each. The default `FALSE` prints the pages as text.
#' @param max_numbers The most numbers of the raw value of one block without
#'   a warning, as for [show_blocks()].
#' @param width The most characters of one line of hex. The default is the
#'   width of the console, which RStudio keeps up to date. A narrower line
#'   does not wrap on the screen, so the reader of the screen sees one line
#'   of hex as one row. It MUST be 27 or more. The header line has about
#'   85 characters and is not cut.
#' @details
#' ## export_blocks()
#'
#' `export_blocks()` runs on the server, after the file of [to_one_file()].
#' It needs [initialize_project()] in this R session, and it reads the
#' blocks and the real results as [show_blocks()] does. For each block, it
#' prints the raw value of `blocks.qs2`, without its formatter. It leaves out
#' the pointer of a data.table, because R cannot write one as text.
#' `import_blocks()` makes the pointer again, so each table comes back as it was,
#' also a table in a list.
#'
#' The text of block `k` is the output of base R `dput()` for a list. The
#' list holds one element: the raw value, with the name of the block. The
#' `control` of
#' `dput()` is `c("keepNA", "keepInteger", "niceNames", "showAttributes",
#' "digits17")`. With `"digits17"`, each number has up to 17 significant digits,
#' which name one double.
#'
#' Each page has at most 35 lines: a header line and at most 34 lines of
#' text. The header line is
#' `pbn-blocks <version> run <run date> export <e> block <k>/<n> page <p>/<P> md5 <m>`.
#' The run date is that of [show_block()]. `<e>` is the first 8 hex characters
#' of the md5 of the text of all pages, with the session information. So the
#' pages of two exports of one day have other header lines, unless all their
#' text is the same. `<m>` is the first 8 hex
#' characters of [tools::md5sum()] of the text lines of the page. pbn takes
#' them without trailing white space, joined by `"\n"`, with no final
#' newline. An empty line follows each page.
#'
#' When the real results have `fake` `TRUE` in their manifest,
#' each header line ends with the token ` fake`. Examples are a run of a
#' one-file project on this computer, see [initialize_project()]. The pages
#' of real data have no token.
#'
#' After the blocks come the pages of the session information. Their header
#' line is
#' `pbn-session <version> run <run date> export <e> page <p>/<P> md5 <m>`,
#' and the token ` fake` as above. The text is the output of `dput()` of a list
#' with these elements:
#' - `pbn_version`, `r_version`, `run_date`, `version`, `scenario`, `source_md5`,
#'   `run_script_md5` and `packages` of the manifest of the real results, see
#'   [save_results()].
#' - `stamp`, the stamp of the values, see [writeit::blocks_stamp()].
#' - `values_md5`, the md5 of the text of all blocks.
#' - `platform`, `sysname` and `running` of the R session of the export.
#'
#' Before the first page, `export_blocks()` prints a line that starts with
#' `Warning:` for each block whose raw value holds more than `max_numbers`
#' numbers, as [show_blocks()] does. `import_blocks()` ignores these lines.
#'
#' Each number of a raw value leaves the server. pbn does not check them for
#' disclosure. A small count, such as one person with an attribute, MAY
#' leave the server. A combination of attributes that identifies a person
#' MUST NOT. The person who exports the blocks judges the combinations.
#'
#' ## export_blocks(hex = TRUE)
#'
#' With `hex = TRUE`, `export_blocks()` compresses the same pages with xz,
#' see [memCompress()], and prints the bytes as lowercase hex. Use it when
#' a person or OCR reads the pages from the screen, because it prints about
#' one eighth of the lines. The first line is the header line
#' `pbn-hex <version> run <run date> bytes <b> lines <n> md5 <m>`. `<b>` is
#' the count of bytes, `<n>` the count of lines of hex, and `<m>` the md5
#' of all the hex characters, joined with no separator. Each line of hex is
#' `<i> <s> <hex>`: the line number with at least 4 digits, the checksum with 5
#' digits, and as many hex characters as fit in `width`. The checksum is the sum of each
#' hex digit times its position in the line, modulo 65521. The hex has
#' only digits and the letters a to f, because OCR confuses the letter O
#' with 0 and B with 8.
#'
#' ## import_blocks()
#'
#' Copy or type the pages from the screen of the server into
#' `results/<version>/real/export_blocks.txt`. `import_blocks()` reads that
#' file. It removes the trailing white space of each line and each empty
#' line, and it ignores the lines before the first header line. The lines
#' after a header line, up to the next header line, are the text of that
#' page.
#'
#' `import_blocks()` stops and writes nothing when:
#' - the file has no header line,
#' - a header line names another version,
#' - the pages name more than one run date, export or count of blocks,
#' - some header lines end with the token ` fake` and some do not,
#' - the md5 of the text of a page differs from its header, and the error
#'   names the block and the page,
#' - a page is missing, and the error names the block and the page,
#' - a page comes twice with other text. A page that comes twice with the
#'   same text counts once.
#' - R cannot parse the text of a block, or the text is not a list of one
#'   named value.
#'
#' When the file holds the header line of `export_blocks(hex = TRUE)`,
#' `import_blocks()` first reads the lines of hex. In each line it maps the
#' characters that OCR reads for a digit to that digit: O, o and D to 0, I
#' and l to 1, B to 8, Z to 2 and S to 5. It removes the marker `⟨?⟩` of a
#' line that the reader is not sure of. It ignores a line that is not three
#' fields. When a line number comes more than once, it takes the last copy
#' with the right checksum, so a line read again MAY go at the end of the
#' file. It stops when a line from 1 to `<n>` has no copy with the right
#' checksum, and the error names all such lines and all the missing lines.
#' Read only those lines again. It then stops on a wrong md5 of all the
#' hex. Else it decompresses the pages and checks them as above.
#'
#' It checks the pages of the session information as it checks a page of a
#' block. It stops when the md5 of the text of all pages is not the export of the
#' header lines. It also stops when the md5 of the text of all blocks is not
#' `values_md5`.
#' It writes the text of these pages to `results/<version>/real/session_info.txt`.
#' Read it with `eval(parse("session_info.txt"))`. It stops when the file has no
#' such pages, or when they hold no stamp or no `values_md5`. It also stops when
#' the session information and the blocks differ in the run date, the export or
#' the token fake.
#'
#' It rebuilds each value with `eval(parse(text = text), envir = baseenv())`.
#' So import only the pages that `export_blocks()` printed, because
#' `import_blocks()` runs the file as R code. On a Mac with an Apple processor,
#' R can read a number of either route with another last bit, because both hold
#' decimal text. `import_blocks()` writes the named list of the values to
#' `results/<version>/real/blocks.qs2` and overwrites that file. It writes there in a one-file project too, where the scenario
#' `real` of this computer is in `fake/`, see [initialize_project()].
#' [writeit::write_blocks()] writes the file with the stamp of the pages. So
#' [writeit::read_blocks()] with `blocks_only = TRUE` finds a change of the code
#' of the values after the export. Run [make_outputs()] to draw the blocks.
#' @return `export_blocks()`: invisibly, the printed lines. `import_blocks()`:
#'   invisibly, the path of the `blocks.qs2` that it wrote.
#' @family one file
#' @seealso `vignette("air-gapped-server")`, "Running on an air-gapped server".
#' @export
export_blocks <- function(
  version = NULL,
  hex = FALSE,
  max_numbers = 1000,
  width = getOption("width")
) {
  check_max_numbers(max_numbers)
  if (!is_count(width) || width < hex_min_width) {
    stop(
      "`width` must be a whole number of ",
      hex_min_width,
      " or more.",
      call. = FALSE
    )
  }
  restore <- keep_options()
  on.exit(restore(), add = TRUE)
  ctx <- blocks_context(version, NULL)
  out <- export_lines(ctx)
  if (isTRUE(hex)) {
    out <- export_hex(out, ctx, width)
  }
  # The warnings come before the first header line, where import_blocks()
  # ignores them.
  warn <- big_block_lines(ctx$values, max_numbers)
  cat(paste0(c(warn, out), "\n"), sep = "")
  return(invisible(out))
}

#' @rdname export_blocks
#' @export
import_blocks <- function(version, home = ".") {
  if (!is_one_string(version)) {
    stop("`version` must be one string, for example \"v001\".", call. = FALSE)
  }
  if (!grepl("^v[0-9]{3}$", version)) {
    if (grepl("^v[0-9]{2}$", version)) {
      check_version(version)
    }
    stop(
      "`version` must be a version such as \"v003\", not \"",
      version,
      "\". Save the pages of pbn::export_blocks() as ",
      "results/<version>/real/export_blocks.txt, then call ",
      "pbn::import_blocks(\"<version>\").",
      call. = FALSE
    )
  }
  real <- file.path(home, "results", version, "real")
  file <- file.path(real, export_blocks_file)
  if (!file.exists(file)) {
    stop(
      "There is no ",
      file,
      ". Save the pages of pbn::export_blocks() on the server there.",
      call. = FALSE
    )
  }
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  if (is_hex_export(lines)) {
    lines <- read_hex(lines)
  }
  parts <- split_session(lines, version)
  pages <- check_pages(read_pages(file, parts$blocks), version)
  check_session_blocks(parts, pages)
  check_export_text(parts, pages)
  values <- list()
  for (k in seq_len(pages$n[1])) {
    values <- c(values, rebuild_block(pages[pages$k == k, ], k))
  }
  stamp <- parts$stamp
  if (!identical(isTRUE(stamp[["fake"]]), pages$fake[1])) {
    stop(
      "The header lines and the stamp of the values disagree on whether the ",
      "data are fake. Keep the pages of one export only.",
      call. = FALSE
    )
  }
  out <- file.path(real, blocks_qs2_file)
  writeit::write_blocks(values, out, stamp)
  write_session(parts$session, real)
  cat(
    "pbn: wrote ",
    out,
    " from ",
    nrow(pages),
    " pages of ",
    length(values),
    " blocks",
    if (pages$fake[1]) ", marked fake",
    if (!is.null(parts$session)) paste0(", and ", session_info_file),
    ".\n",
    sep = ""
  )
  if (file.exists(file.path(home, blocks_r_file))) {
    cat(
      "pbn: next, run pbn::make_outputs() in the project folder to draw the ",
      "figures and the tables of the blocks.\n",
      sep = ""
    )
  }
  return(invisible(out))
}

# The file of the pages of export_blocks() in results/<version>/real/.
export_blocks_file <- "export_blocks.txt"

# The lines of one page of export_blocks(): a header line and at most 34
# lines of text.
export_page_lines <- 35L

# The control of dput() for the text of a block.
export_control <- c(
  "keepNA",
  "keepInteger",
  "niceNames",
  "showAttributes",
  "digits17"
)

# The header line of a page of export_blocks(), with the groups version,
# run date, export, block, blocks, page, pages, md5 and the token " fake" of
# the pages of fake data.
page_header_pattern <- paste0(
  "^pbn-blocks (v[0-9]{3}) run (.+?) export ([0-9a-f]{8}) ",
  "block ([0-9]+)/([0-9]+) ",
  "page ([0-9]+)/([0-9]+) md5 ([0-9a-f]{8})( fake)?$"
)

# The token at the end of the header line of a page of fake data.
fake_token <- "fake"

# The raw value `value` of a block for a page: each data.table without its
# pointer, which R cannot write as text. restored_value() makes the pointer
# again.
export_value <- function(value) {
  if (is.data.frame(value)) {
    attr(value, ".internal.selfref") <- NULL
    return(value)
  }
  if (is.list(value)) {
    value[] <- lapply(value, export_value)
  }
  return(value)
}

# The value `value` of export_value() as it was before the export: each
# data.table has its pointer again, so `:=` works on it.
restored_value <- function(value) {
  if (data.table::is.data.table(value)) {
    return(data.table::setalloccol(value))
  }
  if (is.list(value) && !is.data.frame(value)) {
    value[] <- lapply(value, restored_value)
  }
  return(value)
}

# Each page of export_blocks() for `ctx`, a value of blocks_context(): the
# pages of the blocks, and then those of the session information.
export_lines <- function(ctx) {
  n <- length(ctx$values)
  texts <- lapply(seq_len(n), function(k) {
    return(export_text(lapply(ctx$values[k], export_value)))
  })
  session <- export_text(session_value(ctx, values_md5(unlist(texts))))
  ctx$export <- page_md5(c(unlist(texts), session))
  out <- character(0)
  for (k in seq_len(n)) {
    out <- c(out, export_pages(texts[[k]], ctx, k, n))
  }
  return(c(out, export_session(session, ctx)))
}

# The digest of all exported values: the md5 of the lines `text` of all blocks,
# in order. The session information holds it.
values_md5 <- function(text) {
  return(string_md5(paste(text, collapse = "\n")))
}

# The lines of dput() of `x`, without trailing white space.
export_text <- function(x) {
  lines <- utils::capture.output(dput(x, control = export_control))
  return(sub("[[:space:]]+$", "", lines))
}

# The pages of the text `text` of the block `k` of `n` of `ctx`: each page
# is its header line, its lines of text and an empty line. The header line
# ends with fake_token when `ctx$fake` is TRUE.
export_pages <- function(text, ctx, k, n) {
  pages <- split(text, ceiling(seq_along(text) / (export_page_lines - 1L)))
  out <- character(0)
  for (p in seq_along(pages)) {
    header <- sprintf(
      "pbn-blocks %s run %s export %s block %d/%d page %d/%d md5 %s",
      ctx$version,
      ctx$run_date,
      ctx$export,
      k,
      n,
      p,
      length(pages),
      page_md5(pages[[p]])
    )
    if (isTRUE(ctx$fake)) {
      header <- paste(header, fake_token)
    }
    out <- c(out, header, pages[[p]], "")
  }
  return(out)
}

# The first 8 hex characters of the md5 of the lines `lines`, joined by
# "\n", with no final newline.
page_md5 <- function(lines) {
  tmp <- tempfile()
  on.exit(unlink(tmp), add = TRUE)
  writeBin(charToRaw(enc2utf8(paste(lines, collapse = "\n"))), tmp)
  return(substr(unname(tools::md5sum(tmp)), 1, 8))
}

# The pages of the lines `lines` of the file `file` of export_blocks(): a
# data.frame with a row for each header line, its fields, and `text`, a
# list of its lines.
read_pages <- function(file, lines) {
  lines <- sub("[[:space:]]+$", "", lines)
  lines <- lines[nzchar(lines)]
  head <- grepl(page_header_pattern, lines)
  if (!any(head)) {
    stop(
      file,
      " has no page of pbn::export_blocks(): no line matches ",
      "pbn-blocks <version> run <date> export <e> block <k>/<n> page <p>/<P> md5 <m>.",
      call. = FALSE
    )
  }
  keep <- seq_along(lines) >= which(head)[1]
  lines <- lines[keep]
  head <- head[keep]
  groups <- split(lines, cumsum(head))
  fields <- do.call(
    rbind,
    regmatches(
      lines[head],
      regexec(page_header_pattern, lines[head])
    )
  )
  pages <- data.frame(
    version = fields[, 2],
    run = fields[, 3],
    export = fields[, 4],
    k = as.integer(fields[, 5]),
    n = as.integer(fields[, 6]),
    p = as.integer(fields[, 7]),
    pages = as.integer(fields[, 8]),
    md5 = fields[, 9],
    fake = fields[, 10] == paste0(" ", fake_token)
  )
  pages$text <- unname(lapply(groups, function(g) return(g[-1])))
  return(pages)
}

# The pages `pages` of read_pages() after the checks of import_blocks() for
# the version `version`, each page once, in the order of the blocks and
# the pages. Stops at the first fault.
check_pages <- function(pages, version) {
  other <- pages$version != version
  if (any(other)) {
    stop(
      "A page of the file is of the version ",
      pages$version[other][1],
      ", not of ",
      version,
      ".",
      call. = FALSE
    )
  }
  what <- c(run = "run dates", export = "exports", n = "counts of blocks")
  for (field in names(what)) {
    if (length(unique(pages[[field]])) != 1) {
      stop(
        "The pages come from more than one export: they name the ",
        what[[field]],
        " ",
        paste(unique(pages[[field]]), collapse = ", "),
        ".",
        call. = FALSE
      )
    }
  }
  if (length(unique(pages$fake)) != 1) {
    stop(
      "The header lines disagree on the token ",
      fake_token,
      ": some end with it and some do not. Keep the pages of one export only.",
      call. = FALSE
    )
  }
  check_page_md5(pages)
  pages <- drop_same_pages(pages)
  check_missing_pages(pages)
  return(pages[order(pages$k, pages$p), ])
}

# Stops at the first page of `pages` whose text has another md5 than its
# header line, and the error names the block and the page.
check_page_md5 <- function(pages) {
  for (i in seq_len(nrow(pages))) {
    got <- page_md5(pages$text[[i]])
    if (!identical(got, pages$md5[i])) {
      stop(
        "The block ",
        pages$k[i],
        ", page ",
        pages$p[i],
        " of ",
        pages$pages[i],
        ": the md5 of its lines is ",
        got,
        ", and its header line says ",
        pages$md5[i],
        ". Correct the lines of that page from the screen.",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# The pages `pages` with each page once. Stops at a page that comes twice
# with other text, and the error names the block and the page.
drop_same_pages <- function(pages) {
  key <- paste(pages$k, pages$p)
  for (i in which(duplicated(key))) {
    first <- match(key[i], key)
    if (!identical(pages$text[[i]], pages$text[[first]])) {
      stop(
        "The block ",
        pages$k[i],
        ", page ",
        pages$p[i],
        " comes twice in the file, with other lines. Keep the page of one ",
        "export only.",
        call. = FALSE
      )
    }
  }
  return(pages[!duplicated(key), ])
}

# Stops at the first page of the blocks 1 to n of `pages` that is not
# there, and the error names the block and the page.
check_missing_pages <- function(pages) {
  for (k in seq_len(pages$n[1])) {
    of_k <- pages[pages$k == k, ]
    total <- if (nrow(of_k) == 0) 1L else max(of_k$pages)
    if (nrow(of_k) > 0 && length(unique(of_k$pages)) != 1) {
      stop(
        "The pages of the block ",
        k,
        " give more than one count of pages.",
        call. = FALSE
      )
    }
    lost <- setdiff(seq_len(total), of_k$p)
    if (length(lost) > 0) {
      stop(
        "The block ",
        k,
        ", page ",
        lost[1],
        " of ",
        if (nrow(of_k) == 0) "its pages" else total,
        " is missing from the file.",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# The value of the block `k` from its pages `pages`, in the order of the
# pages: a list of one value, with the name of the block.
rebuild_block <- function(pages, k) {
  text <- unlist(pages$text)
  value <- tryCatch(
    eval(parse(text = text), envir = baseenv()),
    error = function(e) return(e)
  )
  if (inherits(value, "error")) {
    stop(
      "The block ",
      k,
      ": R cannot read its lines: ",
      conditionMessage(value),
      call. = FALSE
    )
  }
  named <- !is.null(names(value)) && all(nzchar(names(value)))
  if (!is.list(value) || length(value) != 1 || !named) {
    stop(
      "The block ",
      k,
      ": its lines are not a list of one named value, as ",
      "pbn::export_blocks() prints it.",
      call. = FALSE
    )
  }
  return(lapply(value, restored_value))
}
