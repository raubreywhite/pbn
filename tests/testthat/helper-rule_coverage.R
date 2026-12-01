# Each rule of project_rules() needs a fixture that makes it fail and a
# fixture that makes it pass. expect_rule_red() and expect_rule_green() assert
# a direction on the findings `found` of project_findings(), and record the
# rule and the direction in rule_records. test-zzz_rule_coverage.R runs last
# and fails each rule without both records. testthat sources this file once
# and runs every test file in the same R session, under test_local() and
# under R CMD check, so the records of all files are there at the end.
rule_records <- new.env(parent = emptyenv())
rule_records$red <- character(0)
rule_records$green <- character(0)

# `found` has at least one finding of `rule` with the status of `level`, and
# that finding is not allowed in pbn.yml. An allowed finding has
# "(allowed)" in its detail, before its fix. `level` is the level of the rule in
# the set of the fixture, "fail" or "warn".
expect_rule_red <- function(rule, found, level = "fail") {
  status <- toupper(match.arg(level, c("fail", "warn")))
  open <- found$rule == rule &
    found$status == status &
    !grepl(" (allowed)", found$detail, fixed = TRUE)
  testthat::expect(
    any(open),
    paste0(rule, " has no ", status, " finding")
  )
  rule_records$red <- union(rule_records$red, rule)
  return(invisible(found))
}

# `found` has a PASS row of `rule`, so the rule ran, and no WARN or FAIL row
# of `rule`.
expect_rule_green <- function(rule, found) {
  rows <- found$status[found$rule == rule]
  testthat::expect(
    any(rows == "PASS") && !any(rows %in% c("WARN", "FAIL")),
    paste0(
      rule,
      " is not green: its statuses are ",
      paste(rows, collapse = ", ")
    )
  )
  rule_records$green <- union(rule_records$green, rule)
  return(invisible(found))
}
