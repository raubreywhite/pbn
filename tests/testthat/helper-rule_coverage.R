# Assertions that more than one test file uses: the direction of a rule of
# project_rules(), the static read of these assertions, and the comparison of
# numbers with a relative tolerance.

# Each rule of project_rules() needs a fixture that makes it fail and a
# fixture that makes it pass. expect_rule_red() and expect_rule_green() assert
# a direction on the findings `found` of project_findings().
# test-zzz_rule_coverage.R reads the test files and fails each rule without a
# call in both directions.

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
  return(invisible(found))
}

# The rules that the calls of expect_rule_red() and expect_rule_green() in the
# test files `files` name, as a list with the elements red and green. It
# parses the files and does not run them, so it needs no record of another
# test file: testthat runs the files in parallel, each in one of several R
# sessions. It counts a call inside test_that() only. A test that skips on
# this computer still counts.
#
# The first argument of a call MUST be a string, or the variable of a for loop
# around the call. The loop runs over an expression that R can evaluate in
# `env`, such as a vector of a helper file. Any other argument is an error, so
# no call is left out in silence.
rules_in_tests <- function(files, env = parent.frame()) {
  out <- list(red = character(0), green = character(0))
  # `loops` holds the sequence of each for loop around `x`, not evaluated.
  walk <- function(x, in_test, loops) {
    if (!is.call(x)) {
      return(invisible(NULL))
    }
    name <- if (is.symbol(x[[1]])) as.character(x[[1]]) else ""
    if (name == "test_that") {
      in_test <- TRUE
    }
    if (in_test && name %in% c("expect_rule_red", "expect_rule_green")) {
      direction <- sub("expect_rule_", "", name, fixed = TRUE)
      rule <- match.call(get(name, mode = "function"), x)$rule
      if (is.symbol(rule)) {
        rule <- eval(loops[[as.character(rule)]], envir = env)
      }
      if (!is.character(rule)) {
        stop("The rule of this call is no string: ", deparse1(x))
      }
      out[[direction]] <<- union(out[[direction]], rule)
    }
    if (name == "for") {
      loops[as.character(x[[2]])] <- list(x[[3]])
    }
    for (i in seq_along(x)) {
      # An empty argument, as in x[1, ], is a symbol without a name.
      if (is.call(x[[i]])) {
        walk(x[[i]], in_test, loops)
      }
    }
    return(invisible(NULL))
  }
  for (file in files) {
    for (x in as.list(parse(file, keep.source = FALSE, encoding = "UTF-8"))) {
      walk(x, FALSE, list())
    }
  }
  return(out)
}

# `got` with each number that is within a relative tolerance of 1e-12 of the
# number at its place in `expected` replaced by that number. It changes plain
# doubles only. An integer, a text, a name, an attribute, a double with a class
# such as a Date, NA, NaN and Inf stay as they are.
near_as_expected <- function(got, expected) {
  if (is.list(got) && is.list(expected) && length(got) == length(expected)) {
    out <- lapply(seq_along(got), function(i) {
      return(near_as_expected(.subset2(got, i), .subset2(expected, i)))
    })
    attributes(out) <- attributes(got)
    return(out)
  }
  plain <- is.double(got) &&
    is.double(expected) &&
    !is.object(got) &&
    !is.object(expected) &&
    length(got) == length(expected)
  if (plain) {
    near <- is.finite(got) &
      is.finite(expected) &
      abs(got - expected) <= 1e-12 * abs(expected)
    got[near] <- expected[near]
  }
  return(got)
}

# expect_identical() with a relative tolerance of 1e-12 for each number. R on
# macOS and R on Linux can differ in the last digit of a mean, a p or a
# number that R reads from text, because long double is shorter on macOS.
expect_same_values <- function(got, expected, label = NULL) {
  testthat::expect_identical(
    near_as_expected(got, expected),
    expected,
    label = label
  )
  return(invisible(got))
}
