# The manual, vignettes/pbn.Rmd: the sentence for a reader of the article of writeit.

test_that("the manual says what takes the place of the three names of the article of writeit, and each name exists", {
  files <- c(
    testthat::test_path("../../vignettes/pbn.Rmd"),
    system.file("doc/pbn.Rmd", package = "pbn")
  )
  file <- files[file.exists(files)][1]
  skip_if(is.na(file), "the manual is not here")
  lines <- readLines(file, encoding = "UTF-8")
  start <- which(lines == "## Manuscripts")
  text <- lines[start + seq_len(2)]
  expect_match(
    text[2],
    paste(
      "In a pbn project, `pbn.yml`, `pbn::check_all()` and `pbn::make_outputs()`",
      "take the place of `writeit.yml`, `writeit::check_all()` and",
      "`writeit::draw_blocks()` in that article."
    ),
    fixed = TRUE
  )
  expect_true(all(
    c("check_all", "make_outputs") %in% getNamespaceExports("pbn")
  ))
  expect_true(all(
    c("check_all", "draw_blocks") %in% getNamespaceExports("writeit")
  ))
})
