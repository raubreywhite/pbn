# The version of pbn, and the minimum of writeit in each place that pins it.

test_that("DESCRIPTION and the rule set pin the same minimum of writeit, which has manuscript.qmd and its layout", {
  imports <- utils::packageDescription("pbn")$Imports
  pinned <- sub(
    ".*writeit \\(>= ([0-9.]+)\\).*",
    "\\1",
    gsub("\\s+", " ", imports)
  )
  rules <- yaml::read_yaml(
    system.file("rules", "pbn_2026_12_22.yml", package = "pbn")
  )
  expect_identical(pinned, "2026.12.30")
  expect_identical(rules$packages$writeit, "2026.12.30")
})

test_that("the first section of NEWS.md is that of the version of pbn", {
  news <- readLines(system.file("NEWS.md", package = "pbn"), encoding = "UTF-8")
  expect_identical(
    news[1],
    paste("# pbn", utils::packageDescription("pbn")$Version)
  )
})
