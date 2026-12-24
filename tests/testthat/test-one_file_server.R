# The file of to_one_file() on a server: its copies of the files of the project, its
# run without the project folder, and the comparison of the blocks.

# The strings `text` after a round through the code of the file of to_one_file().
through_code <- function(text) {
  return(eval(parse(text = paste0("c(", toString(quoted(text)), ")"))))
}

test_that("bytes_to_text() writes any bytes as short ASCII lines, and text_to_bytes() gives the same bytes", {
  cases <- list(
    empty = raw(0),
    every_byte = as.raw(c(0:255, 255:0)),
    crlf = charToRaw("a <- 1\r\nb <- \"%in%\"\r\n"),
    lf = charToRaw("a\n\n\nb"),
    escapes = charToRaw("x <- \"\\\\d\\n\" # 'it' \\\t%41%\n"),
    utf8 = as.raw(c(0x22, 0xe2, 0x89, 0xa5, 0x22, 0x0a)),
    long = charToRaw(strrep("0123456789", 500))
  )
  for (k in names(cases)) {
    text <- bytes_to_text(cases[[k]])
    code <- quoted(text)
    expect_true(all(vapply(code, is_ascii, logical(1))), info = k)
    expect_false(any(grepl("[\r\n\t]", code)), info = k)
    expect_lte(max(nchar(code)), 4000)
    expect_identical(text_to_bytes(through_code(text)), cases[[k]], info = k)
  }
  # One string for each line, so a person can read the code.
  expect_length(bytes_to_text(cases$crlf), 2)
})

# Gives the project `p` a file with CR LF, a file that is not R code, a file with
# a character that is not ASCII, and blocks that call the analysis.
add_server_files <- function(p) {
  write_bytes <- function(rel, text) {
    writeBin(charToRaw(enc2utf8(text)), file.path(p$home, rel))
  }
  write_bytes(
    "v001_functions/label_it.R",
    "label_it <- function(x) {\r\n  return(paste0(\"\u2265 \", x))\r\n}\r\n"
  )
  dir.create(file.path(p$home, "v001_functions/lookup"))
  write_bytes("v001_functions/lookup/codes.csv", "code,label\r\n1,\u00e9\r\n")
  write_blocks_file(
    p$home,
    labelled = paste(
      "writeit::block(function(results) return(data.table::data.table(",
      "label = label_it(results$table1$var), n = length(CFG$outcomes))),",
      "format = \"as_is\", table = writeit::table_sheet(\"tab_1_labels\"))"
    ),
    models = "writeit::block(function(results) return(results$models), format = \"as_is\")",
    plot = figure_block()
  )
  formatters <- file.path(p$home, "manuscript/formatters.R")
  write_bytes(
    "manuscript/formatters.R",
    paste0(readLines(formatters), "\r\n", collapse = "")
  )
  return(invisible(p))
}

test_that("the file of to_one_file() runs in an empty folder without the project folder, and its export gives the blocks and the digests of the project", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_server_files(p)
  server <- file.path(p$root, "server")
  data <- file.path(p$root, "server_data")
  paste <- file.path(p$root, "paste")
  for (d in c(server, data, paste)) {
    dir.create(d)
  }
  file.copy(
    list.files(p$data_default, full.names = TRUE),
    data,
    copy.date = TRUE
  )
  make_one_file_script(p)
  # The last line of the script writes into real/, which this computer has not.
  run <- file.path(p$home, "v001_run.R")
  writeLines(utils::head(readLines(run), -1), run)
  res <- run_script(p$home)
  expect_identical(res$status, 0L, info = res$stdout)
  init(p, one_file_home = server, one_file_folders = c(main = data))
  utils::capture.output(to_one_file())
  file.rename(
    file.path(p$home, "v001_one_file.R"),
    file.path(paste, "v001_one_file.R")
  )
  # The project folder and its data are gone, as on the server.
  away <- file.path(p$root, "away")
  dir.create(away)
  gone <- c(p$home, p$data_default)
  expect_true(all(file.rename(gone, file.path(away, basename(gone)))))
  writeLines(
    c(
      "source(\"../paste/v001_one_file.R\")",
      "pbn::show_blocks()",
      "con <- file(\"../paste/pages.txt\", open = \"w\", encoding = \"UTF-8\")",
      "sink(con)",
      "pbn::export_blocks()",
      "sink()",
      "close(con)"
    ),
    file.path(paste, "paste.R")
  )
  expect_identical(
    list.files(server, all.files = TRUE, no.. = TRUE),
    character(0)
  )
  res <- run_script(server, "../paste/paste.R")
  expect_identical(res$status, 0L, info = res$stdout)
  expect_match(res$stdout, "pbn: 3 blocks of v001", fixed = TRUE)
  expect_identical(list.files(server, all.files = TRUE, no.. = TRUE), "results")
  drawn <- list.files(file.path(server, "results/v001/real/output"))
  expect_setequal(
    drawn,
    c("data_behind_figures.xlsx", "fig_1_a.png", "tables.xlsx")
  )
  expect_true(all(file.rename(file.path(away, basename(gone)), gone)))

  real <- file.path(p$home, "results/v001/real")
  dir.create(real)
  file.copy(file.path(paste, "pages.txt"), file.path(real, "export_blocks.txt"))
  utils::capture.output(import_blocks("v001", home = p$home))
  got <- qs2::qs_read(file.path(real, "blocks.qs2"))
  there <- qs2::qs_read(file.path(server, "results/v001/real/blocks.qs2"))
  here <- qs2::qs_read(file.path(p$home, "results/v001/fake/blocks.qs2"))
  # The export and the import change nothing.
  expect_identical(blocks_stamp_of(got), blocks_stamp_of(there))
  expect_same_values(got, there)
  # The blocks of the server are those of the project.
  expect_identical(names(got), c("labelled", "models", "plot"))
  for (k in names(got)) {
    expect_same_values(got[[k]], here[[k]], label = k)
  }
  digests <- c("schema", "results_file", "code_md5", "source_md5", "run_all")
  expect_identical(
    blocks_stamp_of(got)[digests],
    blocks_stamp_of(here)[digests]
  )
  expect_identical(
    blocks_stamp_of(got)$manifest_extra$run_script_md5,
    blocks_stamp_of(here)$manifest_extra$run_script_md5
  )
  expect_false(blocks_stamp_of(got)$fake)
})

# The element `generated` of the file of to_one_file() of the project `p`.
generated_of <- function(p) {
  init_server(p)
  exprs <- as.list(parse(
    text = one_file_lines("v001", "N:/x", c(main = "N:/d"))
  ))
  is_init <- vapply(
    exprs,
    function(e) {
      return(is.call(e) && identical(e[[1]], quote(pbn::initialize_project)))
    },
    logical(1)
  )
  return(eval(exprs[is_init][[1]]$generated))
}

test_that("initialize_project() with generated writes each file byte by byte into a temporary folder, and stops on a changed or a missing copy", {
  p <- local_project()
  add_server_files(p)
  generated <- generated_of(p)
  server <- file.path(p$root, "server")
  dir.create(server)
  start <- function(x) {
    return(suppressMessages(initialize_project(
      "v001",
      server,
      c(main = p$data_default),
      env = new.env(parent = globalenv()),
      generated = x
    )))
  }
  start(generated)
  code <- state$code_folder
  expect_false(startsWith(code, p$home))
  files <- names(generated$files)
  expect_setequal(list.files(code, recursive = TRUE, all.files = TRUE), files)
  expect_true("v001_functions/lookup/codes.csv" %in% files)
  for (f in files) {
    expect_identical(
      read_bytes(file.path(code, f)),
      read_bytes(file.path(p$home, f)),
      info = f
    )
  }
  expect_identical(list.files(server), character(0))
  # save_results() makes the blocks there, although the server has no manuscript/.
  made <- NULL
  with_mocked_bindings(
    tryCatch(save_blocks("real"), error = function(e) return(NULL)),
    make_scenario_blocks = function(s) made <<- s
  )
  expect_identical(made, "real")
  # A clipboard that lost one character of a line.
  bad <- generated
  bad$files[["manuscript/blocks.R"]]$text[1] <- "blocks <- lst(\n"
  expect_error(
    start(bad),
    "The file manuscript/blocks.R in the file of pbn::to_one_file() is not the file of the project",
    fixed = TRUE
  )
  expect_null(state$results)
  bad <- generated
  bad$files[["v001_functions/label_it.R"]] <- NULL
  expect_error(start(bad), "`generated` is for the file of", fixed = TRUE)
  # Without one of the files of the blocks, the run would give no blocks.
  for (f in c("manuscript/blocks.R", "manuscript/formatters.R")) {
    bad <- generated
    bad$files[[f]] <- NULL
    expect_error(
      start(bad),
      "`generated` is for the file of",
      fixed = TRUE,
      info = f
    )
    expect_null(state$results, info = f)
  }
  bad$files <- list()
  expect_error(start(bad), "`generated` is for the file of", fixed = TRUE)
})

test_that("write_embedded() keeps the CR of a file with CR LF, and writes a file with LF as it is", {
  files <- embedded_texts(
    "v001_functions/lf.R" = "lf <- 1\nlf <- 1\n",
    "v001_functions/crlf.R" = "crlf <- 1\r\ncrlf <- 1\r\n"
  )
  written <- function(f) {
    folder <- tryCatch(write_embedded(files[f]), error = conditionMessage)
    file <- file.path(folder, f)
    return(if (file.exists(file)) rawToChar(read_bytes(file)) else folder)
  }
  expect_identical(written("v001_functions/lf.R"), "lf <- 1\nlf <- 1\n")
  expect_identical(
    written("v001_functions/crlf.R"),
    "crlf <- 1\r\ncrlf <- 1\r\n"
  )
})

test_that("to_one_file() stops on a file whose name is not ASCII, and without manuscript/blocks.R or manuscript/formatters.R", {
  p <- local_project()
  file <- file.path(p$home, "v001_one_file.R")
  said <- function() {
    init_server(p)
    return(tryCatch(
      {
        utils::capture.output(to_one_file())
        "no error"
      },
      error = conditionMessage
    ))
  }
  expect_identical(said(), "no error")
  unlink(file)
  odd <- file.path(p$home, "v001_functions/caf\u00e9.csv")
  skip_if_not(file.create(odd, showWarnings = FALSE), "no such file name here")
  expect_match(
    said(),
    "^The name of the file v001_functions/caf.* is not ASCII"
  )
  expect_false(file.exists(file))
  unlink(odd)
  for (f in c("manuscript/formatters.R", "manuscript/blocks.R")) {
    unlink(file.path(p$home, f))
    expect_identical(
      said(),
      paste0(
        "The project has no ",
        f,
        ", and the run on the server makes the blocks with it. Create the ",
        "file. manuscript/formatters.R MAY be empty."
      )
    )
    expect_false(file.exists(file))
  }
})

test_that("the file of to_one_file() holds no path of this computer, and to_one_file() stops on one in each file that it holds", {
  p <- local_project()
  add_server_files(p)
  make_one_file_script(p)
  init_server(p)
  file <- file.path(p$home, "v001_one_file.R")
  utils::capture.output(to_one_file())
  text <- paste(readLines(file), collapse = "\n")
  # The run script gives the folder of the data.
  script <- paste(readLines(file.path(p$home, "v001_run.R")), collapse = "\n")
  expect_true(grepl(p$data_default, script, fixed = TRUE))
  expect_false(grepl(p$root, text, fixed = TRUE))
  unlink(file)
  home <- normalizePath(p$home, winslash = "/")
  comments <- c(
    paste0("# See ", home, "/adhoc."),
    paste0("# See ", gsub("/", "\\\\", home), "."),
    paste0("# The data: ", p$data_default)
  )
  held <- c(
    "v001_functions/double_it.R",
    "v001_functions/lookup/codes.csv",
    "manuscript/blocks.R",
    "manuscript/formatters.R",
    "v001_run.R"
  )
  for (rel in held) {
    path <- file.path(p$home, rel)
    old <- read_bytes(path)
    for (comment in comments) {
      writeBin(c(old, charToRaw(paste0("\n", comment, "\n"))), path)
      init_server(p)
      expect_error(
        to_one_file(),
        paste0("^", rel, ":[0-9]+ holds the path .* of this computer"),
        info = paste(rel, comment)
      )
      expect_false(file.exists(file))
    }
    writeBin(old, path)
  }
  # Another folder whose name starts with that of the project is no such path.
  expect_no_error(check_local_paths(paste0(home, "_2/a.R"), "a.R"))
  # A folder of a network share of Windows.
  state$home <- "//server/share/project"
  expect_error(
    check_local_paths("# In \\\\server\\share\\project\\a.R", "a.R"),
    "^a.R:1 holds the path //server/share/project of this computer"
  )
})

test_that("blocks_difference() finds other names, no blocks, another raw value and another stamp", {
  stamp <- list(
    schema = 2L,
    results_md5 = "a",
    code_md5 = "c",
    fake = TRUE,
    manifest_extra = list(sims = 1, failed_fake_checks = character(0))
  )
  own <- list(
    names = c("a", "b"),
    values = list(a = data.frame(x = c(1, 2)), b = data.frame(y = "u")),
    stamp = stamp,
    found = NULL
  )
  expect_null(blocks_difference(own, own, TRUE))
  # The results file of the other run has other bytes, and real data.
  other <- own
  other$stamp$results_md5 <- "b"
  other$stamp$fake <- FALSE
  other$stamp$manifest_extra$failed_fake_checks <- NULL
  expect_null(blocks_difference(own, other, TRUE))
  names <- "blocks.qs2 holds the blocks .*, and manuscript/blocks.R declares a, b\\.$"
  # No block on both sides is no match.
  none <- own
  none$values <- list()
  expect_match(blocks_difference(none, none, TRUE), names)
  other <- own
  other$values <- own$values["a"]
  expect_match(blocks_difference(own, other, TRUE), names)
  expect_match(blocks_difference(other, own, TRUE), names)
  other <- own
  other$values$a$x[2] <- 2.1
  expect_identical(
    blocks_difference(own, other, TRUE),
    "blocks.qs2$a$x[2] is 2 in the project and 2.1 in the file of pbn::to_one_file()."
  )
  other <- own
  other$stamp$code_md5 <- "d"
  expect_match(
    blocks_difference(own, other, TRUE),
    "^the stamp of blocks.qs2\\$code_md5\\[1\\] is c in the project"
  )
  other <- own
  other$stamp$manifest_extra$sims <- 2
  expect_match(
    blocks_difference(own, other, TRUE),
    "^the stamp of blocks.qs2\\$manifest_extra\\$sims\\[1\\] is 1"
  )
  expect_identical(
    blocks_difference(own, list(found = "It is gone."), TRUE),
    "It is gone."
  )
})

test_that("check_one_file() stops with an error on blocks that are absent, old or without a value, and without manuscript/blocks.R, before it runs the file", {
  p <- local_project()
  add_one_file_files(p)
  save_run(p, only = c("real", "known"))
  init_server(p)
  file <- file.path(p$home, "results/v001/real/blocks.qs2")
  code <- file.path(p$home, "manuscript/blocks.R")
  bytes <- read_bytes(file)
  lines <- readLines(code)
  local_mocked_bindings(run_rscript = function(...) stop("no run expected"))
  says <- function() {
    utils::capture.output(to_one_file())
    check <- said_check()
    expect_false(check$ok)
    return(paste(check$out, collapse = "\n"))
  }
  expect_match(says(), "no run expected", fixed = TRUE)
  unlink(file)
  expect_match(says(), "^FAIL: There is no .*blocks\\.qs2")
  writeBin(bytes, file)
  writeLines(
    sub("results$models", "results$models[1, ]", lines, fixed = TRUE),
    code
  )
  expect_match(says(), "^FAIL: .*changed after the values were made")
  # A blocks.R that declares no block with a value, with a blocks.qs2 that fits.
  writeLines(
    "blocks <- list(a = writeit::block(table = writeit::external(\"tab_1_a\", \"By hand.\")))",
    code
  )
  writeit::make_blocks(
    file.path(dirname(file), "results.qs2"),
    code,
    file,
    home = p$home,
    run_all = TRUE
  )
  expect_identical(
    says(),
    "FAIL: no block of manuscript/blocks.R has a value, so there is nothing to compare."
  )
  # Without the file, as check_blocks fails such a version in check_all().
  unlink(code)
  expect_match(
    said_check()$out,
    "^The project has no manuscript/blocks.R, and the run on the server"
  )
})

test_that("R prints the whole text of an error of check_one_file(), and the option of the session stays", {
  skip_if_pbn_not_installed()
  code <- c(
    paste0(".libPaths(", paste(deparse(.libPaths()), collapse = ""), ")"),
    "found <- paste(c(rep('a line of the log', 200), 'the end.'), collapse = '\\n')",
    "utils::getFromNamespace('stop_one_file', 'pbn')(found, 'TMP')"
  )
  file <- withr::local_tempfile(lines = code, fileext = ".R")
  res <- run_script(dirname(file), basename(file))
  expect_identical(res$status, 1L)
  expect_match(res$stdout, "The file and its run are in TMP.", fixed = TRUE)
  old <- getOption("warning.length")
  expect_error(stop_one_file("x"), "^FAIL: x$")
  expect_identical(getOption("warning.length"), old)
})

test_that("the raw values have the tolerance of the results only when the results are not identical", {
  stamp <- list(schema = 2L, manifest_extra = list())
  own <- list(names = "a", values = list(a = data.frame(x = 1)), stamp = stamp)
  other <- own
  other$values$a$x <- 1.0000005
  expect_identical(
    blocks_difference(own, other, TRUE),
    "blocks.qs2$a$x[1] is 1 in the project and 1.0000005 in the file of pbn::to_one_file()."
  )
  expect_null(blocks_difference(own, other, FALSE))
  # One bit, which 15 digits do not show.
  other$values$a$x <- 1 + .Machine$double.eps
  expect_match(
    blocks_difference(own, other, TRUE),
    "is 1 in the project and 1\\.0000000000000002 in"
  )
  # Beyond the tolerance, both fail.
  other$values$a$x <- 1.00001
  expect_match(
    blocks_difference(own, other, FALSE),
    "^blocks.qs2\\$a\\$x\\[1\\] is 1 "
  )
  # The stamps have no tolerance.
  own$stamp$manifest_extra$setting <- 1
  other <- own
  other$stamp$manifest_extra$setting <- 1.0000005
  expect_match(blocks_difference(own, other, FALSE), "^the stamp of blocks.qs2")
})

test_that("largest_difference() is the largest relative difference of the plain doubles in a list", {
  a <- list(
    x = c(1, NA, Inf, 0),
    y = list(n = 1L, z = data.frame(e = c(200, 4)))
  )
  b <- a
  expect_identical(largest_difference(a, b), 0)
  b$x[1] <- 1.0000001
  b$y$z$e[1] <- 200.0001
  expect_equal(largest_difference(a, b), 0.0001 / 200.0001)
  expect_identical(largest_difference(list(), list()), 0)
})

# Changes the estimates of the real results of the project `p` with `change`, and
# makes the blocks again from them.
change_real_results <- function(p, change) {
  folder <- file.path(p$home, "results/v001/real")
  file <- file.path(folder, "results.qs2")
  x <- qs2::qs_read(file)
  x$models$estimate <- change(x$models$estimate)
  qs2::qs_save(x, file)
  make_scenario_blocks("real")
}

test_that("check_one_file() gives the largest relative difference of the results and of the raw values when the results are not identical", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_one_file_files(p)
  save_run(p, only = c("real", "known"))
  init_server(p)
  utils::capture.output(to_one_file())
  change_real_results(p, function(x) return(x * (1 + 4e-7)))
  check <- said_check()
  expect_true(check$ok)
  expect_match(
    check$out,
    "The largest relative difference is 4e-07 in the results and 4e-07 in the raw values\\.$"
  )
})

test_that("check_one_file() stops with an error on a raw value of the project that the file does not give", {
  skip_if_pbn_not_installed()
  p <- local_project()
  add_one_file_files(p)
  save_run(p, only = c("real", "known"))
  init_server(p)
  utils::capture.output(to_one_file())
  file <- file.path(p$home, "results/v001/real/blocks.qs2")
  values <- qs2::qs_read(file)
  stamp <- blocks_stamp_of(values)
  # Inside the tolerance of the results, which are identical here.
  values[["Models"]]$estimate[1] <- values[["Models"]]$estimate[1] * (1 + 5e-7)
  writeit::write_blocks(values, file, stamp)
  check <- said_check()
  expect_false(check$ok)
  expect_match(
    check$out[1],
    "^FAIL: blocks\\.qs2\\$Models\\$estimate\\[1\\] is "
  )
})
