# The hex mode of export_blocks() and import_blocks(): the pages,
# compressed with xz, as lines of hex with a checksum each.

# The smallest width of export_blocks(hex = TRUE): a line number of 4
# digits, a checksum of 5, two spaces and 16 hex characters.
hex_min_width <- 27L

# The modulus of the checksum of a hex line.
hex_checksum_mod <- 65521L

# The header line of export_blocks(hex = TRUE), with the groups version,
# run date, bytes, lines and md5. The fields may hold misread digits.
hex_header_pattern <- paste0(
  "^pbn-hex\\s+(\\S+)\\s+run\\s+(\\S+)\\s+bytes\\s+(\\S+)\\s+",
  "lines\\s+(\\S+)\\s+md5\\s+(\\S+)$"
)

# The marker that a reader puts after a line it is not sure of.
hex_unsure_marker <- "\u27e8?\u27e9"

# The text `x` with the characters that OCR reads for a digit mapped to
# that digit: O, o and D to 0, I and l to 1, B to 8, Z to 2 and S to 5.
hex_fix_ocr <- function(x) {
  return(tolower(chartr("OoDIlBZS", "00011825", x)))
}

# The checksum of the hex line `x`: the sum of each hex digit times its
# position, modulo hex_checksum_mod. NA when `x` holds a non-hex character.
hex_checksum <- function(x) {
  v <- strtoi(strsplit(x, "")[[1]], 16L)
  return(sum(v * seq_along(v)) %% hex_checksum_mod)
}

# The md5 of the string `x`, without a final newline.
string_md5 <- function(x) {
  tmp <- tempfile()
  on.exit(unlink(tmp), add = TRUE)
  writeBin(charToRaw(enc2utf8(x)), tmp)
  return(unname(tools::md5sum(tmp)))
}

# The lines of export_blocks(hex = TRUE) for the lines `out` of the pages
# of `ctx`: a header line, then each line of hex as
# "<line> <checksum> <hex>", at most `width` characters.
export_hex <- function(out, ctx, width) {
  z <- memCompress(charToRaw(enc2utf8(paste(out, collapse = "\n"))), "xz")
  h <- paste(as.character(z), collapse = "")
  # The line number has at least 4 digits, and more when there are more
  # than 9999 lines, which leaves fewer characters for the hex.
  digits <- 4L
  repeat {
    chars <- width - digits - 7L
    if (nchar(ceiling(nchar(h) / chars)) <= digits) {
      break
    }
    digits <- digits + 1L
  }
  starts <- seq(1L, nchar(h), by = chars)
  hex <- substring(h, starts, starts + chars - 1L)
  header <- sprintf(
    "pbn-hex %s run %s bytes %d lines %d md5 %s",
    ctx$version,
    ctx$run_date,
    length(z),
    length(hex),
    string_md5(h)
  )
  sums <- vapply(hex, hex_checksum, numeric(1), USE.NAMES = FALSE)
  return(c(header, sprintf("%0*d %05d %s", digits, seq_along(hex), sums, hex)))
}

# TRUE when the lines `lines` of export_blocks.txt hold the header line of
# export_blocks(hex = TRUE).
is_hex_export <- function(lines) {
  return(any(grepl("^[[:space:]]*pbn-hex[[:space:]]", lines)))
}

# The lines of the pages of export_blocks() from the lines `lines` of
# export_blocks(hex = TRUE). Stops and names every line with a wrong
# checksum and every missing line, then stops on a wrong md5.
read_hex <- function(lines) {
  lines <- trimws(gsub(hex_unsure_marker, "", lines, fixed = TRUE))
  head <- which(grepl(hex_header_pattern, lines))[1]
  if (is.na(head)) {
    stop(
      "The file has no header line of pbn::export_blocks(hex = TRUE): ",
      "pbn-hex <version> run <date> bytes <b> lines <n> md5 <m>.",
      call. = FALSE
    )
  }
  f <- regmatches(lines[head], regexec(hex_header_pattern, lines[head]))[[1]]
  n <- as.integer(hex_fix_ocr(f[5]))
  md5 <- hex_fix_ocr(f[6])
  hex <- hex_rows(lines[-seq_len(head)], n)
  h <- paste(hex, collapse = "")
  if (!identical(string_md5(h), md5)) {
    stop(
      "Each line of hex has the right checksum, but the md5 of all the ",
      "lines is ",
      string_md5(h),
      ", and the header line says ",
      md5,
      ". Correct the md5 of the header line from the screen.",
      call. = FALSE
    )
  }
  z <- as.raw(strtoi(
    substring(h, seq(1, nchar(h), 2), seq(2, nchar(h), 2)),
    16L
  ))
  text <- rawToChar(memDecompress(z, type = "xz"))
  Encoding(text) <- "UTF-8"
  return(strsplit(text, "\n", fixed = TRUE)[[1]])
}

# The hex of the lines 1 to `n` from the lines `lines` after the header
# line. A line number with more than one copy takes the last copy with the
# right checksum, so a line read again MAY go at the end. Stops and names every line with a wrong checksum and every
# missing line.
hex_rows <- function(lines, n) {
  parts <- strsplit(hex_fix_ocr(lines), "[[:space:]]+")
  parts <- parts[lengths(parts) == 3L]
  i <- suppressWarnings(as.integer(vapply(parts, `[`, "", 1L)))
  sums <- suppressWarnings(as.numeric(vapply(parts, `[`, "", 2L)))
  hex <- vapply(parts, `[`, "", 3L)
  ok <- !is.na(i) & (vapply(hex, hex_checksum, numeric(1)) == sums) %in% TRUE
  good <- vapply(
    seq_len(n),
    function(k) return(utils::tail(c(NA_character_, hex[ok & i %in% k]), 1)),
    character(1)
  )
  bad <- which(is.na(good) & seq_len(n) %in% i)
  missing <- which(is.na(good) & !seq_len(n) %in% i)
  if (length(bad) > 0 || length(missing) > 0) {
    stop(
      paste(
        c(
          "Read these lines of hex again from the screen.",
          if (length(bad) > 0) paste0("Wrong checksum: ", toString(bad), "."),
          if (length(missing) > 0) paste0("Missing: ", toString(missing), ".")
        ),
        collapse = " "
      ),
      call. = FALSE
    )
  }
  return(good)
}
