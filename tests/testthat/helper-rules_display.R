# The fixture helpers of the rule display_numbering, for the tests of the
# set house_2026_11_27 and of the Extended Data series. testthat sources
# this file before each test file.

# A synthetic project of local_project() on the set house_2026_11_27,
# without the manual manuscript, so that it has no manuscript.
local_project_27 <- function(env = parent.frame()) {
  p <- local_project(env = env)
  write_lines(p$home, "pbn.yml", "extends: house_2026_11_27")
  unlink(file.path(p$home, "manuscript", "manual", "v01_AB.docx"))
  return(p)
}

# The CRC-32 of the raw vector `bytes`, as a double. R has no unsigned
# 32-bit integer, so each step works on the two 16-bit halves.
crc32 <- function(bytes) {
  xor32 <- function(a, b) {
    return(
      bitwXor(a %/% 65536, b %/% 65536) *
        65536 +
        bitwXor(a %% 65536, b %% 65536)
    )
  }
  table <- vapply(
    0:255,
    function(n) {
      c <- n
      for (k in 1:8) {
        c <- if (c %% 2 == 1) xor32(3988292384, c %/% 2) else c %/% 2
      }
      return(c)
    },
    numeric(1)
  )
  c <- 4294967295
  for (b in as.integer(bytes)) {
    c <- xor32(table[bitwXor(c %% 256, b) + 1], c %/% 256)
  }
  return(xor32(c, 4294967295))
}

# A zip file `file` that stores the one member `name` with the text `text`,
# without compression. The tests need no zip program and no package.
write_zip <- function(file, name, text) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  data <- charToRaw(enc2utf8(paste0(paste(text, collapse = "\n"), "\n")))
  name_raw <- charToRaw(name)
  u32 <- function(x) {
    return(writeBin(
      as.integer(if (x >= 2^31) x - 2^32 else x),
      raw(),
      4,
      endian = "little"
    ))
  }
  u16 <- function(x) {
    return(writeBin(as.integer(x), raw(), 2, endian = "little"))
  }
  crc <- crc32(data)
  # version, flags, method, time, date (1980-01-01), crc, sizes, name length
  common <- c(
    u16(20),
    u16(0),
    u16(0),
    u16(0),
    u16(33),
    u32(crc),
    u32(length(data)),
    u32(length(data)),
    u16(length(name_raw))
  )
  local <- c(u32(67324752), common, u16(0), name_raw)
  central <- c(
    u32(33639248),
    u16(20),
    common,
    u16(0),
    u16(0),
    u16(0),
    u16(0),
    u32(0),
    u32(0),
    name_raw
  )
  end <- c(
    u32(101010256),
    u16(0),
    u16(0),
    u16(1),
    u16(1),
    u32(length(central)),
    u32(length(local) + length(data)),
    u16(0)
  )
  writeBin(c(local, data, central, end), file)
  return(invisible(file))
}

# An .xlsx file `rel` of `home` with only xl/workbook.xml, whose sheets have
# the names `sheets`. The rule reads the sheet names only.
write_xlsx_sheets <- function(home, rel, sheets) {
  xml <- c(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>",
    paste0(
      "<workbook xmlns=\"http://schemas.openxmlformats.org/",
      "spreadsheetml/2006/main\"><sheets>",
      paste0(
        "<sheet name=\"",
        sheets,
        "\" sheetId=\"",
        seq_along(sheets),
        "\"/>",
        collapse = ""
      ),
      "</sheets></workbook>"
    )
  )
  return(write_zip(file.path(home, rel), "xl/workbook.xml", xml))
}

# A .docx file `rel` of `home` with only word/document.xml, whose body is
# the XML `body`.
write_docx_body <- function(home, rel, body) {
  xml <- c(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>",
    paste0(
      "<w:document xmlns:w=\"http://schemas.openxmlformats.org/",
      "wordprocessingml/2006/main\"><w:body>",
      body,
      "</w:body></w:document>"
    )
  )
  return(write_zip(file.path(home, rel), "word/document.xml", xml))
}

# One paragraph of WordprocessingML with the text `x` in one run.
w_par <- function(x) {
  return(paste0(
    "<w:p><w:r><w:t xml:space=\"preserve\">",
    x,
    "</w:t></w:r></w:p>"
  ))
}

real_out <- "v01_results/real/output"

# The real output of the items `figures` and `tables`, as keys such as
# fig_1 and tab_s1: one .png and one sheet of data_behind_figures.xlsx for
# each figure, and one sheet of tables.xlsx for each table.
write_real_items <- function(
  home,
  figures = character(0),
  tables = character(0)
) {
  for (f in figures) {
    write_lines(home, file.path(real_out, paste0(f, "_x.png")), "")
  }
  if (length(figures) > 0) {
    write_xlsx_sheets(
      home,
      file.path(real_out, "data_behind_figures.xlsx"),
      paste0(figures, "_x")
    )
  }
  if (length(tables) > 0) {
    write_xlsx_sheets(home, file.path(real_out, "tables.xlsx"), tables)
  }
  return(invisible(home))
}

# The built manuscript v01 of `home` with the lines `lines`.
write_paper <- function(home, lines) {
  return(write_lines(home, "manuscript/built/v01/paper.md", lines))
}

# The status, the path and the detail of each row of display_numbering.
display_rows <- function(home) {
  found <- project_findings(home)
  out <- found[found$rule == "display_numbering", c("status", "path", "detail")]
  rownames(out) <- NULL
  return(out)
}

display_fix <- paste0(
  ". Fix: rename the output file or the sheet by the scheme of ",
  "?check_project, or renumber the figures and the tables of the output ",
  "function and of the manuscript in the order of their first citation."
)

# The FAIL rows of display_numbering with the details `details`, each with
# the path before its first ": ".
fail_rows <- function(details) {
  return(data.frame(
    status = rep("FAIL", length(details)),
    path = sub(": .*$", "", details),
    detail = paste0(details, display_fix, recycle0 = TRUE)
  ))
}

# The PASS row of display_numbering of a project without a manuscript.
pass_names <- data.frame(
  status = "PASS",
  path = "",
  detail = paste(
    "every output name and sheet name has a number or nonum_, and there is",
    "no manuscript to match"
  )
)

# The PASS row of display_numbering of a project whose manuscript matches
# the output folder `folder`.
pass_match <- function(folder = paste0(real_out, "/")) {
  return(data.frame(
    status = "PASS",
    path = "",
    detail = paste0(
      "every output name and sheet name has a number or nonum_, the ",
      "manuscript cites each series in the order 1, 2, 3, and its items are ",
      "the numbered items of ",
      folder
    )
  ))
}
