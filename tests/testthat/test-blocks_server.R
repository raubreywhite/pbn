# export_blocks() on the server, import_blocks() and read_blocks() on this
# computer, the FAKE DATA line of a knitr document, and the rule
# built_reads_source.

# The blocks of the round trip: each kind of column, numbers with 17
# significant digits, all-NA columns, a zero-row data.frame, a column order
# that is not alphabetical, a character column, a data.table, a block of
# more than one page and a block of the real results.
server_blocks_lines <- c(
  "blocks <- list(",
  "  \"Numbers\" = pbn::block(function(results) data.frame(",
  "    z = c(0.1234567890123, 1e-17, 1 / 3, -2.5),",
  "    a = c(1L, NA, 3L, 4L),",
  "    chr = c(\"a\", NA, \"\\u2265 18\", \"d\"),",
  "    lgl = c(TRUE, FALSE, NA, TRUE)",
  "  ), format = \"as_is\"),",
  "  \"All NA\" = pbn::block(function(results) data.frame(",
  "    num = c(NA_real_, NA_real_), chr = c(NA_character_, NA_character_),",
  "    lgl = c(NA, NA)",
  "  ), format = \"as_is\"),",
  "  \"No rows\" = pbn::block(function(results) data.frame(y = numeric(0), x = character(0)), format = \"as_is\"),",
  "  \"Text\" = pbn::block(function(results) data.frame(line = c(\"Line one\", NA, \"One third\")), format = \"lines_of\"),",
  "  \"Table\" = pbn::block(function(results) data.table::data.table(g = c(\"b\", \"a\"), n = c(2L, 1L)), format = \"as_is\"),",
  "  \"Long\" = pbn::block(function(results) data.frame(i = 1:150, x = (1:150) / 7), format = \"as_is\"),",
  "  \"Models\" = pbn::block(function(results) results$models, format = \"as_is\")",
  ")"
)

# A project of local_project() with the blocks of server_blocks_lines, run
# and saved in this R session. The session stays initialised for the test.
# `one_file = TRUE` makes it a one-file project, whose real results are in
# fake/ with fake_real_data TRUE.
server_project <- function(one_file = FALSE, env = parent.frame()) {
  p <- local_project(env = env)
  write_lines(p$home, "v01_functions/blocks.R", server_blocks_lines)
  write_lines(p$home, "v01_functions/formatters.R", plain_formatters)
  if (one_file) {
    make_one_file_script(p)
    res <- save_run(
      p,
      env = env,
      one_file_home = "N:/x",
      one_file_folders = c(main = "N:/d")
    )
  } else {
    res <- save_run(p, env = env)
  }
  if (inherits(res$err, "error")) {
    stop(conditionMessage(res$err))
  }
  return(p)
}

# The path `...` under v01_results/ of the project `p`.
results_path <- function(p, ...) {
  return(file.path(p$home, "v01_results", ...))
}

# The values `x` of a blocks.qs2, each data.table as a data.frame.
as_frames <- function(x) {
  return(lapply(x, function(v) {
    if (data.table::is.data.table(v)) {
      return(as.data.frame(v))
    }
    return(v)
  }))
}

# Writes the lines `lines` as v01_results/real/export_blocks.txt of `p`.
write_export <- function(p, lines) {
  dir.create(results_path(p, "real"), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, results_path(p, "real", "export_blocks.txt"))
  return(invisible(lines))
}

# The error message of import_blocks("v01") for the project `p`, or
# "no error".
import_error <- function(p) {
  err <- tryCatch(
    {
      utils::capture.output(import_blocks("v01", home = p$home))
      NULL
    },
    error = function(e) return(e)
  )
  if (is.null(err)) {
    return("no error")
  }
  return(conditionMessage(err))
}

# v01_results/real/blocks.qs2 of `p`, or NULL when it is not there.
real_blocks <- function(p) {
  file <- results_path(p, "real", "blocks.qs2")
  if (!file.exists(file)) {
    return(NULL)
  }
  return(qs2::qs_read(file))
}

# Saves `lines` as the export of `p`, deletes real/blocks.qs2, runs
# import_blocks(), and returns read_blocks() of the new real/blocks.qs2, or
# NULL when the import wrote none.
round_trip <- function(p, lines) {
  write_export(p, lines)
  unlink(results_path(p, "real", "blocks.qs2"))
  import_error(p)
  if (!file.exists(results_path(p, "real", "blocks.qs2"))) {
    return(NULL)
  }
  return(read_blocks("v01", home = p$home))
}

# The positions of the header lines of `lines`.
header_at <- function(lines) {
  return(grep("^pbn-blocks ", lines))
}

# The fields of the header lines of `lines`, as regexec() of
# page_header_pattern gives them.
header_fields <- function(lines) {
  h <- lines[header_at(lines)]
  return(regmatches(h, regexec(page_header_pattern, h)))
}

# The positions of the text lines of the page that starts at the header
# line `h` of `lines`: up to the empty line that ends the page.
page_text_at <- function(lines, h) {
  end <- h
  while (end < length(lines) && nzchar(lines[end + 1])) {
    end <- end + 1
  }
  return(seq_len(end - h) + h)
}

# Makes the project `p` of local_project() a one-file project: the call
# pbn::initialize_project() of its run script gives the paths of the server.
make_one_file_script <- function(p) {
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  i <- init_line(lines)
  lines[i] <- sub(
    "\\)\\)$",
    "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))",
    lines[i]
  )
  writeLines(lines, file)
  return(invisible(p))
}

# The pages of export_blocks() for the one value `value` with the name
# "a", as the server prints them, with the token fake when `fake` is TRUE.
pages_of <- function(value, fake = FALSE) {
  ctx <- list(version = "v01", run_date = "2026-11-27", fake_real_data = fake)
  return(export_pages(export_text(list(a = value)), ctx, 1L, 1L))
}

test_that("read_blocks() after import_blocks() of the pages of export_blocks() is identical to blocks.qs2 of the run", {
  p <- server_project()
  run <- real_blocks(p)
  expect_true(data.table::is.data.table(run$Table))
  expect_identical(class(run$Text$line), "character")
  got <- round_trip(p, utils::capture.output(export_blocks()))
  expect_same_values(as_frames(got), as_frames(run))
  expect_same_values(got$Numbers$z[1:3], c(0.1234567890123, 1e-17, 1 / 3))
  expect_null(attr(got, "pbn_fake"))
})

# `x` with each plain double times 1 + `by`: the last digits of another
# platform.
shifted <- function(x, by) {
  return(rapply(x, function(v) return(v * (1 + by)), "numeric", how = "replace"))
}

test_that("expect_same_values() accepts imported numbers that differ by 1e-15 relative, and fails for 1e-9 and for any other change", {
  p <- server_project()
  run <- as_frames(real_blocks(p))
  got <- as_frames(round_trip(p, utils::capture.output(export_blocks())))
  near <- shifted(got, 1e-15)
  expect_false(identical(near$Long$x, got$Long$x))
  expect_same_values(near, run)
  expect_failure(expect_same_values(shifted(got, 1e-9), run))
  # The tolerance is relative, so it also holds for the number 1e-17.
  small <- got
  small$Numbers$z[2] <- 1e-17 * (1 + 1e-9)
  expect_failure(expect_same_values(small, run))
  # Each change below is in one place, and all numbers are near.
  changes <- list(
    integer = function(x) {
      x$Numbers$a[1] <- 2L
      return(x)
    },
    text = function(x) {
      x$Text[1] <- "Line 1"
      return(x)
    },
    name = function(x) {
      names(x$Long)[2] <- "y"
      return(x)
    },
    attribute = function(x) {
      attr(x$Long, "unit") <- "a"
      return(x)
    },
    class_of_column = function(x) {
      x$Long$i <- as.numeric(x$Long$i)
      return(x)
    },
    missing = function(x) {
      x$Numbers$z[1] <- NA
      return(x)
    }
  )
  for (k in names(changes)) {
    expect_failure(expect_same_values(changes[[k]](near), run, label = k), k)
  }
})

test_that("export_blocks() prints every block, the character vector too", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  fields <- header_fields(lines)
  blocks <- unique(vapply(fields, function(f) return(f[4]), character(1)))
  expect_identical(blocks, as.character(1:7))
})

test_that("each page of export_blocks() has a header line and at most 34 text lines, and the md5 of the header is that of its text lines", {
  p <- server_project()
  lines <- utils::capture.output(out <- export_blocks())
  expect_identical(out, lines)
  expect_match(
    lines[1],
    "^pbn-blocks v01 run [0-9]{4}-[0-9]{2}-[0-9]{2} block 1/7 page 1/1 md5 [0-9a-f]{8}$"
  )
  heads <- header_at(lines)
  fields <- header_fields(lines)
  run_date <- qs2::qs_read(results_path(p, "real", "results.qs2"))$manifest$run_date
  for (j in seq_along(heads)) {
    text <- lines[page_text_at(lines, heads[j])]
    expect_true(length(text) >= 1 && length(text) <= 34, info = lines[heads[j]])
    tmp <- tempfile()
    writeBin(charToRaw(paste(text, collapse = "\n")), tmp)
    expect_identical(
      fields[[j]][8],
      substr(unname(tools::md5sum(tmp)), 1, 8),
      info = lines[heads[j]]
    )
    unlink(tmp)
    expect_identical(fields[[j]][2:3], c("v01", run_date))
  }
  blocks <- vapply(fields, function(f) return(f[4]), character(1))
  expect_true(all(vapply(fields, function(f) return(f[5]), character(1)) == "7"))
  # The block Long, block 6, has more than one page.
  long <- fields[blocks == "6"]
  expect_gt(length(long), 1)
  expect_identical(
    vapply(long, function(f) return(paste0(f[6], "/", f[7])), character(1)),
    paste0(seq_along(long), "/", length(long))
  )
})

test_that("each header line of the pages of real data has no token fake", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  heads <- lines[header_at(lines)]
  expect_gt(length(heads), 7)
  expect_identical(sum(endsWith(heads, " fake")), 0L)
})

test_that("each header line of the pages of fake data ends with the token fake", {
  p <- server_project(one_file = TRUE)
  lines <- utils::capture.output(export_blocks())
  heads <- lines[header_at(lines)]
  expect_gt(length(heads), 7)
  expect_true(all(grepl(
    "^pbn-blocks v01 run [0-9-]+ block [0-9]+/7 page [0-9]+/[0-9]+ md5 [0-9a-f]{8} fake$",
    heads
  )))
})

test_that("import_blocks() of fake pages keeps the values and gives the list the attribute pbn_fake TRUE", {
  p <- server_project(one_file = TRUE)
  run <- qs2::qs_read(results_path(p, "fake", "blocks.qs2"))
  write_export(p, utils::capture.output(export_blocks()))
  import_error(p)
  got <- real_blocks(p)
  expect_identical(attr(got, "pbn_fake"), TRUE)
  attr(got, "pbn_fake") <- NULL
  expect_same_values(as_frames(got), as_frames(run))
})

test_that("a file whose header lines disagree on the token fake stops import_blocks()", {
  p <- server_project(one_file = TRUE)
  lines <- utils::capture.output(export_blocks())
  h <- header_at(lines)[1]
  lines[h] <- sub(" fake$", "", lines[h])
  write_export(p, lines)
  expect_identical(
    import_error(p),
    paste0(
      "The header lines disagree on the token fake: some end with it and ",
      "some do not. Keep the pages of one export only."
    )
  )
})

test_that("a changed digit on a page stops import_blocks(), and the error names the block and the page", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  heads <- header_at(lines)
  long <- heads[grepl(" block 6/7 page 2/", lines[heads])]
  i <- page_text_at(lines, long)[1]
  expect_match(lines[i], "[0-9]")
  changed <- lines
  changed[i] <- sub("([0-9])", "\\1\\1", lines[i])
  expect_false(identical(changed[i], lines[i]))
  write_export(p, changed)
  expect_match(
    import_error(p),
    "^The block 6, page 2 of [0-9]+: the md5 of its lines is [0-9a-f]{8}, and its header line says"
  )
})

test_that("a change to the text of any page stops import_blocks(), and names that block and page", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  for (h in header_at(lines)) {
    f <- regmatches(lines[h], regexec(page_header_pattern, lines[h]))[[1]]
    i <- utils::tail(page_text_at(lines, h), 1)
    changed <- lines
    changed[i] <- sub(".$", "#", lines[i])
    expect_false(identical(changed[i], lines[i]))
    write_export(p, changed)
    expect_match(
      import_error(p),
      paste0("^The block ", f[4], ", page ", f[6], " of ", f[7], ": the md5 "),
      info = lines[h]
    )
  }
})

test_that("a missing page or a missing block stops import_blocks(), and the error names the block and the page", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  heads <- header_at(lines)
  first <- heads[grepl(" block 6/7 page 1/", lines[heads])]
  write_export(p, lines[-c(first, page_text_at(lines, first))])
  expect_match(import_error(p), "^The block 6, page 1 of [0-9]+ is missing from the file\\.$")
  text <- heads[grepl(" block 4/7 ", lines[heads])]
  write_export(p, lines[-c(text, page_text_at(lines, text))])
  expect_identical(
    import_error(p),
    "The block 4, page 1 of its pages is missing from the file."
  )
})

test_that("a page twice with the same text counts once, and a page twice with other text stops import_blocks()", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  run <- real_blocks(p)
  heads <- header_at(lines)
  page <- c(heads[1], page_text_at(lines, heads[1]))
  got <- round_trip(p, c(lines, lines[page]))
  expect_same_values(as_frames(got), as_frames(run))
  # The same page from another export: other text, and its own right md5.
  other <- lines[page]
  other[2] <- sub("0.1234567890123", "0.2234567890123", other[2], fixed = TRUE)
  expect_false(identical(other[2], lines[page][2]))
  other[1] <- sub(
    "md5 [0-9a-f]{8}$",
    paste0("md5 ", page_md5(other[-1])),
    other[1]
  )
  write_export(p, c(lines, other))
  expect_identical(
    import_error(p),
    paste0(
      "The block 1, page 1 comes twice in the file, with other lines. Keep ",
      "the page of one export only."
    )
  )
})

test_that("import_blocks() ignores trailing white space, empty lines and the lines before the first header line", {
  p <- local_project()
  pages <- pages_of(c(0.1, 1 / 3))
  write_export(p, c("> pbn::export_blocks()", "", paste0(pages, "  \t"), "", ""))
  import_error(p)
  expect_same_values(real_blocks(p), list(a = c(0.1, 1 / 3)))
})

test_that("import_blocks() evaluates the text in baseenv(), so it does not see an object of the global environment", {
  p <- local_project()
  assign("pbn_test_object", 1, envir = globalenv())
  withr::defer(rm("pbn_test_object", envir = globalenv()))
  pages <- pages_of(1)
  pages[2] <- "list(a = pbn_test_object)"
  pages[1] <- sub("md5 [0-9a-f]{8}$", paste0("md5 ", page_md5(pages[2])), pages[1])
  write_export(p, pages)
  expect_match(
    import_error(p),
    "^The block 1: R cannot read its lines: object 'pbn_test_object' not found$"
  )
})

test_that("import_blocks() of a one-file project writes real/blocks.qs2 and not fake/, and overwrites it", {
  p <- local_project()
  make_one_file_script(p)
  expect_identical(basename(scenario_dir("v01", "real", p$home)), "fake")
  write_export(p, pages_of(c(1.5, 2)))
  import_error(p)
  expect_same_values(real_blocks(p), list(a = c(1.5, 2)))
  expect_false(file.exists(results_path(p, "fake", "blocks.qs2")))
  write_export(p, pages_of("b"))
  import_error(p)
  expect_identical(real_blocks(p), list(a = "b"))
})

test_that("read_blocks() without real/blocks.qs2 returns fake/blocks.qs2 of a one-file project with a warning", {
  p <- local_project()
  make_one_file_script(p)
  dir.create(results_path(p, "fake"), recursive = TRUE)
  qs2::qs_save(list(a = "fake"), results_path(p, "fake", "blocks.qs2"))
  expect_warning(
    got <- read_blocks("v01", home = p$home),
    paste0(
      "^The numbers of v01 are fake: there is no .*v01_results/real/",
      "blocks\\.qs2, because pbn::import_blocks\\(\\) has not run\\. ",
      "pbn returns .*v01_results/fake/blocks\\.qs2\\.$"
    )
  )
  expect_identical(got, list(a = "fake"))
  expect_identical(names(formals(read_blocks)), c("version", "home"))
})

test_that("read_blocks() with real/blocks.qs2 and fake/blocks.qs2 returns real/ and gives no warning", {
  p <- local_project()
  make_one_file_script(p)
  dir.create(results_path(p, "fake"), recursive = TRUE)
  dir.create(results_path(p, "real"), recursive = TRUE)
  qs2::qs_save(list(a = "fake"), results_path(p, "fake", "blocks.qs2"))
  qs2::qs_save(list(a = "real"), results_path(p, "real", "blocks.qs2"))
  expect_no_warning(got <- read_blocks("v01", home = p$home))
  expect_identical(got, list(a = "real"))
})

# Renders the .Rmd of the lines `chunk` in the folder of `p` with
# rmarkdown::render() to Markdown, and returns the lines of the output.
render_md <- function(p, chunk) {
  rmd <- file.path(p$root, "doc.Rmd")
  writeLines(
    c("---", "title: \"Doc\"", "---", "", "```{r, warning = FALSE}", chunk, "```", "", "Text."),
    rmd
  )
  out <- rmarkdown::render(
    rmd,
    output_format = rmarkdown::md_document(),
    quiet = TRUE,
    envir = new.env()
  )
  return(readLines(out))
}

# One line of R that reads the blocks of `p` with read_blocks().
read_line <- function(p) {
  return(paste0("x <- pbn::read_blocks(\"v01\", home = \"", p$home, "\")"))
}

test_that("a rendered .Rmd that reads fake values shows FAKE DATA once at the top", {
  skip_if_not(rmarkdown::pandoc_available())
  p <- local_project()
  make_one_file_script(p)
  dir.create(results_path(p, "fake"), recursive = TRUE)
  qs2::qs_save(list(a = 1), results_path(p, "fake", "blocks.qs2"))
  out <- render_md(p, c(read_line(p), read_line(p)))
  expect_identical(out[nzchar(out)][1], "**FAKE DATA**")
  expect_identical(sum(grepl("FAKE DATA", out, fixed = TRUE)), 1L)
  # An import of fake pages is fake too.
  dir.create(results_path(p, "real"))
  qs2::qs_save(
    structure(list(a = 1), pbn_fake = TRUE),
    results_path(p, "real", "blocks.qs2")
  )
  out <- render_md(p, read_line(p))
  expect_identical(out[nzchar(out)][1], "**FAKE DATA**")
})

test_that("a rendered .Rmd that reads only real values shows no FAKE DATA", {
  skip_if_not(rmarkdown::pandoc_available())
  p <- local_project()
  make_one_file_script(p)
  dir.create(results_path(p, "real"), recursive = TRUE)
  qs2::qs_save(list(a = 1), results_path(p, "real", "blocks.qs2"))
  out <- render_md(p, read_line(p))
  expect_identical(sum(grepl("FAKE DATA", out, fixed = TRUE)), 0L)
  expect_true("Text." %in% out)
})

test_that("a run with fake_real_data = TRUE in a project that is not one-file marks real/blocks.qs2 fake, and a rendered .Rmd shows FAKE DATA", {
  skip_if_not(rmarkdown::pandoc_available())
  p <- local_project()
  write_lines(
    p$home,
    "v01_functions/blocks.R",
    c(
      "blocks <- list(",
      "  \"Rows\" = pbn::block(function(results) data.frame(n = nrow(results$models)), format = \"as_is\")",
      ")"
    )
  )
  write_lines(p$home, "v01_functions/formatters.R", plain_formatters)
  run <- save_run(p, only = c("real", "known"), fake_real_data = TRUE)
  expect_false(inherits(run$err, "error"))
  real <- results_path(p, "real", "blocks.qs2")
  expect_true(isTRUE(attr(qs2::qs_read(real), "pbn_fake")))
  # A fake scenario has no fake_real_data in its manifest, and no mark.
  known <- qs2::qs_read(results_path(p, "known", "blocks.qs2"))
  expect_null(attr(known, "pbn_fake"))
  expect_true(isTRUE(attr(read_blocks("v01", home = p$home), "pbn_fake")))
  out <- render_md(p, read_line(p))
  expect_identical(out[nzchar(out)][1], "**FAKE DATA**")
  # update_blocks() writes the mark too.
  unlink(real)
  utils::capture.output(update_blocks())
  expect_true(isTRUE(attr(qs2::qs_read(real), "pbn_fake")))
})

# The project of local_project(), with the
# manuscript manuscript/built/v01/paper.qmd of the lines `qmd`.
rule_project <- function(qmd, one_file = TRUE, env = parent.frame()) {
  p <- local_project(env = env)
  if (one_file) {
    make_one_file_script(p)
  }
  write_lines(p$home, "manuscript/built/v01/paper.qmd", qmd)
  return(p)
}

# The rows of the rule `rule` of check_project() for the project `p`.
rule_rows <- function(p, rule = "built_reads_source") {
  found <- project_findings(p$home)
  return(found[found$rule == rule, c("status", "path", "detail")])
}

# A qmd file with the R chunk `code`.
qmd_with <- function(code) {
  return(c("# Results", "", "```{r}", code, "```"))
}

# Writes the raw values `x` as v01_results/real/blocks.qs2 of `p`.
save_real <- function(p, x = list(a = 1)) {
  dir.create(results_path(p, "real"), recursive = TRUE, showWarnings = FALSE)
  qs2::qs_save(x, results_path(p, "real", "blocks.qs2"))
  return(invisible(p))
}

# The FAIL row of built_reads_source for paper.qmd with the detail `x`.
source_fail <- function(x) {
  return(data.frame(
    status = "FAIL",
    path = "manuscript/built/v01/paper.qmd",
    detail = with_fix(
      "built_reads_source",
      paste0("manuscript/built/v01/paper.qmd: ", x)
    )
  ))
}

# The detail of built_reads_source for a read_results("v01") call.
results_detail <- paste0(
  "v01 is a one-file version, so a manuscript reads read_blocks() or ",
  "txt(), and these calls do not: pbn::read_results(\"v01\")"
)

test_that("built_reads_source fails a one-file built .qmd that calls read_results()", {
  p <- rule_project(qmd_with(c(
    "b <- pbn::read_blocks(\"v01\")",
    "r <- pbn::read_results(\"v01\")"
  )))
  save_real(p)
  expect_identical(rule_rows(p), source_fail(results_detail), ignore_attr = TRUE)
  expect_rule_red("built_reads_source", project_findings(p$home))
})

test_that("built_reads_source fails a one-file built .qmd that calls neither read_blocks() nor txt()", {
  p <- rule_project(c("# Results", "", "No numbers."))
  save_real(p)
  expect_identical(
    rule_rows(p),
    source_fail("it calls neither read_blocks() nor txt()"),
    ignore_attr = TRUE
  )
})

test_that("built_reads_source fails a one-file built .qmd that calls read_blocks(\"v01\") when real/blocks.qs2 is absent", {
  p <- rule_project(qmd_with("b <- pbn::read_blocks(\"v01\")"))
  dir.create(results_path(p, "fake"), recursive = TRUE)
  qs2::qs_save(list(a = 1), results_path(p, "fake", "blocks.qs2"))
  expect_identical(
    rule_rows(p),
    source_fail(paste0(
      "there is no v01_results/real/blocks.qs2, so the numbers of v01 are ",
      "fake and the manuscript is a draft"
    )),
    ignore_attr = TRUE
  )
})

test_that("built_reads_source fails a one-file built .qmd when real/blocks.qs2 has pbn_fake TRUE", {
  p <- rule_project(qmd_with("b <- pbn::read_blocks(\"v01\")"))
  save_real(p, structure(list(a = 1), pbn_fake = TRUE))
  expect_identical(
    rule_rows(p),
    source_fail(paste0(
      "v01_results/real/blocks.qs2 comes from the pages of fake data of ",
      "pbn::export_blocks(), so the numbers of v01 are fake and the ",
      "manuscript is a draft"
    )),
    ignore_attr = TRUE
  )
})

test_that("built_reads_source passes a one-file built .qmd that calls read_blocks(\"v01\") or txt() when real/blocks.qs2 exists", {
  p <- rule_project(qmd_with("b <- pbn::read_blocks(\"v01\")"))
  save_real(p)
  expect_identical(rule_rows(p)$status, "PASS")
  expect_rule_green("built_reads_source", project_findings(p$home))
  expect_identical(rule_rows(p, "built_reads_own_version")$status, "PASS")
  write_lines(
    p$home,
    "manuscript/built/v01/paper.qmd",
    c("The effect is `r pbn::txt(\"Effect\", version = \"v01\")`.")
  )
  expect_identical(rule_rows(p)$status, "PASS")
})

test_that("built_reads_source parses the run script and runs nothing: a run script that stops when it runs is still one-file", {
  p <- rule_project(qmd_with(c(
    "b <- pbn::read_blocks(\"v01\")",
    "r <- pbn::read_results(\"v01\")"
  )), one_file = FALSE)
  make_one_file_script(p)
  script <- file.path(p$home, "v01_run.R")
  writeLines(c("stop(\"this run script MUST NOT run\")", readLines(script)), script)
  expect_error(
    source(file.path(p$home, "v01_run.R"), local = new.env()),
    "this run script MUST NOT run",
    fixed = TRUE
  )
  save_real(p)
  expect_identical(rule_rows(p), source_fail(results_detail), ignore_attr = TRUE)
})

test_that("built_reads_source fails the built .qmd of a project that is not one-file when it calls read_blocks()", {
  p <- rule_project(qmd_with("b <- read_blocks(\"v01\")"), one_file = FALSE)
  save_real(p)
  expect_identical(
    rule_rows(p),
    source_fail(paste0(
      "v01 is not a one-file version, so a manuscript reads read_results(), ",
      "and these calls do not: read_blocks(\"v01\")"
    )),
    ignore_attr = TRUE
  )
  write_lines(p$home, "manuscript/built/v01/paper.qmd", qmd_with("r <- pbn::read_results(\"v01\")"))
  expect_identical(rule_rows(p)$status, "PASS")
})

test_that("built_reads_own_version fails a read_blocks() call with another version or no version", {
  p <- rule_project(qmd_with(c(
    "a <- pbn::read_blocks(\"v01\")",
    "b <- pbn::read_blocks(\"v02\")",
    "c <- read_blocks()"
  )))
  expect_identical(
    rule_rows(p, "built_reads_own_version"),
    data.frame(
      status = "FAIL",
      path = "manuscript/built/v01/paper.qmd",
      detail = with_fix(
        "built_reads_own_version",
        paste0(
          "manuscript/built/v01/paper.qmd: a manuscript in ",
          "manuscript/built/v01/ reads only the version \"v01\", and these ",
          "calls do not: pbn::read_blocks(\"v02\"); read_blocks()"
        )
      )
    ),
    ignore_attr = TRUE
  )
})


# The hex mode of export_blocks(): xz-compressed hex lines with a checksum
# each, for a server read from the screen.

# The lines of export_blocks(hex = TRUE) of the project `p`.
hex_export <- function(p) {
  return(utils::capture.output(export_blocks(hex = TRUE)))
}

# The positions of the hex lines `lines` with the line numbers `i`.
hex_at <- function(lines, i) {
  return(match(sprintf("%04d", i), substr(lines, 1, 4)))
}

test_that("import_blocks() of export_blocks(hex = TRUE) writes the same blocks.qs2 as the plain pages", {
  p <- server_project()
  run <- real_blocks(p)
  plain <- round_trip(p, utils::capture.output(export_blocks()))
  lines <- hex_export(p)
  expect_match(
    lines[1],
    paste0(
      "^pbn-hex v01 run [0-9]{4}-[0-9]{2}-[0-9]{2} bytes [0-9]+ lines ",
      "[0-9]+ md5 [0-9a-f]{32}$"
    )
  )
  expect_true(all(grepl("^[0-9]{4} [0-9]{5} [0-9a-f]{1,192}$", lines[-1])))
  expect_gt(length(lines), 4)
  got <- round_trip(p, lines)
  expect_identical(got, plain)
  expect_same_values(as_frames(got), as_frames(run))
})

test_that("each hex line of export_blocks(hex = TRUE) fits the width of the console, and import_blocks() reads it", {
  p <- server_project()
  plain <- round_trip(p, utils::capture.output(export_blocks()))
  for (w in c(60L, 120L)) {
    lines <- withr::with_options(list(width = w), hex_export(p))
    expect_true(all(nchar(lines[-1]) <= w))
    expect_identical(round_trip(p, lines), plain)
  }
  lines <- utils::capture.output(export_blocks(hex = TRUE, width = 50))
  expect_true(all(nchar(lines[-1]) <= 50))
  expect_identical(round_trip(p, lines), plain)
  expect_error(
    export_blocks(hex = TRUE, width = 20),
    "`width` must be a whole number of 27 or more."
  )
})

test_that("a changed hex digit stops import_blocks(), and the error names every bad line", {
  p <- server_project()
  lines <- hex_export(p)
  at <- hex_at(lines, c(2, 3))
  changed <- lines
  for (i in at) {
    hex <- substring(changed[i], 12)
    first <- substr(hex, 1, 1)
    substr(hex, 1, 1) <- if (first == "7") "8" else "7"
    changed[i] <- paste0(substr(changed[i], 1, 11), hex)
  }
  write_export(p, changed)
  expect_identical(
    import_error(p),
    "Read these lines of hex again from the screen. Wrong checksum: 2, 3."
  )
  # The lines read again, at the end of the file, and a header line with
  # more white space.
  changed[1] <- paste0(" ", sub(" run ", "  run ", changed[1]))
  write_export(p, c(changed, lines[at]))
  expect_identical(import_error(p), "no error")
  write_export(p, lines[-hex_at(lines, 4)])
  expect_identical(
    import_error(p),
    "Read these lines of hex again from the screen. Missing: 4."
  )
})

test_that("import_blocks() maps O to 0 in a hex line and drops the marker of an unsure read", {
  p <- server_project()
  plain <- round_trip(p, utils::capture.output(export_blocks()))
  lines <- hex_export(p)
  i <- hex_at(lines, 1)
  expect_match(lines[i], "0")
  lines[i] <- paste0(gsub("0", "O", lines[i]), " \u27e8?\u27e9")
  got <- round_trip(p, lines)
  expect_identical(got, plain)
})

# The session information of export_blocks(): the pages after the blocks,
# and v01_results/real/session_info.txt of import_blocks().

# The value of v01_results/real/session_info.txt of `p`, or NULL.
real_session <- function(p) {
  file <- results_path(p, "real", "session_info.txt")
  if (!file.exists(file)) {
    return(NULL)
  }
  return(eval(parse(file, encoding = "UTF-8"), envir = baseenv()))
}

# The lines `lines` without the pages of the session information.
without_session <- function(lines) {
  return(lines[seq_len(grep("^pbn-session ", lines)[1] - 1L)])
}

test_that("import_blocks() writes session_info.txt with the fields of the manifest of the run, from the plain pages and from the hex", {
  p <- server_project()
  manifest <- qs2::qs_read(results_path(p, "real", "results.qs2"))$manifest
  fields <- c(
    "pbn_version", "r_version", "run_date", "version", "scenario",
    "source_md5", "packages"
  )
  for (hex in c(FALSE, TRUE)) {
    unlink(results_path(p, "real", "session_info.txt"))
    lines <- utils::capture.output(export_blocks(hex = hex))
    write_export(p, lines)
    expect_identical(import_error(p), "no error")
    got <- real_session(p)
    expect_identical(got[fields], manifest[fields])
    expect_identical(got$platform, R.version$platform)
    expect_identical(got$sysname, Sys.info()[["sysname"]])
    expect_identical(got$running, utils::sessionInfo()$running)
  }
})

test_that("the pages of the session information have a header line with an md5, and a changed character stops import_blocks()", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  h <- grep("^pbn-session ", lines)
  expect_gt(length(h), 0)
  expect_match(
    lines[h[1]],
    "^pbn-session v01 run [0-9-]+ page 1/[0-9]+ md5 [0-9a-f]{8}$"
  )
  changed <- lines
  changed[h[1] + 1] <- paste0(changed[h[1] + 1], "#")
  write_export(p, changed)
  expect_match(
    import_error(p),
    "^The session information, page 1 of [0-9]+: the md5 of its lines is"
  )
})

test_that("session pages of another export, or a session page twice with other text, stop import_blocks()", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  h <- grep("^pbn-session ", lines)[1]
  other <- lines
  other[h] <- sub(" run [0-9-]+ ", " run 1999-01-01 ", other[h])
  write_export(p, other)
  expect_match(import_error(p), "^The session information and the blocks come from different exports")
  page <- lines[h:(h + 1)]
  page[2] <- "list(pbn_version = \"0\")"
  page[1] <- sub("md5 [0-9a-f]{8}$", paste0("md5 ", page_md5(page[2])), page[1])
  write_export(p, c(lines, page))
  expect_match(import_error(p), "^The session information, page 1 comes twice in the file, with other lines")
  expect_false(file.exists(results_path(p, "real", "session_info.txt")))
})

test_that("an export without the session information still imports, and writes no session_info.txt", {
  p <- server_project()
  run <- real_blocks(p)
  dir.create(results_path(p, "real"), recursive = TRUE, showWarnings = FALSE)
  writeLines("list(old = 1)", results_path(p, "real", "session_info.txt"))
  got <- round_trip(p, without_session(utils::capture.output(export_blocks())))
  expect_same_values(as_frames(got), as_frames(run))
  expect_null(real_session(p))
})

test_that("import_blocks() given a file in place of a version says where to save the pages", {
  expect_error(
    import_blocks("/tmp/export_v03.txt"),
    "`version` must be a version such as \"v03\", not \"/tmp/export_v03.txt\". Save the pages of pbn::export_blocks() as <version>_results/real/export_blocks.txt, then call pbn::import_blocks(\"<version>\").",
    fixed = TRUE
  )
  expect_error(import_blocks("v03_results"), "not \"v03_results\"", fixed = TRUE)
})
