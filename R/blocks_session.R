# The session information of export_blocks(): the fields of the manifest
# of the real results, and the platform of the server, as pages after the
# blocks. import_blocks() writes them to results/<version>/real/.

# The file of the session information in results/<version>/real/.
session_info_file <- "session_info.txt"

# The fields of the manifest that the session information keeps.
session_fields <- c(
  "pbn_version",
  "r_version",
  "run_date",
  "version",
  "scenario",
  "source_md5",
  "run_script_md5",
  "packages"
)

# The header line of a page of the session information, with the groups
# version, run date, page, pages, md5 and the token " fake".
session_header_pattern <- paste0(
  "^pbn-session (v[0-9]{3}) run (.+?) page ([0-9]+)/([0-9]+) ",
  "md5 ([0-9a-f]{8})( fake)?$"
)

# The session information of `ctx`: the fields session_fields of the
# manifest of the real results, the stamp of the values, and the platform of
# this R session.
session_value <- function(ctx) {
  return(c(
    ctx$manifest[session_fields],
    list(
      stamp = blocks_stamp_of(ctx$values),
      platform = R.version$platform,
      sysname = Sys.info()[["sysname"]],
      running = utils::sessionInfo()$running
    )
  ))
}

# The pages of the session information of `ctx`: each page is its header
# line, its lines of text and an empty line.
export_session <- function(ctx) {
  text <- export_text(session_value(ctx))
  pages <- split(text, ceiling(seq_along(text) / (export_page_lines - 1L)))
  out <- character(0)
  for (p in seq_along(pages)) {
    header <- sprintf(
      "pbn-session %s run %s page %d/%d md5 %s",
      ctx$version,
      ctx$run_date,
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

# The lines `lines` of export_blocks.txt split in two: `blocks`, the lines
# without the pages of the session information, and `session`, the text of
# those pages in page order. Also `stamp`, the stamp of writeit in it, and
# `run` and `fake`, the run date and the token fake of their header lines. Stops on a
# fault of a page, see check_session_page() and check_session_set(), and
# on text that R cannot read as a list.
split_session <- function(lines, version) {
  lines <- sub("[[:space:]]+$", "", lines)
  lines <- lines[nzchar(lines)]
  is_session <- grepl(session_header_pattern, lines)
  if (!any(is_session)) {
    stop(
      "The file has no session information, so nothing tells which results and ",
      "which code the values come from. Export the blocks again with ",
      "pbn::export_blocks(), and save every page.",
      call. = FALSE
    )
  }
  group <- cumsum(is_session | grepl(page_header_pattern, lines))
  inside <- group %in% group[is_session]
  heads <- lines[is_session]
  f <- do.call(rbind, regmatches(heads, regexec(session_header_pattern, heads)))
  text <- unname(split(lines[inside], group[inside]))
  text <- lapply(text, function(g) return(g[-1]))
  for (i in seq_along(text)) {
    check_session_page(f[i, ], text[[i]], version)
  }
  check_session_set(f, text)
  p <- as.integer(f[, 4])
  first <- !duplicated(p)
  session <- unlist(text[first][order(p[first])])
  value <- tryCatch(
    eval(parse(text = session), envir = baseenv()),
    error = function(e) return(e)
  )
  if (!is.list(value) || inherits(value, "error")) {
    stop(
      "The session information: R cannot read its lines as a list.",
      call. = FALSE
    )
  }
  return(list(
    blocks = lines[!inside],
    session = session,
    stamp = value[["stamp"]],
    run = f[1, 3],
    fake = f[1, 7] == paste0(" ", fake_token)
  ))
}

# Stops when the page of the session information with the header fields `f`
# and the lines `text` is of another version than `version`, or when the
# md5 of its lines differs from its header.
check_session_page <- function(f, text, version) {
  if (f[2] != version) {
    stop(
      "The session information is of the version ",
      f[2],
      ", not of ",
      version,
      ".",
      call. = FALSE
    )
  }
  got <- page_md5(text)
  if (!identical(got, f[6])) {
    stop(
      "The session information, page ",
      f[4],
      " of ",
      f[5],
      ": the md5 of its lines is ",
      got,
      ", and its header line says ",
      f[6],
      ". Correct the lines of that page from the screen.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# Stops when the pages of the session information with the header fields
# `f` and the lines `text` name more than one run date, token fake or count
# of pages, when a page comes twice with other text, or when a page is
# missing.
check_session_set <- function(f, text) {
  if (nrow(unique(f[, c(3, 5, 7), drop = FALSE])) != 1) {
    stop(
      "The pages of the session information come from more than one export. ",
      "Keep the pages of one export only.",
      call. = FALSE
    )
  }
  p <- as.integer(f[, 4])
  for (i in which(duplicated(p))) {
    if (!identical(text[[i]], text[[match(p[i], p)]])) {
      stop(
        "The session information, page ",
        p[i],
        " comes twice in the file, with other lines. Keep the page of one ",
        "export only.",
        call. = FALSE
      )
    }
  }
  lost <- setdiff(seq_len(as.integer(f[1, 5])), p)
  if (length(lost) > 0) {
    stop(
      "The session information, page ",
      lost[1],
      " is missing from the file.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# Stops when the session information `parts` of split_session() has
# another run date or token fake than the pages `pages` of the blocks.
check_session_blocks <- function(parts, pages) {
  if (parts$run != pages$run[1] || parts$fake != pages$fake[1]) {
    stop(
      "The session information and the blocks come from different exports: ",
      "their header lines differ in the run date or the token fake. Keep ",
      "the pages of one export only.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# Writes the text `session` of the session information to
# session_info_file in the folder `real`.
write_session <- function(session, real) {
  out <- file.path(real, session_info_file)
  writeLines(enc2utf8(session), out, useBytes = TRUE)
  return(invisible(out))
}
