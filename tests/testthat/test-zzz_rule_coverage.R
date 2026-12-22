# Reads the calls of expect_rule_red() and expect_rule_green() from the text of
# the test files. It runs in any order, and in parallel with the other files.

test_that("each rule of project_rules() has a red and a green fixture", {
  rules <- names(project_rules())
  files <- list.files(test_path(), "^test-.*\\.[rR]$", full.names = TRUE)
  found <- rules_in_tests(files)
  no_red <- setdiff(rules, found$red)
  no_green <- setdiff(rules, found$green)
  expect(
    length(no_red) == 0,
    paste("No expect_rule_red() for:", paste(no_red, collapse = ", "))
  )
  expect(
    length(no_green) == 0,
    paste("No expect_rule_green() for:", paste(no_green, collapse = ", "))
  )
})

test_that("rules_in_tests() reads strings and loop variables inside test_that(), and stops on any other rule", {
  read <- function(...) {
    f <- withr::local_tempfile(lines = c(...), fileext = ".R")
    return(rules_in_tests(f))
  }
  expect_identical(
    read(
      "test_that(\"a\", {",
      "  expect_rule_red(level = \"warn\", found = x[1, ], rule = \"r1\")",
      "  for (rule in c(\"r2\", \"r3\")) {",
      "    expect_rule_green(rule, found)",
      "  }",
      "})",
      "expect_rule_red(\"outside\", found)",
      "# expect_rule_red(\"comment\", found)"
    ),
    list(red = "r1", green = c("r2", "r3"))
  )
  expect_error(
    read("test_that(\"a\", expect_rule_red(paste0(\"r\", 1), found))"),
    "The rule of this call is no string: expect_rule_red(paste0(\"r\", 1), found)",
    fixed = TRUE
  )
  expect_error(
    read("test_that(\"a\", expect_rule_green(rule, found))"),
    "The rule of this call is no string: expect_rule_green(rule, found)",
    fixed = TRUE
  )
})
