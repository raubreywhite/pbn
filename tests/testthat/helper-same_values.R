# The comparison of numbers with a relative tolerance.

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
