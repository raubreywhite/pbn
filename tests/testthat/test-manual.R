# The manual, vignettes/pbn.Rmd: the sentences for a reader of the article of writeit.

# The first paragraph of the section Manuscripts.
manuscripts_text <- function() {
  files <- c(
    testthat::test_path("../../vignettes/pbn.Rmd"),
    system.file("doc/pbn.Rmd", package = "pbn")
  )
  file <- files[file.exists(files)][1]
  skip_if(is.na(file), "the manual is not here")
  lines <- readLines(file, encoding = "UTF-8")
  start <- which(lines == "## Manuscripts")
  return(lines[start + 2])
}

test_that("the manual says what takes the place of the three names of the article of writeit, and each name exists", {
  text <- manuscripts_text()
  expect_match(
    text,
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

test_that("the manual names the path that paper.qmd of writeit has, and the path that a draft of a pbn project reads", {
  text <- manuscripts_text()
  old <- "../../../../results/v001/blocks.qs2"
  new <- "../../../../results/v001/real/blocks.qs2"
  expect_match(
    text,
    paste0("In its `paper.qmd`, change each `", old, "` to `", new, "`"),
    fixed = TRUE
  )
  paper <- readLines(
    system.file("example", "paper.qmd", package = "writeit"),
    encoding = "UTF-8"
  )
  paths <- function(lines, pattern) {
    return(unique(unlist(regmatches(lines, gregexpr(pattern, lines)))))
  }
  expect_identical(paths(paper, "[^\"]+[.]qs2"), old)
  # complete_project() renders a draft with these two paths.
  draft <- complete_paper("real")
  expect_identical(paths(draft, "[^\"]+[.]qs2"), new)
  blocks_file <- "blocks_file = \"[^\"]+\""
  expect_identical(paths(paper, blocks_file), paths(draft, blocks_file))
})
