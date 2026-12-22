# The files in the file of to_one_file(): each file of the functions folder,
# manuscript/blocks.R and manuscript/formatters.R, byte by byte as ASCII text.
# On the server, initialize_project() writes them into a temporary folder, and
# writeit::make_blocks() compares their md5 with the manifest there, as in the
# project.

# The most characters of a file in one string of the file of to_one_file(). An
# escape makes the line longer. The console of R reads 4095 bytes of a line.
embedded_width <- 1000L

# The files of the blocks. The file of to_one_file() MUST hold both.
manuscript_files <- c(blocks_r_file, formatters_r_file)

# The files that the file of to_one_file() holds, relative to the project
# folder. Stops when a file of manuscript_files is absent.
embedded_files <- function() {
  lost <- manuscript_files[
    !file.exists(file.path(state$home, manuscript_files))
  ]
  if (length(lost) > 0) {
    stop(
      "The project has no ",
      lost[1],
      ", and the run on the server makes the blocks with it. Create the file. ",
      formatters_r_file,
      " MAY be empty.",
      call. = FALSE
    )
  }
  return(c(names(state$manifest_md5), manuscript_files))
}

# The bytes of the files `files` of the project, named by the file. Stops on a
# name that is not ASCII, and on a path of this computer, see
# check_local_paths().
embedded_bytes <- function(files) {
  bytes <- lapply(files, function(f) {
    if (!is_ascii(f)) {
      stop(
        "The name of the file ",
        f,
        " is not ASCII, and pbn::to_one_file() writes an ASCII file. Give it ",
        "an ASCII name.",
        call. = FALSE
      )
    }
    got <- read_bytes(file.path(state$home, f))
    check_local_paths(split_lines(got[got != as.raw(0)]), f)
    return(got)
  })
  names(bytes) <- files
  return(bytes)
}

# Stops when a line of `lines`, of the file `rel`, holds the path of the project
# folder or of a folder of the project on this computer, because the file goes
# to the server. A separator is / or one or more \. Case does not count on
# Windows.
check_local_paths <- function(lines, rel) {
  key <- function(x) {
    x <- gsub("[/\\\\]+", "/", x, useBytes = TRUE)
    if (.Platform$OS.type != "windows") {
      return(x)
    }
    # Of the bytes A to Z only, so a line that is not valid UTF-8 is no fault.
    return(gsub("([A-Z])", "\\L\\1", x, perl = TRUE, useBytes = TRUE))
  }
  local <- unname(c(state$home, state$folders))
  # A relative path names no place on this computer, and a root is no path of
  # the project.
  local <- local[grepl("^(/|[A-Za-z]:/)[^/]", key(local))]
  text <- key(lines)
  for (path in local) {
    name <- gsub("([^A-Za-z0-9/])", "\\\\\\1", key(path), useBytes = TRUE)
    pattern <- paste0("(?<![A-Za-z0-9_.-])", name, "(?![A-Za-z0-9_-])")
    hit <- grep(pattern, text, perl = TRUE, useBytes = TRUE)
    if (length(hit) > 0) {
      stop(
        rel,
        ":",
        hit[1],
        " holds the path ",
        path,
        " of this computer, and pbn::to_one_file() writes that file for the ",
        "server. Remove the path, or use pbn::folder().",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# The bytes `bytes` as ASCII strings, a new one after each LF. A byte that is not
# printable ASCII, a tab, a CR or an LF becomes % and 2 hex digits, and so does %.
bytes_to_text <- function(bytes) {
  if (length(bytes) == 0) {
    return("")
  }
  code <- as.integer(bytes)
  plain <- (code >= 32L & code < 127L & code != 37L) | code %in% c(9L, 10L, 13L)
  chars <- character(length(bytes))
  chars[plain] <- rawToChar(bytes[plain], multiple = TRUE)
  chars[!plain] <- sprintf("%%%02x", code[!plain])
  line <- cumsum(c(0L, utils::head(code == 10L, -1)))
  place <- stats::ave(seq_along(line), line, FUN = seq_along)
  group <- paste(line, (place - 1L) %/% embedded_width)
  group <- factor(group, levels = unique(group))
  return(vapply(
    unname(split(chars, group)),
    paste,
    character(1),
    collapse = ""
  ))
}

# The bytes of the strings `text` of bytes_to_text().
text_to_bytes <- function(text) {
  bytes <- charToRaw(paste(text, collapse = ""))
  at <- which(bytes == charToRaw("%"))
  if (length(at) == 0) {
    return(bytes)
  }
  digits <- rawToChar(bytes[rbind(at + 1L, at + 2L)])
  starts <- 2L * seq_along(at) - 1L
  bytes[at] <- as.raw(strtoi(substring(digits, starts, starts + 1L), 16L))
  return(bytes[-c(at + 1L, at + 2L)])
}

# The lines of the element `files` of `generated` in the file of to_one_file(),
# for the bytes `bytes` of embedded_bytes().
embedded_lines <- function(bytes) {
  one <- function(i) {
    text <- quoted(bytes_to_text(bytes[[i]]))
    last <- c(rep(",", length(text) - 1L), "")
    return(c(
      paste0("      ", quoted(names(bytes)[i]), " = list("),
      paste0("        md5 = ", quoted(bytes_md5(bytes[[i]])), ","),
      "        text = c(",
      paste0("          ", text, last),
      "        )",
      if (i < length(bytes)) "      )," else "      )"
    ))
  }
  return(c(
    "    files = list(",
    unlist(lapply(seq_along(bytes), one)),
    "    )"
  ))
}

# The md5 of the bytes `bytes`.
bytes_md5 <- function(bytes) {
  file <- tempfile()
  on.exit(unlink(file), add = TRUE)
  writeBin(bytes, file)
  return(unname(tools::md5sum(file)))
}

# TRUE when `files` is the element `files` of the file of to_one_file(): a list
# with md5 and text for each file. Its files are both of manuscript_files, and those
# of the functions folder in `md5`, the element source_md5, with the same md5.
is_embedded <- function(files, md5) {
  if (!is.list(files)) {
    return(FALSE)
  }
  shape <- vapply(
    files,
    function(f) {
      return(identical(names(f), c("md5", "text")) && is.character(f$text))
    },
    logical(1)
  )
  if (!all(shape)) {
    return(FALSE)
  }
  got <- vapply(files, function(f) return(as.character(f$md5)), character(1))
  want <- md5[!grepl("^v[0-9]{3}_run\\.R$", names(md5))]
  return(
    setequal(setdiff(names(got), names(want)), manuscript_files) &&
      identical(got[names(want)], want)
  )
}

# Writes the files `files` of the file of to_one_file() into a new temporary
# folder, and returns its path. It writes bytes, so no line end changes on
# Windows. Stops when the md5 of a written file is not the md5 in the project.
write_embedded <- function(files) {
  folder <- tempfile("pbn_one_file_code_")
  create_folder(folder)
  folder <- normalizePath(folder, winslash = "/")
  for (f in names(files)) {
    path <- file.path(folder, f)
    create_folder(dirname(path))
    writeBin(text_to_bytes(files[[f]]$text), path)
    if (!identical(unname(tools::md5sum(path)), files[[f]]$md5)) {
      stop(
        "The file ",
        f,
        " in the file of pbn::to_one_file() is not the file of the project, ",
        "because its md5 differs. Copy the whole file of pbn::to_one_file() to ",
        "the server again.",
        call. = FALSE
      )
    }
  }
  return(folder)
}

# The folder with the code of the project in `home`: that of write_embedded() in a
# run of the file of to_one_file(), and else `home`.
code_folder <- function(home = state$home) {
  if (isTRUE(state$generated) && identical(home, state$home)) {
    return(state$code_folder)
  }
  return(home)
}
