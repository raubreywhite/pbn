# render_built(): the render of manuscript/built/vNN/resources/*.qmd and the
# move of the .docx files to the top of manuscript/built/vNN/.

# A project folder with manuscript/built/v01/resources/, deleted when the
# calling test ends. Returns the project folder.
local_built_home <- function(env = parent.frame()) {
  home <- tempfile("pbnbuilt")
  dir.create(file.path(home, "manuscript", "built", "v01", "resources"), recursive = TRUE)
  withr::defer(unlink(home, recursive = TRUE), envir = env)
  return(normalizePath(home, winslash = "/"))
}

# A fake render as Quarto does it: it writes <stem>.docx and <stem>.md of
# the .qmd file `file` in `folder`, and returns `status`. It also writes
# stray.docx, and changes the lock file and reference.docx, which have no
# .qmd file and never move. `seen` records each call.
fake_render <- function(seen, status = 0L) {
  return(function(file, folder) {
    seen$calls <- c(seen$calls, paste(file, folder))
    stem <- sub("\\.qmd$", "", file)
    writeLines(paste("new", stem), file.path(folder, paste0(stem, ".docx")))
    writeLines(stem, file.path(folder, paste0(stem, ".md")))
    writeLines("stray", file.path(folder, "stray.docx"))
    writeLines("lock 2", file.path(folder, "~$a.docx"))
    writeLines("styles 2", file.path(folder, "reference.docx"))
    return(status[min(length(seen$calls), length(status))])
  })
}

test_that("render_built moves <stem>.docx of each rendered <stem>.qmd to the top, overwrites, and leaves reference.docx, a lock file, a stray .docx and the sources", {
  home <- local_built_home()
  built <- file.path(home, "manuscript", "built", "v01")
  res <- file.path(built, "resources")
  writeLines("a", file.path(res, "a.qmd"))
  writeLines("b", file.path(res, "b.qmd"))
  writeLines("styles", file.path(res, "reference.docx"))
  writeLines("lock", file.path(res, "~$a.docx"))
  writeLines("older", file.path(res, "older.docx"))
  writeLines("old top", file.path(built, "a.docx"))
  seen <- new.env()
  seen$calls <- character(0)
  moved <- withVisible(render_built_with("v01", home, fake_render(seen)))
  expect_false(moved$visible)
  expect_identical(moved$value, file.path(built, c("a.docx", "b.docx")))
  expect_identical(seen$calls, paste(c("a.qmd", "b.qmd"), res))
  expect_identical(readLines(file.path(built, "a.docx")), "new a")
  expect_identical(readLines(file.path(built, "b.docx")), "new b")
  expect_identical(
    sort(list.files(built), method = "radix"),
    c("a.docx", "b.docx", "resources")
  )
  expect_identical(
    sort(list.files(res, all.files = TRUE, no.. = TRUE), method = "radix"),
    c(
      "a.md",
      "a.qmd",
      "b.md",
      "b.qmd",
      "older.docx",
      "reference.docx",
      "stray.docx",
      "~$a.docx"
    )
  )
})

test_that("render_built moves a .docx that the render rewrote with the same bytes and the same time", {
  home <- local_built_home()
  built <- file.path(home, "manuscript", "built", "v01")
  res <- file.path(built, "resources")
  writeLines("a", file.path(res, "a.qmd"))
  writeLines("new a", file.path(res, "a.docx"))
  when <- as.POSIXct("2026-01-01", tz = "UTC")
  Sys.setFileTime(file.path(res, "a.docx"), when)
  render <- function(file, folder) {
    writeLines("new a", file.path(folder, "a.docx"))
    Sys.setFileTime(file.path(folder, "a.docx"), when)
    return(0L)
  }
  expect_identical(
    render_built_with("v01", home, render),
    file.path(built, "a.docx")
  )
  expect_identical(readLines(file.path(built, "a.docx")), "new a")
  expect_false(file.exists(file.path(res, "a.docx")))
})

test_that("render_built never moves reference.docx, also after the render of a reference.qmd", {
  home <- local_built_home()
  built <- file.path(home, "manuscript", "built", "v01")
  res <- file.path(built, "resources")
  writeLines("r", file.path(res, "reference.qmd"))
  seen <- new.env()
  seen$calls <- character(0)
  expect_identical(
    render_built_with("v01", home, fake_render(seen)),
    character(0)
  )
  expect_identical(readLines(file.path(res, "reference.docx")), "styles 2")
  expect_identical(list.files(built), "resources")
})

test_that("render_built stops on a failed render, and does not move its .docx", {
  home <- local_built_home()
  built <- file.path(home, "manuscript", "built", "v01")
  res <- file.path(built, "resources")
  writeLines("a", file.path(res, "a.qmd"))
  writeLines("b", file.path(res, "b.qmd"))
  writeLines("c", file.path(res, "c.qmd"))
  seen <- new.env()
  seen$calls <- character(0)
  expect_error(
    render_built_with("v01", home, fake_render(seen, status = c(0L, 1L))),
    paste0(
      "quarto render b.qmd failed in ",
      res,
      ", with status 1. Its .docx did not move."
    ),
    fixed = TRUE
  )
  expect_identical(seen$calls, paste(c("a.qmd", "b.qmd"), res))
  expect_identical(
    sort(list.files(built), method = "radix"),
    c("a.docx", "resources")
  )
  expect_true(file.exists(file.path(res, "b.docx")))
})

test_that("render_built stops without resources/, without a .qmd file, on a bad version, and without quarto on the PATH", {
  home <- local_built_home()
  res <- file.path(home, "manuscript", "built", "v01", "resources")
  expect_error(
    render_built("v01", home = home),
    paste0("There is no .qmd file in ", res, "."),
    fixed = TRUE
  )
  expect_error(
    render_built("v02", home = home),
    paste0(
      "There is no folder ",
      file.path(home, "manuscript", "built", "v02", "resources"),
      ". Put the .qmd files of the manuscript and their sources there."
    ),
    fixed = TRUE
  )
  expect_error(
    render_built("1", home = home),
    "`version` MUST be one string vNN",
    fixed = TRUE
  )
  writeLines("a", file.path(res, "a.qmd"))
  withr::local_envvar(PATH = tempfile("nopath"))
  expect_error(
    render_built("v01", home = home),
    "pbn::render_built() needs Quarto, and quarto is not on the PATH.",
    fixed = TRUE
  )
})

test_that("render_built renders a .qmd with Quarto, and moves its .docx to the top", {
  skip_if_not(nzchar(Sys.which("quarto")), "quarto is not on the PATH")
  skip_on_cran()
  home <- local_built_home()
  built <- file.path(home, "manuscript", "built", "v01")
  res <- file.path(built, "resources")
  writeLines(
    c("---", "format: docx", "---", "", "A paper on the cohort."),
    file.path(res, "paper.qmd")
  )
  out <- utils::capture.output(
    moved <- render_built("v01", home = home),
    type = "message"
  )
  expect_identical(moved, file.path(built, "paper.docx"))
  expect_true(file.exists(file.path(built, "paper.docx")))
  expect_false(file.exists(file.path(res, "paper.docx")))
  expect_true(file.exists(file.path(res, "paper.qmd")))
  xml <- readLines(
    unz(file.path(built, "paper.docx"), "word/document.xml"),
    warn = FALSE
  )
  expect_true(any(grepl("A paper on the cohort.", xml, fixed = TRUE)))
})
