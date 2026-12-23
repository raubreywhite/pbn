# export_blocks() and import_blocks(), and the rule built_reads_source.

# The blocks of the round trip: each kind of column, numbers with 17
# significant digits, all-NA columns, a zero-row data.frame, a column order
# that is not alphabetical, a character column, a data.table, a block of
# more than one page and a block of the real results.
server_blocks_lines <- c(
  "blocks <- list(",
  "  \"Numbers\" = writeit::block(function(results) data.frame(",
  "    z = c(0.1234567890123, 1e-17, 1 / 3, -2.5),",
  "    a = c(1L, NA, 3L, 4L),",
  "    chr = c(\"a\", NA, \"\\u2265 18\", \"d\"),",
  "    lgl = c(TRUE, FALSE, NA, TRUE)",
  "  ), format = \"as_is\"),",
  "  \"All NA\" = writeit::block(function(results) data.frame(",
  "    num = c(NA_real_, NA_real_), chr = c(NA_character_, NA_character_),",
  "    lgl = c(NA, NA)",
  "  ), format = \"as_is\"),",
  "  \"No rows\" = writeit::block(function(results) data.frame(y = numeric(0), x = character(0)), format = \"as_is\"),",
  "  \"Text\" = writeit::block(function(results) data.frame(line = c(\"Line one\", NA, \"One third\")), format = \"lines_of\"),",
  "  \"Table\" = writeit::block(function(results) data.table::data.table(g = c(\"b\", \"a\"), n = c(2L, 1L)), format = \"as_is\"),",
  "  \"Long\" = writeit::block(function(results) data.frame(i = 1:150, x = (1:150) / 7), format = \"as_is\"),",
  "  \"Models\" = writeit::block(function(results) results$models, format = \"as_is\")",
  ")"
)

# A project of local_project() with the blocks of server_blocks_lines, run
# and saved in this R session. The session stays initialised for the test.
# `one_file = TRUE` makes it a one-file project, whose real results are in
# fake/ with fake_real_data TRUE.
server_project <- function(one_file = FALSE, env = parent.frame()) {
  p <- local_project(env = env)
  write_lines(p$home, "manuscript/blocks.R", server_blocks_lines)
  write_lines(p$home, "manuscript/formatters.R", plain_formatters)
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

# The path `...` under results/v001/ of the project `p`.
results_path <- function(p, ...) {
  return(file.path(p$home, "results/v001", ...))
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

# Writes the lines `lines` as results/v001/real/export_blocks.txt of `p`.
write_export <- function(p, lines) {
  dir.create(results_path(p, "real"), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, results_path(p, "real", "export_blocks.txt"))
  return(invisible(lines))
}

# The error message of import_blocks("v001") for the project `p`, or
# "no error".
import_error <- function(p) {
  err <- tryCatch(
    {
      utils::capture.output(import_blocks("v001", home = p$home))
      NULL
    },
    error = function(e) return(e)
  )
  if (is.null(err)) {
    return("no error")
  }
  return(conditionMessage(err))
}

# The values of results/v001/real/blocks.qs2 of `p`, without their stamp, or
# NULL when it is not there.
real_blocks <- function(p) {
  file <- results_path(p, "real", "blocks.qs2")
  if (!file.exists(file)) {
    return(NULL)
  }
  values <- qs2::qs_read(file)
  attr(values, "writeit_blocks") <- NULL
  return(values)
}

# The stamp of results/v001/real/blocks.qs2 of `p`.
real_stamp <- function(p) {
  return(blocks_stamp_of(qs2::qs_read(results_path(p, "real", "blocks.qs2"))))
}

# The value of results/v001/real/session_info.txt of `p`, or NULL.
real_session <- function(p) {
  file <- results_path(p, "real", "session_info.txt")
  if (!file.exists(file)) {
    return(NULL)
  }
  return(eval(parse(file, encoding = "UTF-8"), envir = baseenv()))
}

# Saves `lines` as the export of `p`, deletes real/blocks.qs2, runs
# import_blocks(), and returns the values of the new real/blocks.qs2, or
# NULL when the import wrote none.
round_trip <- function(p, lines) {
  write_export(p, lines)
  unlink(results_path(p, "real", "blocks.qs2"))
  import_error(p)
  return(real_blocks(p))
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

# The pages of export_blocks() for the one value `value` with the name
# "a", as the server prints them, with the token fake when `fake` is TRUE.
pages_of <- function(value, fake = FALSE) {
  stamp <- list(
    schema = 2L,
    results_md5 = strrep("a", 32),
    results_file = "results.qs2",
    code_md5 = strrep("b", 32),
    source_md5 = c("v001_functions/_cfg.R" = strrep("c", 32)),
    run_all = TRUE,
    version = "v001",
    scenario = "real",
    sim = 1L,
    fake = fake,
    manifest_extra = list()
  )
  ctx <- list(
    version = "v001",
    run_date = "2026-11-27",
    fake = fake,
    manifest = list(version = "v001", run_date = "2026-11-27"),
    values = structure(list(a = value), writeit_blocks = stamp)
  )
  return(export_lines(ctx))
}

# The pages `lines` after a change of their text, as an export of that text
# prints them: each header line gets the md5 of its page, and the export of all
# pages. `digest` TRUE also writes the digest of the changed values.
signed_again <- function(lines, digest = TRUE) {
  heads <- grep("^pbn-(blocks|session) ", lines)
  text <- lapply(heads, function(h) return(page_text_at(lines, h)))
  session <- startsWith(lines[heads], "pbn-session ")
  if (digest) {
    now <- eval(parse(text = lines[unlist(text[session])]))$values_md5
    new <- values_md5(lines[unlist(text[!session])])
    lines <- sub(now, new, lines, fixed = TRUE)
  }
  export <- page_md5(lines[unlist(text)])
  for (i in seq_along(heads)) {
    h <- sub("export [0-9a-f]{8}", paste("export", export), lines[heads[i]])
    lines[heads[i]] <- sub(
      "md5 [0-9a-f]{8}",
      paste("md5", page_md5(lines[text[[i]]])),
      h
    )
  }
  return(lines)
}

test_that("import_blocks() of the pages of export_blocks() gives the values and the stamp of the run", {
  p <- server_project()
  run <- real_blocks(p)
  stamp <- real_stamp(p)
  expect_true(data.table::is.data.table(run$Table))
  expect_identical(class(run$Text$line), "character")
  got <- round_trip(p, utils::capture.output(export_blocks()))
  # The table is a data.table again, with its pointer.
  expect_same_values(got, run)
  expect_same_values(got$Numbers$z[1:3], c(0.1234567890123, 1e-17, 1 / 3))
  expect_identical(real_stamp(p), stamp)
  expect_false(stamp$fake)
  # The readers of writeit take the imported file.
  file <- results_path(p, "real", "blocks.qs2")
  code <- file.path(p$home, "manuscript/blocks.R")
  expect_identical(
    names(writeit::read_blocks(file, code, blocks_only = TRUE)),
    names(run)
  )
})

# `x` with each plain double times 1 + `by`: the last digits of another
# platform.
shifted <- function(x, by) {
  return(rapply(
    x,
    function(v) return(v * (1 + by)),
    "numeric",
    how = "replace"
  ))
}

test_that("expect_same_values() accepts imported numbers that differ by 1e-15 relative, and fails for 1e-9 and for any other change", {
  p <- server_project()
  run <- as_frames(real_blocks(p))
  got <- as_frames(round_trip(p, utils::capture.output(export_blocks())))
  near <- shifted(got, 1e-15)
  expect_false(identical(near$Long$x, got$Long$x))
  expect_same_values(near, run)
  expect_failure(expect_same_values(shifted(got, 1e-9), run))
  # With the tolerance 1e-15 of the hex route, a change of the last digits
  # passes, and one of 1e-14 fails.
  last <- shifted(got, 4e-16)
  expect_false(identical(last$Long$x, got$Long$x))
  expect_same_values(last, got, tolerance = 1e-15)
  for (by in c(1e-14, 1e-9)) {
    expect_failure(expect_same_values(shifted(got, by), got, tolerance = 1e-15))
  }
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
  blocks <- unique(vapply(fields, function(f) return(f[5]), character(1)))
  expect_identical(blocks, as.character(1:7))
})

test_that("each page of export_blocks() has a header line and at most 34 text lines, and the md5 of the header is that of its text lines", {
  p <- server_project()
  lines <- utils::capture.output(out <- export_blocks())
  expect_identical(out, lines)
  expect_match(
    lines[1],
    "^pbn-blocks v001 run [0-9]{4}-[0-9]{2}-[0-9]{2} export [0-9a-f]{8} block 1/7 page 1/1 md5 [0-9a-f]{8}$"
  )
  heads <- header_at(lines)
  fields <- header_fields(lines)
  run_date <- qs2::qs_read(results_path(
    p,
    "real",
    "results.qs2"
  ))$manifest$run_date
  for (j in seq_along(heads)) {
    text <- lines[page_text_at(lines, heads[j])]
    expect_true(length(text) >= 1 && length(text) <= 34, info = lines[heads[j]])
    tmp <- tempfile()
    writeBin(charToRaw(paste(text, collapse = "\n")), tmp)
    expect_identical(
      fields[[j]][9],
      substr(unname(tools::md5sum(tmp)), 1, 8),
      info = lines[heads[j]]
    )
    unlink(tmp)
    expect_identical(fields[[j]][2:3], c("v001", run_date))
  }
  blocks <- vapply(fields, function(f) return(f[5]), character(1))
  expect_true(all(
    vapply(fields, function(f) return(f[6]), character(1)) == "7"
  ))
  # The block Long, block 6, has more than one page.
  long <- fields[blocks == "6"]
  expect_gt(length(long), 1)
  expect_identical(
    vapply(long, function(f) return(paste0(f[7], "/", f[8])), character(1)),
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
    "^pbn-blocks v001 run [0-9-]+ export [0-9a-f]{8} block [0-9]+/7 page [0-9]+/[0-9]+ md5 [0-9a-f]{8} fake$",
    heads
  )))
})

test_that("import_blocks() of fake pages keeps the values, and the stamp says that they are fake", {
  p <- server_project(one_file = TRUE)
  run <- qs2::qs_read(results_path(p, "fake", "blocks.qs2"))
  write_export(p, utils::capture.output(export_blocks()))
  expect_identical(import_error(p), "no error")
  expect_true(real_stamp(p)$fake)
  expect_identical(real_stamp(p), blocks_stamp_of(run))
  attr(run, "writeit_blocks") <- NULL
  expect_same_values(as_frames(real_blocks(p)), as_frames(run))
})

test_that("import_blocks() accepts an export with the session information, and stops on one without it, because it holds the stamp", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  unlink(results_path(p, "real", "blocks.qs2"))
  write_export(p, lines)
  expect_identical(import_error(p), "no error")
  expect_identical(length(real_blocks(p)), 7L)
  unlink(results_path(p, "real", "blocks.qs2"))
  first <- grep("^pbn-session ", lines)[1]
  write_export(p, lines[seq_len(first - 1)])
  expect_match(import_error(p), "^The file has no session information")
  expect_null(real_blocks(p))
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
      paste0("^The block ", f[5], ", page ", f[7], " of ", f[8], ": the md5 "),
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
  expect_match(
    import_error(p),
    "^The block 6, page 1 of [0-9]+ is missing from the file\\.$"
  )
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
  write_export(
    p,
    c("> pbn::export_blocks()", "", paste0(pages, "  \t"), "", "")
  )
  import_error(p)
  expect_same_values(real_blocks(p), list(a = c(0.1, 1 / 3)))
})

test_that("import_blocks() evaluates the text in baseenv(), so it does not see an object of the global environment", {
  p <- local_project()
  assign("pbn_test_object", 1, envir = globalenv())
  withr::defer(rm("pbn_test_object", envir = globalenv()))
  pages <- pages_of(1)
  pages[2] <- "list(a = pbn_test_object)"
  write_export(p, signed_again(pages))
  expect_match(
    import_error(p),
    "^The block 1: R cannot read its lines: object 'pbn_test_object' not found$"
  )
})

test_that("import_blocks() of a one-file project writes real/blocks.qs2 and not fake/, and overwrites it", {
  p <- local_project()
  make_one_file_script(p)
  expect_identical(basename(scenario_dir("v001", "real", p$home)), "fake")
  write_export(p, pages_of(c(1.5, 2)))
  import_error(p)
  expect_same_values(real_blocks(p), list(a = c(1.5, 2)))
  expect_false(file.exists(results_path(p, "fake", "blocks.qs2")))
  write_export(p, pages_of("b"))
  import_error(p)
  expect_identical(real_blocks(p), list(a = "b"))
})

# The path that a draft names, and a chunk that reads it.
right_path <- "../../../../results/v001/real/blocks.qs2"
read_code <- function(path = right_path) {
  return(paste0(
    "x <- writeit::read_blocks(\"",
    path,
    "\", \"../../../blocks.R\")"
  ))
}

# Writes the lines `lines` as the file `file` of resources/ of the draft
# `draft` of `p`.
write_source <- function(
  p,
  lines,
  file = "manuscript.qmd",
  draft = "v001_m01"
) {
  rel <- file.path("manuscript/built", draft, "resources", file)
  return(write_lines(p$home, rel, lines))
}

# A one-file project with imported real blocks, or those of fake pages, and a
# draft with the lines `lines`.
rule_project <- function(lines, fake = FALSE, env = parent.frame()) {
  p <- local_project(env = env)
  make_one_file_script(p)
  write_export(p, pages_of(1, fake = fake))
  import_error(p)
  write_source(p, lines)
  return(p)
}

# The findings of built_reads_source for the project `p`.
source_rows <- function(p) {
  found <- project_findings(p$home)
  return(found[found$rule == "built_reads_source", ])
}

# The FAIL row of a wrong text `text` in the line `line` of manuscript.qmd, without
# the fix.
wrong_text <- function(line, text, file = "manuscript.qmd") {
  return(paste0(
    "manuscript/built/v001_m01/resources/",
    file,
    ":",
    line,
    ": \"",
    text,
    "\" is not \"",
    right_path,
    "\", the real blocks of the server"
  ))
}

# The FAIL row of the text read_results in the line `line` of `file`, without the fix.
results_text <- function(line, file) {
  return(paste0(
    "manuscript/built/v001_m01/resources/",
    file,
    ":",
    line,
    ": read_results() reads a results file, and nothing shows whether its numbers are fake"
  ))
}

no_text <- paste0(
  "manuscript/built/v001_m01: no file of resources/ names \"",
  right_path,
  "\", the real blocks of the server"
)

test_that("built_reads_source passes a draft that names the imported real blocks, in a chunk or in inline code", {
  p <- rule_project(c("```{r}", read_code(), "```"))
  expect_rule_green("built_reads_source", project_findings(p$home))
  write_source(
    p,
    paste0("It is `r writeit::txt(\"a\", path = '", right_path, "')`.")
  )
  expect_identical(source_rows(p)$status, "PASS")
  # The .R file of resources/ can name it for the .qmd file.
  write_source(p, "source(\"setup.R\")")
  write_source(p, read_code(), "setup.R")
  expect_identical(source_rows(p)$status, "PASS")
})

test_that("built_reads_source fails a draft that reads no value", {
  p <- rule_project("No number.")
  expect_rule_red("built_reads_source", project_findings(p$home))
  expect_identical(
    source_rows(p)$detail,
    with_fix("built_reads_source", no_text)
  )
})

test_that("built_reads_source fails each other text with .qs2, also in a comment and beside the right one", {
  others <- c(
    "../../../../results/v001/fake/blocks.qs2",
    "../../../../../other/results/v001/real/blocks.qs2",
    "results/v001/real/blocks.qs2",
    "../../../../results/v001/real/blocks.qs2.bak"
  )
  for (other in others) {
    p <- rule_project(c(read_code(), paste("#", other)))
    expect_identical(
      source_rows(p)$detail,
      with_fix("built_reads_source", wrong_text(2, other)),
      info = other
    )
  }
})

test_that("built_reads_source fails the text read_results, because the results of this computer are fake", {
  p <- rule_project(c(read_code(), "r <- pbn::read_results(\"v001\")"))
  expect_identical(
    source_rows(p)$detail,
    with_fix("built_reads_source", results_text(2, "manuscript.qmd"))
  )
  # The same in a project that is not one-file, on fake or real values.
  q <- local_project()
  write_source(
    q,
    c("x", "r <- pbn::read_results(\"v001\", scenario = \"known\")")
  )
  expect_identical(
    source_rows(q)$detail,
    with_fix("built_reads_source", results_text(2, "manuscript.qmd"))
  )
})

test_that("built_reads_source fails a draft whose only right path is in an .Rmd file, which render_built() does not render", {
  p <- rule_project("No number.")
  write_source(p, read_code(), "manuscript.Rmd")
  expect_identical(
    source_rows(p)$detail,
    with_fix("built_reads_source", no_text)
  )
})

test_that("built_reads_source reads a hidden file: read_results() in resources/.setup.R fails", {
  p <- rule_project(read_code())
  write_source(p, "r <- pbn::read_results(\"v001\")", ".setup.R")
  expect_identical(
    source_rows(p)$detail,
    with_fix("built_reads_source", results_text(1, ".setup.R"))
  )
})

test_that("built_reads_source reads the files that built_reads_own_version of writeit reads", {
  p <- rule_project("x")
  files <- c(
    "manuscript.qmd",
    "UPPER.QMD",
    "setup.R",
    "lower.r",
    ".setup.R",
    "parts/a.qmd",
    "parts/.deep/b.R",
    "notes.md",
    "data.csv",
    "a.R.bak",
    "old.Rmd"
  )
  draft <- "manuscript/built/v001_m01"
  for (f in files) {
    write_source(p, "x/other.qs2", f)
  }
  # The record of render_built() that the rule of writeit needs.
  write_source(
    p,
    c("name\tmd5", "values\tresults/v001/real/blocks.qs2", "fake\tFALSE"),
    "rendered.tsv"
  )
  rule <- utils::getFromNamespace("rule_built_reads_own_version", "writeit")
  theirs <- unique(rule(p$home, pbn_scope(p$home))$path)
  ours <- draft_sources(p$home, draft)
  expect_setequal(ours, file.path(draft, "resources", files[c(1:7, 11)]))
  expect_setequal(theirs, ours)
  # And the rule of pbn names each of them.
  expect_setequal(setdiff(source_rows(p)$path, draft), ours)
})

test_that("built_reads_source fails a draft on imported fake values", {
  p <- rule_project(read_code(), fake = TRUE)
  expect_identical(source_rows(p)$status, "FAIL")
  expect_match(source_rows(p)$detail, "comes from the pages of fake data")
})

test_that("built_reads_source reads the newest draft of the newest version only", {
  p <- rule_project("No number.")
  write_source(p, read_code(), draft = "v001_m02")
  expect_identical(source_rows(p)$status, "PASS")
  write_source(p, "No number.", draft = "v001_m10")
  expect_identical(source_rows(p)$path, "manuscript/built/v001_m10")
})

test_that("built_reads_source has nothing to check without the imported blocks, and in a project that is not one-file", {
  p <- rule_project("No number.")
  expect_identical(source_rows(p)$status, "FAIL")
  unlink(results_path(p, "real", "blocks.qs2"))
  expect_identical(source_rows(p)$status, "PASS")

  p <- rule_project("No number.")
  file <- file.path(p$home, "v001_run.R")
  writeLines(run_script_lines("v001", p$data_default), file)
  expect_identical(source_rows(p)$status, "PASS")
})

# A second run of the project `p` of server_project() on the same day, with other
# results, and the pages of its export.
second_export <- function(p) {
  file <- file.path(p$home, "v001_functions", "double_it.R")
  writeLines("double_it <- function(x) return(x + x)", file)
  res <- save_run(p)
  expect_false(inherits(res$err, "error"))
  return(utils::capture.output(export_blocks()))
}

test_that("pages of two exports of one day do not mix: import_blocks() stops on a page of a block and on a page of the session information of the other", {
  p <- server_project()
  first <- utils::capture.output(export_blocks())
  second <- second_export(p)
  # The values are the same, and the code of the runs is not.
  dates <- vapply(
    header_fields(c(first, second)),
    function(f) return(f[3]),
    character(1)
  )
  expect_length(unique(dates), 1)
  blocks <- function(x) return(x[seq_len(grep("^pbn-session ", x)[1] - 1)])
  text <- function(x) return(x[!grepl("^pbn-", x)])
  expect_identical(text(blocks(first)), text(blocks(second)))
  unlink(results_path(p, "real", "blocks.qs2"))
  # One block of the second export in the place of that of the first.
  page <- seq_len(header_at(first)[2] - 1)
  write_export(p, c(second[page], first[-page]))
  expect_match(
    import_error(p),
    "^The pages come from more than one export: they name the exports [0-9a-f]{8}, [0-9a-f]{8}\\.$"
  )
  # The last page of the session information.
  n <- length(first)
  last <- utils::tail(grep("^pbn-session ", first), 1)
  other <- utils::tail(grep("^pbn-session ", second), 1)
  expect_gt(last, grep("^pbn-session ", first)[1])
  write_export(p, c(first[-(last:n)], second[other:length(second)]))
  expect_match(
    import_error(p),
    "^The pages of the session information come from more than one export"
  )
  # All blocks of one, and all session information of the other.
  s1 <- grep("^pbn-session ", first)[1]
  s2 <- grep("^pbn-session ", second)[1]
  write_export(p, c(first[seq_len(s1 - 1)], second[s2:length(second)]))
  expect_match(
    import_error(p),
    "^The session information and the blocks come from different exports"
  )
  expect_null(real_blocks(p))
  write_export(p, second)
  expect_identical(import_error(p), "no error")
})

test_that("a missing page of the session information stops import_blocks(), and the error names it", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  unlink(results_path(p, "real", "blocks.qs2"))
  h <- grep("^pbn-session .* page 1/", lines)
  expect_length(h, 1)
  write_export(p, lines[-c(h, page_text_at(lines, h))])
  expect_identical(
    import_error(p),
    "The session information, page 1 is missing from the file."
  )
  expect_null(real_blocks(p))
})

test_that("import_blocks() computes the export of the header lines again from the text of all pages", {
  p <- local_project()
  lines <- sub(" export [0-9a-f]{8} ", " export 00000000 ", pages_of(1))
  write_export(p, lines)
  expect_match(
    import_error(p),
    "^The md5 of the text of all pages is [0-9a-f]{8}, and the header lines name the export 00000000\\."
  )
  expect_null(real_blocks(p))
})

test_that("the session information holds the digest of all exported values, and import_blocks() stops when the values have another one", {
  p <- server_project()
  lines <- utils::capture.output(export_blocks())
  heads <- header_at(lines)
  text <- unlist(lapply(heads, function(h) return(page_text_at(lines, h))))
  write_export(p, lines)
  expect_identical(import_error(p), "no error")
  expect_identical(real_session(p)$values_md5, values_md5(lines[text]))
  unlink(results_path(p, "real", "blocks.qs2"))
  # A page with another number, its own md5 and the export of all pages.
  changed <- sub("0.1234567890123", "0.2234567890123", lines, fixed = TRUE)
  expect_identical(sum(changed != lines), 1L)
  write_export(p, signed_again(changed, digest = FALSE))
  expect_match(
    import_error(p),
    "^The digest of all values is [0-9a-f]{32}, and the session information says"
  )
  expect_null(real_blocks(p))
  write_export(p, signed_again(changed))
  expect_identical(import_error(p), "no error")
})

test_that("an export without the stamp or without the digest stops import_blocks()", {
  p <- local_project()
  for (k in c("stamp", "values_md5")) {
    lines <- pages_of(1)
    h <- grep("^pbn-session ", lines)
    session <- eval(parse(text = lines[page_text_at(lines, h)]))
    lines <- c(
      lines[seq_len(h)],
      export_text(session[names(session) %in% setdiff(names(session), k)]),
      ""
    )
    write_export(p, signed_again(lines, digest = FALSE))
    expect_identical(
      import_error(p),
      paste0(
        "The session information has no element ",
        k,
        ". Export the blocks again with pbn::export_blocks() of this pbn."
      )
    )
    expect_null(real_blocks(p))
  }
})

test_that("the tables in a list come back as they were, each data.table with its key and its pointer", {
  p <- local_project()
  value <- list(
    curve = data.table::data.table(g = c("b", "a"), n = 2:1, key = "g"),
    bins = data.frame(
      day = as.Date("2026-11-27") + 0:1,
      f = factor(c("x", NA), levels = c("y", "x")),
      row.names = c("r1", "r2")
    )
  )
  # As read_blocks() gives them on the server.
  file <- withr::local_tempfile(fileext = ".qs2")
  qs2::qs_save(value, file)
  value <- qs2::qs_read(file)
  got <- round_trip(p, pages_of(value))$a
  expect_identical(got, value)
  expect_identical(data.table::key(got$curve), "g")
  expect_true(".internal.selfref" %in% names(attributes(got$curve)))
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
      "^pbn-hex v001 run [0-9]{4}-[0-9]{2}-[0-9]{2} bytes [0-9]+ lines ",
      "[0-9]+ md5 [0-9a-f]{32}$"
    )
  )
  expect_true(all(grepl("^[0-9]{4} [0-9]{5} [0-9a-f]{1,192}$", lines[-1])))
  expect_gt(length(lines), 4)
  # The hex holds the text of the plain pages, each character of it.
  text <- utils::capture.output(export_blocks())
  expect_identical(read_hex(lines)[nzchar(read_hex(lines))], text[nzchar(text)])
  # That text comes from the values of the first import. A Mac with an Apple
  # processor can read them with another last bit once more.
  got <- round_trip(p, lines)
  expect_same_values(got, plain, tolerance = 1e-15)
  expect_same_values(as_frames(got), as_frames(run))
})

test_that("each hex line of export_blocks(hex = TRUE) fits the width of the console, and import_blocks() reads it", {
  p <- server_project()
  plain <- round_trip(p, utils::capture.output(export_blocks()))
  for (w in c(60L, 120L)) {
    lines <- withr::with_options(list(width = w), hex_export(p))
    expect_true(all(nchar(lines[-1]) <= w))
    expect_same_values(round_trip(p, lines), plain, tolerance = 1e-15)
  }
  lines <- utils::capture.output(export_blocks(hex = TRUE, width = 50))
  expect_true(all(nchar(lines[-1]) <= 50))
  expect_same_values(round_trip(p, lines), plain, tolerance = 1e-15)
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
  expect_same_values(got, plain, tolerance = 1e-15)
})

# The session information of export_blocks(): the pages after the blocks,
# and results/v001/real/session_info.txt of import_blocks().

test_that("import_blocks() writes session_info.txt with the fields of the manifest of the run, from the plain pages and from the hex", {
  p <- server_project()
  manifest <- qs2::qs_read(results_path(p, "real", "results.qs2"))$manifest
  fields <- c(
    "pbn_version",
    "r_version",
    "run_date",
    "version",
    "scenario",
    "source_md5",
    "packages"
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
    "^pbn-session v001 run [0-9-]+ export [0-9a-f]{8} page 1/[0-9]+ md5 [0-9a-f]{8}$"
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
  h_all <- grep("^pbn-session ", lines)
  other[h_all] <- sub(" run [0-9-]+ ", " run 1999-01-01 ", other[h_all])
  write_export(p, other)
  expect_match(
    import_error(p),
    "^The session information and the blocks come from different exports"
  )
  page <- lines[h:(h + 1)]
  page[2] <- "list(pbn_version = \"0\")"
  page[1] <- sub("md5 [0-9a-f]{8}$", paste0("md5 ", page_md5(page[2])), page[1])
  write_export(p, c(lines, page))
  expect_match(
    import_error(p),
    "^The session information, page 1 comes twice in the file, with other lines"
  )
  expect_false(file.exists(results_path(p, "real", "session_info.txt")))
})

test_that("import_blocks() given a file in place of a version says where to save the pages", {
  expect_error(
    import_blocks("/tmp/export_v003.txt"),
    "`version` must be a version such as \"v003\", not \"/tmp/export_v003.txt\". Save the pages of pbn::export_blocks() as results/<version>/real/export_blocks.txt, then call pbn::import_blocks(\"<version>\").",
    fixed = TRUE
  )
  expect_error(
    import_blocks("v03"),
    "Versions have three digits: write \"v003\" and not \"v03\".",
    fixed = TRUE
  )
  expect_error(
    import_blocks("results/v003"),
    "not \"results/v003\"",
    fixed = TRUE
  )
})
