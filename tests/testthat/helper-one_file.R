# Helpers of the tests of to_one_file() and check_one_file().

# The order in which org sources the .R files of the functions folder of the
# project `p`, measured by org itself: a copy of the folder where each file
# appends its own name.
org_order <- function(p) {
  probe <- file.path(p$root, "probe")
  files <- list.files(file.path(p$home, "v001_functions"), pattern = "\\.[rR]$")
  dir.create(file.path(probe, "f"), recursive = TRUE)
  for (f in files) {
    writeLines(
      paste0(".seen <- c(.seen, \"", f, "\")"),
      file.path(probe, "f", f)
    )
  }
  env <- new.env()
  env$.seen <- character(0)
  saved <- mget(ls(org::project), envir = org::project)
  on.exit(list2env(saved, envir = org::project), add = TRUE)
  suppressMessages(org::initialize_project(
    env = env,
    home = probe,
    folders_to_be_sourced = "f"
  ))
  return(paste0("v001_functions/", env$.seen))
}

# Adds files to the functions folder of `p` whose names test the order of
# org, an expect_real() and blocks.
add_one_file_files <- function(p) {
  write_lines(p$home, "v001_functions/Zeta.R", "zeta <- function() return(1)")
  write_lines(p$home, "v001_functions/get.R", "get_it <- function() return(2)")
  write_lines(
    p$home,
    "v001_functions/01_first.R",
    "first <- function() return(3)"
  )
  write_lines(
    p$home,
    "v001_functions/expect_real.R",
    c(
      "# The check of the real data.",
      "expect_real <- function(results) {",
      "  data.frame(assertion = \"rows\", expected = 1, observed = 1, pass = TRUE)",
      "}"
    )
  )
  write_blocks_file(
    p$home,
    "Table 1" = table1_block,
    Models = "writeit::block(function(results) return(results$models), format = \"as_is\")"
  )
  return(invisible(p))
}

# What check_one_file() says, a list: `out`, its printed lines or the lines of its
# error, and `ok`, TRUE for a PASS and FALSE for an error. It gives no other value.
said_check <- function() {
  ok <- NULL
  out <- utils::capture.output(
    err <- tryCatch(
      {
        ok <- check_one_file()
        NULL
      },
      error = function(e) return(e)
    )
  )
  if (is.null(err)) {
    testthat::expect_true(ok)
    return(list(out = out, ok = TRUE))
  }
  testthat::expect_identical(out, character(0))
  said <- strsplit(conditionMessage(err), "\n", fixed = TRUE)[[1]]
  return(list(out = said, ok = FALSE))
}

# The element `files` of the file of to_one_file(), with the texts `...` by the name
# of the file, and both files of manuscript/.
embedded_texts <- function(...) {
  texts <- c(
    ...,
    "manuscript/blocks.R" = "blocks <- list()\n",
    "manuscript/formatters.R" = ""
  )
  return(lapply(as.list(texts), function(x) {
    bytes <- charToRaw(x)
    return(list(md5 = bytes_md5(bytes), text = bytes_to_text(bytes)))
  }))
}
