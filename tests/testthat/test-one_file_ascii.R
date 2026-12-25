# to_one_file() writes an ASCII file from code that holds characters that
# are not ASCII, and the file parses to the code of the project.

# Writes the lines `lines` as UTF-8 to the file `rel` of `home`.
write_utf8 <- function(home, rel, lines) {
  file <- file.path(home, rel)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  writeLines(enc2utf8(lines), file, useBytes = TRUE)
  return(invisible(file))
}

# Adds labels that are not ASCII to the project `p`: a file of labels with
# strings, a raw string, a string with escapes and a name of a list
# element, an analysis kind that returns them, a block that shows them, and
# a run script with a comment and a string that are not ASCII.
add_label_files <- function(p) {
  add_one_file_files(p)
  write_utf8(
    p$home,
    "v001_functions/labels.R",
    c(
      "# The labels of the manuscript: \u2265, \u00b2 and \u00e6\u00f8\u00e5.",
      "LABELS <- c(",
      "  age = \"age \u2265 18\",",
      "  r2 = \"R\u00b2\",",
      "  minus = \"\u22121\",",
      "  prime = \"x\u2032\",",
      "  nordic = \"\u00e6\u00f8\u00e5\",",
      "  smile = \"\U0001F600 1\",",
      "  raw = r\"(C:\\path \u2265 \"q\")\",",
      "  escapes = \"tab\\t\u2265\\\\ end \\u00e9\"",
      ")",
      "NAMED <- list(\"\u2265 x\" = 1)",
      "label_table <- function(data, argset) {",
      "  return(data.frame(key = names(LABELS), label = unname(LABELS)))",
      "}"
    )
  )
  write_blocks_file(
    p$home,
    "Table 1" = table1_block,
    Labels = "writeit::block(function(results) return(results$labels), format = \"as_is\")"
  )
  run <- run_script_lines("v001", p$data_default)
  at <- which(startsWith(run, "r <- pbn::run_plan("))
  write_utf8(
    p$home,
    "v001_run.R",
    c(
      run[seq_len(at - 1)],
      "# The labels kind, with x\u2032 in a comment.",
      "pbn::add_analyses(p, scenarios, name = \"labels\", fn = label_table)",
      run[at:length(run)],
      "note <- \"\u2265 done\""
    )
  )
  return(invisible(p))
}

# TRUE for each top-level expression of `exprs` that assigns a function
# expect_<fake scenario> of the project of the tests.
is_fake_expect <- function(exprs) {
  return(vapply(
    exprs,
    function(e) {
      return(
        is.call(e) &&
          identical(e[[1]], as.name("<-")) &&
          as.character(e[[2]]) %in% c("expect_known", "expect_null")
      )
    },
    logical(1)
  ))
}

test_that("to_one_file writes each character that is not ASCII of a string as an escape and of a comment as <U+XXXX>, and the file parses to the code of the project", {
  p <- local_project()
  add_label_files(p)
  labels <- file.path(p$home, "v001_functions", "labels.R")
  md5_before <- md5_of(labels)
  bytes <- readBin(labels, "raw", file.size(labels))
  expect_true(any(bytes > as.raw(127)))
  init_server(p)
  utils::capture.output(file <- to_one_file())
  # The project keeps its files, and the file is ASCII.
  expect_identical(md5_of(labels), md5_before)
  out <- readBin(file, "raw", file.size(file))
  expect_true(all(out < as.raw(128)))
  lines <- readLines(file)
  expect_true(any(
    lines ==
      "# The labels of the manuscript: <U+2265>, <U+00B2> and <U+00E6><U+00F8><U+00E5>."
  ))
  expect_true(any(lines == "  age = \"age \\u2265 18\","))
  expect_true(any(lines == "  smile = \"\\U0001f600 1\","))
  # The code of each file of the functions folder, in the order of org and with the
  # assertion files last, is
  # identical to the code in the file, without the fake expect_ functions.
  gen <- parse(file, keep.source = FALSE, encoding = "UTF-8")
  is_init <- vapply(
    as.list(gen),
    function(e) {
      return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
    },
    logical(1)
  )
  one <- eval(gen[[which(is_init)]]$generated)
  in_file <- c(as.list(one$code)[-1], as.list(one$assertions)[-1])
  from_project <- list()
  order <- org_order(p)
  for (f in order[order(is_assertion_file(order))]) {
    e <- as.list(parse(
      file.path(p$home, f),
      keep.source = FALSE,
      encoding = "UTF-8"
    ))
    from_project <- c(from_project, e[!is_fake_expect(e)])
  }
  expect_identical(in_file, from_project)
  # The run script, but the two calls that to_one_file() changes.
  run <- as.list(parse(
    file.path(p$home, "v001_run.R"),
    keep.source = FALSE,
    encoding = "UTF-8"
  ))
  changed <- c(
    which(vapply(
      run,
      function(e) return(identical(e[[1]], quote(pbn::initialize_project))),
      logical(1)
    )),
    which(vapply(
      run,
      function(e) return(identical(e, quote(scenarios <- pbn::scenarios(CFG)))),
      logical(1)
    ))
  )
  expect_length(changed, 2)
  expect_identical(as.list(gen)[-1][-changed], run[-changed])
  # The values of the strings, also of the raw string and of the escapes.
  env <- new.env()
  eval(one$code, envir = env)
  expect_identical(
    unname(env$LABELS),
    c(
      "age \u2265 18",
      "R\u00b2",
      "\u22121",
      "x\u2032",
      "\u00e6\u00f8\u00e5",
      "\U0001F600 1",
      "C:\\path \u2265 \"q\"",
      "tab\t\u2265\\ end \u00e9"
    )
  )
  expect_identical(names(env$NAMED), "\u2265 x")
})

test_that("to_one_file stops on a name that is not ASCII, with its file and line, and writes no file", {
  p <- local_project()
  write_utf8(
    p$home,
    "v001_functions/odd.R",
    c(
      "x <- 1",
      "`\u00e6x` <- function() return(2)"
    )
  )
  init_server(p)
  expect_error(
    to_one_file(),
    "v001_functions/odd.R:2 has the name `\u00e6x`, which is not ASCII.",
    fixed = TRUE
  )
  expect_false(file.exists(file.path(p$home, "v001_one_file.R")))
})

test_that("to_one_file drops the comment block directly above a dropped expect_ function, and keeps a comment after a blank line", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/expect_null.R",
    c(
      "# A heading that stays, because a blank line follows it.",
      "",
      "# ---- the null check ----",
      "# It checks the mean over the simulations.",
      expect_null_lines()
    )
  )
  init_server(p)
  utils::capture.output(file <- to_one_file())
  lines <- readLines(file)
  at <- which(lines == "# ---- v001_functions/expect_null.R ----")
  expect_identical(
    lines[at + 1:2],
    c("# A heading that stays, because a blank line follows it.", "")
  )
  expect_false(any(lines == "# ---- the null check ----"))
  expect_false(any(lines == "# It checks the mean over the simulations."))
})

test_that("check_one_file passes a project whose labels are not ASCII", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_label_files(p)
  res <- run_script(p$home)
  expect_identical(res$status, 0L, info = res$stdout)
  init_server(p)
  utils::capture.output(to_one_file())
  check <- said_check()
  out <- check$out
  ok <- check$ok
  expect_identical(
    out,
    paste0(
      "PASS: the file of pbn::to_one_file() gives the real results of the ",
      "project, apart from manifest$run_date, manifest$packages, ",
      "manifest$writer$version, manifest$pbn_version, manifest$data_cache$from_cache, ",
      "manifest$data_cache$cache_key, manifest$fake and ",
      "manifest$failed_fake_checks. It gives the names, the raw values and the stamps of 2 blocks too. ",
      "The results and the raw values are identical."
    )
  )
  expect_true(ok)
})

test_that("to_one_file stops with the file and the line on a string that is not valid UTF-8 after its escapes", {
  p <- local_project()
  write_utf8(
    p$home,
    "v001_functions/odd.R",
    c(
      "x <- 1",
      "y <- \"caf\\xE9 \u2265 1\""
    )
  )
  init_server(p)
  expect_error(
    to_one_file(),
    "v001_functions/odd.R:2 holds a string that is not valid UTF-8",
    fixed = TRUE
  )
  expect_false(file.exists(file.path(p$home, "v001_one_file.R")))
})

test_that("ascii_code keeps a string as it is written and escapes only its characters that are not ASCII, and writes a raw string again from its value", {
  # In the source, @ stands for the sign greater than or equal and ~ for e
  # with an acute accent.
  code <- c(
    r"(a <- "age @ 18")",
    r"(b <- 'it\'s @ "q"')",
    r"(c <- "first @)",
    r"(second line)",
    r"(  third ~")",
    r"(d <- "\n\t\\\"\u00e9 @")",
    r"(dx <- "\x41\102 @")",
    r"(e <- "\\@")",
    r"[f <- r"(C:\path @ "q")"]",
    r"{g <- R"[a @ ]"}",
    r"---(h <- r"--(x @ )" )--")---",
    r"[k <- r"(one @]",
    r"[two)"]",
    r"(# a comment @)"
  )
  to_utf8 <- function(x) {
    x <- gsub("@", "\u2265", x, fixed = TRUE)
    return(enc2utf8(gsub("~", "\u00e9", x, fixed = TRUE)))
  }
  out <- ascii_code(to_utf8(code), "v001_functions/labels.R")
  escaped <- gsub(
    "~",
    "\\u00e9",
    gsub("@", "\\u2265", code, fixed = TRUE),
    fixed = TRUE
  )
  expect_identical(
    out,
    c(
      escaped[1:6],
      r"(dx <- "AB \u2265")",
      escaped[8],
      r"(f <- "C:\\path \u2265 \"q\"")",
      r"(g <- "a \u2265 ")",
      r"[h <- "x \u2265 )\" "]",
      r"(k <- "one \u2265\ntwo")",
      "# a comment <U+2265>"
    )
  )
  # Each string keeps its value.
  before <- new.env()
  after <- new.env()
  eval(parse(text = to_utf8(code), encoding = "UTF-8"), envir = before)
  eval(parse(text = out, keep.source = FALSE), envir = after)
  expect_identical(sort(ls(after)), sort(c(letters[c(1:8, 11)], "dx")))
  for (nm in ls(before)) {
    expect_identical(after[[nm]], before[[nm]], label = nm)
  }
  expect_identical(before$c, "first \u2265\nsecond line\n  third \u00e9")
  expect_identical(before$e, "\\\u2265")
  expect_identical(before$dx, "AB \u2265")
  # A backslash directly before such a character is an escape that R does
  # not know, so the file does not parse.
  # The message of R holds the byte after the backslash, which is not
  # valid in every locale, so the test compares bytes.
  said <- tryCatch(
    ascii_code(enc2utf8("x <- \"\\\u00e9\""), "v001_functions/odd.R"),
    error = function(e) return(conditionMessage(e))
  )
  expect_true(grepl(
    "v001_functions/odd.R does not parse, so pbn::to_one_file() cannot write it. R says: ",
    said,
    fixed = TRUE,
    useBytes = TRUE
  ))
  expect_true(grepl(
    "is an unrecognized escape",
    said,
    fixed = TRUE,
    useBytes = TRUE
  ))
})

test_that("to_one_file keeps a multi-line label table on its own lines", {
  p <- local_project()
  rows <- sprintf(
    "k%02d,Pr\u00e9valence of the group %02d \u2265 %d years",
    1:40,
    1:40,
    18 + 1:40
  )
  write_utf8(
    p$home,
    "v001_functions/label_table.R",
    c("LABEL_TEXT <- \"key,label", rows, "\"")
  )
  init_server(p)
  utils::capture.output(file <- to_one_file())
  lines <- readLines(file)
  at <- which(lines == "LABEL_TEXT <- \"key,label")
  expect_length(at, 1)
  want <- gsub(
    "\u00e9",
    "\\u00e9",
    gsub("\u2265", "\\u2265", rows, fixed = TRUE),
    fixed = TRUE
  )
  expect_identical(lines[at + seq_along(rows)], want)
  expect_identical(lines[at + length(rows) + 1], "\"")
  # The longest line of the file is the longest line of the code of the
  # project, with the escapes, and not a table on one line.
  others <- setdiff(
    c(
      "v001_run.R",
      file.path(
        "v001_functions",
        list.files(file.path(p$home, "v001_functions"))
      )
    ),
    "v001_functions/label_table.R"
  )
  code <- unlist(lapply(file.path(p$home, others), readLines))
  # The call of pbn::initialize_project() of the run script holds the path
  # of the data on this computer, and the file holds the server path there.
  code <- code[!startsWith(code, "pbn::initialize_project(")]
  # The copies of the files hold each line in a string.
  lines <- lines[!startsWith(lines, "          \"")]
  expect_identical(max(nchar(lines)), max(nchar(c(code, want))))
})
