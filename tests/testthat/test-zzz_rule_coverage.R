# This file runs last, because testthat runs the files in the order of their
# names. It reads the records of expect_rule_red() and expect_rule_green()
# from all the files before it.

test_that("each rule of project_rules() has a red and a green fixture", {
  rules <- names(project_rules())
  no_red <- setdiff(rules, rule_records$red)
  no_green <- setdiff(rules, rule_records$green)
  expect(
    length(no_red) == 0,
    paste("No expect_rule_red() for:", paste(no_red, collapse = ", "))
  )
  expect(
    length(no_green) == 0,
    paste("No expect_rule_green() for:", paste(no_green, collapse = ", "))
  )
})
