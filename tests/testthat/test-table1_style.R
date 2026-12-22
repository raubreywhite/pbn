# The styles of table1(): the loader, the checks of a style file, and the
# text of value_pretty and p_pretty. The style is
# fixtures/fixture_2026_12_01.yml.

# 20 hand-built rows, 10 in group a and 10 in group b.
# x: a has 3 ones and 7 zeros; b has 6 ones, 2 zeros and 2 NA.
# z: a is (1:10) / 3; b is 11..20.
d20 <- data.table::data.table(
  g = rep(c("a", "b"), each = 10),
  x = c(rep(1, 3), rep(0, 7), rep(1, 6), rep(0, 2), NA, NA),
  z = c((1:10) / 3, 11:20)
)
vars20 <- data.table::data.table(var = c("x", "z"), type = c("bin", "cont"))

# The same rows with by as a factor: the order b, a and the unused level c.
d20f <- data.table::copy(d20)
d20f$g <- factor(d20f$g, levels = c("b", "a", "c"))

# 25000 rows. y: a has 12347 ones of 20000; b has 1234 ones of 5000.
dbig <- data.table::data.table(
  g = rep(c("a", "b"), c(20000, 5000)),
  y = c(rep(1, 12347), rep(0, 7653), rep(1, 1234), rep(0, 3766))
)
varsbig <- data.table::data.table(var = "y", type = "bin")

fixture_style <- test_path("fixtures", "fixture_2026_12_01.yml")

# fixtures/fixture_full.yml has every field of the schema, the new fields of
# pbn 2026.12.3 too.
full_style <- test_path("fixtures", "fixture_full.yml")

# The style `base` with `change` applied, written to a temporary file that
# lives as long as the calling test.
style_with <- function(change, env = parent.frame(), base = fixture_style) {
  s <- yaml::read_yaml(base)
  s <- change(s)
  f <- withr::local_tempfile(fileext = ".yml", .local_envir = env)
  yaml::write_yaml(s, f)
  return(f)
}

# The message of the error of `expr`, or "no error". A test that compares
# this message with expect_identical() records one failure for a wrong or a
# missing error, and goes on to the next case.
error_message <- function(expr) {
  return(tryCatch(
    {
      force(expr)
      "no error"
    },
    error = conditionMessage
  ))
}

test_that("a styled bin row prints events and pct, and the missing count when it is above 0", {
  t1 <- table1(d20, by = "g", vars = vars20, style = fixture_style)
  r <- t1[t1$var == "x", ]
  # All: 9 of 18 = 50%, 2 missing. a: 3 of 10 = 30%. b: 6 of 8 = 75%,
  # 2 missing.
  expect_identical(
    r$value_pretty,
    c("9 (50.0); 2 missing", "3 (30.0)", "6 (75.0); 2 missing")
  )
})

test_that("a styled cont row rounds mean and sd to their decimals", {
  t1 <- table1(d20, by = "g", vars = vars20, style = fixture_style)
  r <- t1[t1$var == "z", ]
  # a: mean 55 / 30 = 1.833, sd sqrt(55 / 6) / 3 = 1.009.
  # b: mean 15.5, sd sqrt(55 / 6) = 3.028.
  # All: mean (55 / 3 + 155) / 20 = 8.667, sd 7.347.
  expect_identical(r$value_pretty, c("8.7 (7.35)", "1.8 (1.01)", "15.5 (3.03)"))
  expect_identical(r$p_pretty, rep(NA_character_, 3))
})

test_that("a p below p.lower prints as P <0.001", {
  style <- read_table1_style(fixture_style)
  expect_identical(
    format_p(c(0.0004, 0.00099, 0.001), style),
    c("P <0.001", "P <0.001", "P =0.001")
  )
  # The chi-square p of dbig is below 1e-300.
  t1 <- table1(dbig, by = "g", vars = varsbig, style = fixture_style)
  expect_identical(t1$p_pretty, rep("P <0.001", 3))
})

test_that("a p above p.upper prints as P >0.999", {
  # The thresholds compare the p before rounding, so 0.9994 is above 0.999.
  style <- read_table1_style(fixture_style)
  expect_identical(
    format_p(c(0.9996, 0.9994, 0.999, 0.9989), style),
    c("P >0.999", "P >0.999", "P =0.999", "P =0.999")
  )
})

test_that("a p between the thresholds prints exact to three decimals", {
  style <- read_table1_style(fixture_style)
  expect_identical(
    format_p(c(0.0049, 0.0501, NA), style),
    c("P =0.005", "P =0.050", NA)
  )
  # Fisher's exact test of x in d20: a = (7 zeros, 3 ones),
  # b = (2 zeros, 6 ones), p = 0.1534.
  t1 <- table1(d20, by = "g", vars = vars20, style = fixture_style)
  expect_identical(t1$p_pretty[t1$var == "x"], rep("P =0.153", 3))
})

test_that("a style with no thresholds and the template {p} prints the number only", {
  f <- style_with(function(s) {
    s$p$template$value <- "{p}"
    s$p$lower["value"] <- list(NULL)
    s$p$upper["value"] <- list(NULL)
    return(s)
  })
  style <- read_table1_style(f)
  expect_identical(
    format_p(c(0.0004, 0.0049, 0.9996), style),
    c("0.000", "0.005", "1.000")
  )
})

test_that("the thousands mark applies from 10,000 and not below", {
  t1 <- table1(dbig, by = "g", vars = varsbig, style = fixture_style)
  # All: 13581 of 25000 = 54.324%. a: 12347 of 20000 = 61.735%.
  # b: 1234 of 5000 = 24.68%.
  expect_identical(
    t1$value_pretty,
    c("13,581 (54.3)", "12,347 (61.7)", "1234 (24.7)")
  )
  th <- read_table1_style(fixture_style)$thousands
  expect_identical(
    format_number(c(9999, 10000, 12347, -12347), 0, th),
    c("9999", "10,000", "12,347", "-12,347")
  )
  # The rounded value decides: 9999.96 rounds to 10000.0.
  expect_identical(
    format_number(c(9999.94, 9999.96, 1234567.891), 1, th),
    c("9999.9", "10,000.0", "1,234,567.9")
  )
  th$mark$value <- ""
  expect_identical(format_number(12347, 0, th), "12347")
})

test_that("missing.show never adds no count, and always adds a count of 0 too", {
  never <- style_with(function(s) {
    s$missing$show$value <- "never"
    return(s)
  })
  t1 <- table1(d20, by = "g", vars = vars20, style = never)
  expect_identical(
    t1$value_pretty[t1$var == "x"],
    c("9 (50.0)", "3 (30.0)", "6 (75.0)")
  )
  always <- style_with(function(s) {
    s$missing$show$value <- "always"
    return(s)
  })
  t1 <- table1(d20, by = "g", vars = vars20, style = always)
  expect_identical(
    t1$value_pretty[t1$var == "x"],
    c("9 (50.0); 2 missing", "3 (30.0); 0 missing", "6 (75.0); 2 missing")
  )
})

test_that("with style = NULL, each column of pbn 2026.11.30 is identical", {
  # fixtures/table1_2026_11_30.qs2 holds the output of the installed pbn
  # 2026.11.30 for d20f and dbig. pbn 2026.12.3 adds the columns level,
  # median, q1 and q3 after them, and pbn 2026.12.4 adds label.
  frozen <- qs2::qs_read(test_path("fixtures", "table1_2026_11_30.qs2"))
  small <- as.list(frozen$small)
  big <- as.list(frozen$big)
  t1 <- table1(d20f, by = "g", vars = vars20)
  expect_identical(
    names(t1),
    c(names(small), "level", "median", "q1", "q3", "label")
  )
  expect_same_values(as.list(t1)[names(small)], small)
  t1 <- table1(d20f, by = "g", vars = vars20, style = NULL)
  expect_same_values(as.list(t1)[names(small)], small)
  t1 <- table1(dbig, by = "g", vars = varsbig, style = NULL)
  expect_same_values(as.list(t1)[names(big)], big)
})

test_that("for bin and cont, each column of pbn 2026.12.2 is identical, with style = NULL and with the fixture style", {
  # fixtures/table1_2026_12_02.qs2 holds the output of pbn 2026.12.2, built
  # from git d5fc5ae into a throwaway library, for d20f and dbig, with
  # style = NULL and with fixtures/fixture_2026_12_01.yml.
  frozen <- qs2::qs_read(test_path("fixtures", "table1_2026_12_02.qs2"))
  now <- list(
    small = table1(d20f, by = "g", vars = vars20),
    small_styled = table1(d20f, by = "g", vars = vars20, style = fixture_style),
    big = table1(dbig, by = "g", vars = varsbig),
    big_styled = table1(dbig, by = "g", vars = varsbig, style = fixture_style)
  )
  # The columns of `x` named `j`, as a list without the attributes of `x`.
  columns <- function(x, j) {
    return(lapply(stats::setNames(j, j), function(k) return(x[[k]])))
  }
  expect_identical(names(now), names(frozen))
  for (k in names(frozen)) {
    old <- frozen[[k]]
    expect_same_values(
      columns(now[[k]], names(old)),
      columns(old, names(old)),
      label = k
    )
    expect_identical(attr(now[[k]], "footnotes"), attr(old, "footnotes"))
  }
  # The new columns hold NA where they do not apply. z of d20f is cont:
  # a is (1:10) / 3, so its median is 5.5 / 3; b is 11:20, so 15.5. All
  # has 20 values, and its median is (10 / 3 + 11) / 2.
  t1 <- now$small_styled
  expect_identical(t1$level, rep(NA_character_, 8))
  expect_identical(t1$row, rep("value", 8))
  expect_identical(t1$median[1:4], rep(NA_real_, 4))
  expect_same_values(t1$median[5:8], c((10 / 3 + 11) / 2, 15.5, 5.5 / 3, NA))
})

test_that("a style adds value_pretty and p_pretty and changes no other column", {
  plain <- table1(d20f, by = "g", vars = vars20)
  styled <- table1(d20f, by = "g", vars = vars20, style = fixture_style)
  expect_identical(
    names(styled),
    c(names(plain), "row", "value_pretty", "p_pretty")
  )
  expect_identical(as.list(styled)[names(plain)], as.list(plain))
  expect_identical(
    styled$value_pretty,
    c(
      "9 (50.0); 2 missing",
      "6 (75.0); 2 missing",
      "3 (30.0)",
      NA,
      "8.7 (7.35)",
      "15.5 (3.03)",
      "1.8 (1.01)",
      NA
    )
  )
  expect_identical(
    attr(styled, "footnotes"),
    "Values are n (percent) or mean (SD)."
  )
})

test_that("table1_styles lists the style files of the style folder, sorted", {
  # pbn 2026.12.9 installs one style.
  expect_identical(table1_styles(), "ijoa_brief_report_2026_11_21")
  dir <- withr::local_tempdir()
  file.create(file.path(
    dir,
    c("b_2026_01_01.yml", "a_2026_01_02.yml", "Bad_2026_01_01.yml", "a.yml")
  ))
  local_mocked_bindings(table1_style_dir = function() return(dir))
  expect_identical(table1_styles(), c("a_2026_01_02", "b_2026_01_01"))
  local_mocked_bindings(table1_style_dir = function() return(""))
  expect_identical(table1_styles(), character(0))
})

test_that("a style name loads the installed style of that name", {
  local_mocked_bindings(
    table1_style_dir = function() return(test_path("fixtures"))
  )
  expect_identical(table1_styles(), "fixture_2026_12_01")
  by_name <- table1(d20, by = "g", vars = vars20, style = "fixture_2026_12_01")
  by_path <- table1(d20, by = "g", vars = vars20, style = fixture_style)
  expect_identical(by_name$value_pretty, by_path$value_pretty)
  expect_identical(
    attr(read_table1_style("fixture_2026_12_01"), "file"),
    file.path(test_path("fixtures"), "fixture_2026_12_01.yml")
  )
})

test_that("a bad style name is an error that names it", {
  # expect_error() without a pattern catches any error, and the message is
  # then compared exactly. So an error from a later step fails the
  # comparison, and does not pass through as a test error.
  err <- expect_error(
    table1(d20, by = "g", vars = vars20, style = "nope_2026_01_01")
  )
  expect_identical(
    conditionMessage(err),
    paste0(
      "pbn has no Table 1 style named 'nope_2026_01_01'. The installed ",
      "styles are: ijoa_brief_report_2026_11_21"
    )
  )
  local_mocked_bindings(table1_style_dir = function() return(""))
  err <- expect_error(
    table1(d20, by = "g", vars = vars20, style = "nope_2026_01_01")
  )
  expect_identical(
    conditionMessage(err),
    "pbn has no Table 1 style named 'nope_2026_01_01'. pbn installs no style."
  )
  local_mocked_bindings(
    table1_style_dir = function() return(test_path("fixtures"))
  )
  err <- expect_error(
    table1(d20, by = "g", vars = vars20, style = "nope_2026_01_01")
  )
  expect_identical(
    conditionMessage(err),
    paste0(
      "pbn has no Table 1 style named 'nope_2026_01_01'. The installed ",
      "styles are: fixture_2026_12_01"
    )
  )
  expect_error(
    table1(d20, by = "g", vars = vars20, style = "nope.yml"),
    "The style file nope.yml does not exist.",
    fixed = TRUE
  )
  expect_error(
    table1(d20, by = "g", vars = vars20, style = c("a", "b")),
    "`style` must be one string",
    fixed = TRUE
  )
})

test_that("an unknown field is an error that names the field and the file", {
  f <- style_with(function(s) {
    s$bin$colour <- list(value = "red", source = "editorial choice")
    return(s)
  })
  expect_error(
    table1(d20, by = "g", vars = vars20, style = f),
    paste0("The style file ", f, " has an unknown field: bin.colour."),
    fixed = TRUE
  )
  f <- style_with(function(s) {
    s$colours <- list(value = "red", source = "editorial choice")
    return(s)
  })
  expect_error(
    read_table1_style(f),
    paste0("The style file ", f, " has an unknown field: colours."),
    fixed = TRUE
  )
  f <- style_with(function(s) {
    s$p$digits$note <- "three"
    return(s)
  })
  expect_error(
    read_table1_style(f),
    paste0("The style file ", f, " has an unknown field: p.digits.note."),
    fixed = TRUE
  )
})

test_that("every field of the schema is checked: an ill-typed value, a missing field and a missing source are errors that name it", {
  # The style is fixtures/fixture_full.yml, which has every field. The
  # message for a YAML list as the value, for each of the 21 fields.
  string <- "must be one quoted string."
  digits <- "must be a whole number from 0 to 10."
  threshold <- "must be null, or a number above 0 and below 1."
  ill <- list(
    bin.template = string,
    bin.pct_digits = digits,
    cont.template = string,
    cont.mean_digits = digits,
    cont.sd_digits = digits,
    cont.median_digits = digits,
    cont.other_template = string,
    cat.template = string,
    cat.pct_digits = digits,
    cat.heading_template = string,
    cat.level_prefix = string,
    p.digits = digits,
    p.template = string,
    p.lower = threshold,
    p.below_template = string,
    p.upper = threshold,
    p.above_template = string,
    p.significant = "must be a whole number from 1 to 10.",
    thousands.mark = string,
    thousands.from = "must be a number above 0.",
    decimal.mark = "must be one character that is not a digit.",
    missing.show = paste0(
      "must be one of: never, if_any, always, row_if_any, row_always."
    ),
    missing.template = string,
    missing.row_template = string,
    missing.row_pct_digits = digits,
    missing.row_label = string
  )
  # A new field of pbn 2026.12.3 is optional. Without it, the error names
  # the field that needs it.
  needs <- c(
    cont.median_digits = "The field cont.template of the style file %s holds {median}, so the style needs the field cont.median_digits.",
    missing.row_template = "The field missing.show of the style file %s is row_if_any, so the style needs the field missing.row_template.",
    missing.row_pct_digits = "The field missing.row_template of the style file %s holds {pct}, so the style needs the field missing.row_pct_digits."
  )
  fields <- unlist(lapply(names(style_schema), function(section) {
    return(paste0(section, ".", names(style_schema[[section]])))
  }))
  expect_identical(sort(fields), sort(names(ill)))
  # The full style with the optional fields of pbn 2026.12.30 too. They are
  # not in fixture_full.yml, because p.significant would change its outputs.
  full_style <- style_with(
    function(s) {
      s$cont$other_template <- list(
        value = "{median} [{q1}-{q3}]",
        source = "editorial choice"
      )
      s$p$significant <- list(value = 2, source = "editorial choice")
      return(s)
    },
    base = test_path("fixtures", "fixture_full.yml")
  )
  for (section in names(style_schema)) {
    for (name in names(style_schema[[section]])) {
      field <- paste0(section, ".", name)
      f <- style_with(
        function(s) {
          s[[section]][[name]]$value <- list("a", "b")
          return(s)
        },
        base = full_style
      )
      expect_identical(
        error_message(read_table1_style(f)),
        paste0("The field ", field, " of the style file ", f, " ", ill[[field]])
      )
      f <- style_with(
        function(s) {
          s[[section]][[name]] <- NULL
          return(s)
        },
        base = full_style
      )
      # The fields of pbn 2026.12.4 are optional, and no other field needs
      # them. The full style does not use cont.mean_digits, cont.sd_digits
      # and missing.template, so since pbn 2026.12.8 it needs none of them.
      unused <- c(
        "cat.level_prefix",
        "missing.row_label",
        "cont.mean_digits",
        "cont.sd_digits",
        "missing.template",
        "cont.other_template",
        "p.significant"
      )
      absent <- if (field %in% unused) {
        "no error"
      } else if (field %in% names(needs)) {
        sprintf(needs[[field]], f)
      } else {
        paste0("The style file ", f, " lacks the field ", field, ".")
      }
      expect_identical(error_message(read_table1_style(f)), absent)
      f <- style_with(
        function(s) {
          s[[section]][[name]]$source <- NULL
          return(s)
        },
        base = full_style
      )
      expect_identical(
        error_message(read_table1_style(f)),
        paste0("The style file ", f, " lacks the field ", field, ".source.")
      )
    }
  }
  f <- style_with(function(s) {
    s$footnotes <- NULL
    return(s)
  })
  expect_identical(
    error_message(read_table1_style(f)),
    paste0("The style file ", f, " lacks the field footnotes.")
  )
})

test_that("a style needs cont.mean_digits and cont.sd_digits only when cont.template holds {mean} or {sd}", {
  # The fixture style has the template "{mean} ({sd})".
  for (name in c("mean_digits", "sd_digits")) {
    f <- style_with(function(s) {
      s$cont[[name]] <- NULL
      return(s)
    })
    key <- sub("_digits", "", name)
    expect_identical(
      error_message(read_table1_style(f)),
      paste0(
        "The field cont.template of the style file ",
        f,
        " holds {",
        key,
        "}, so the style needs the field cont.",
        name,
        "."
      )
    )
  }
  # A template of the median and the quartiles uses neither field.
  median <- function(s) {
    s$cont$template$value <- "{median} ({q1}-{q3})"
    s$cont$median_digits <- list(value = 1, source = "test")
    return(s)
  }
  with_both <- style_with(median)
  without <- style_with(function(s) {
    s <- median(s)
    s$cont$mean_digits <- NULL
    s$cont$sd_digits <- NULL
    return(s)
  })
  expect_identical(error_message(read_table1_style(without)), "no error")
  expect_identical(
    table1(d20, by = "g", vars = vars20, style = without),
    table1(d20, by = "g", vars = vars20, style = with_both)
  )
  # A template that holds {mean} only needs no cont.sd_digits, and a
  # template with no placeholder needs no digits.
  f <- style_with(function(s) {
    s$cont$template$value <- "{mean}"
    s$cont$sd_digits <- NULL
    return(s)
  })
  t1 <- table1(d20, by = "g", vars = vars20, style = f)
  expect_identical(t1$value_pretty[t1$var == "z"], c("8.7", "1.8", "15.5"))
  f <- style_with(function(s) {
    s$cont$template$value <- "see text"
    s$cont$mean_digits <- NULL
    s$cont$sd_digits <- NULL
    return(s)
  })
  t1 <- table1(d20, by = "g", vars = vars20, style = f)
  expect_identical(t1$value_pretty[t1$var == "z"], rep("see text", 3))
})

test_that("a style needs missing.template only when missing.show is if_any or always", {
  for (show in c("if_any", "always")) {
    f <- style_with(function(s) {
      s$missing$show$value <- show
      s$missing$template <- NULL
      return(s)
    })
    expect_identical(
      error_message(read_table1_style(f)),
      paste0(
        "The field missing.show of the style file ",
        f,
        " is ",
        show,
        ", so the style needs the field missing.template."
      )
    )
  }
  # missing.show never and the two row choices do not use it.
  rows <- list(value = "{missing}", source = "test")
  for (show in c("never", "row_if_any", "row_always")) {
    change <- function(s) {
      s$missing$show$value <- show
      s$missing$row_template <- rows
      return(s)
    }
    with_it <- style_with(change)
    without <- style_with(function(s) {
      s <- change(s)
      s$missing$template <- NULL
      return(s)
    })
    expect_identical(
      error_message(read_table1_style(without)),
      "no error",
      label = show
    )
    expect_identical(
      table1(d20, by = "g", vars = vars20, style = without),
      table1(d20, by = "g", vars = vars20, style = with_it),
      label = show
    )
  }
})

test_that("each check of a value gives its own message", {
  cases <- list(
    list("bin", "pct_digits", 1.5, "must be a whole number from 0 to 10."),
    list(
      "bin",
      "template",
      "{events} ({median})",
      "holds {median}. It can hold only {events}, {n}, {pct}."
    ),
    list("p", "lower", 1.5, "must be null, or a number above 0 and below 1."),
    list("p", "lower", 0.0005, "must have no more decimals than p.digits."),
    list("thousands", "from", -1, "must be a number above 0."),
    list("thousands", "mark", 1, "must be one quoted string."),
    list(
      "missing",
      "show",
      "sometimes",
      "must be one of: never, if_any, always, row_if_any, row_always."
    )
  )
  for (case in cases) {
    f <- style_with(function(s) {
      s[[case[[1]]]][[case[[2]]]]$value <- case[[3]]
      return(s)
    })
    expect_identical(
      error_message(read_table1_style(f)),
      paste0(
        "The field ",
        case[[1]],
        ".",
        case[[2]],
        " of the style file ",
        f,
        " ",
        case[[4]]
      )
    )
  }
  f <- style_with(function(s) {
    s$p$lower$value <- 0.5
    s$p$upper$value <- 0.4
    return(s)
  })
  expect_identical(
    error_message(read_table1_style(f)),
    paste0(
      "The field p.lower of the style file ",
      f,
      " must be below p.upper."
    )
  )
  f <- style_with(function(s) {
    s$bin$template$source <- " "
    return(s)
  })
  expect_identical(
    error_message(read_table1_style(f)),
    paste0(
      "The field bin.template of the style file ",
      f,
      " needs a source: one string that is not empty."
    )
  )
  f <- style_with(function(s) {
    s$footnotes[[1]]$value <- 3
    return(s)
  })
  expect_identical(
    error_message(read_table1_style(f)),
    paste0(
      "The field footnotes[1] of the style file ",
      f,
      " must have a value that is one quoted string."
    )
  )
  f <- style_with(function(s) {
    s$bin$pct_digits <- 1
    return(s)
  })
  expect_identical(
    error_message(read_table1_style(f)),
    paste0(
      "The field bin.pct_digits of the style file ",
      f,
      " must be a map with the keys value and source."
    )
  )
})

test_that("a withdrawn style stops table1() with the version that withdrew it and the reason", {
  withdrawn <- paste0(
    "pbn 2026.12.4 withdrew the Table 1 style 'ijoa_brief_report_2026_11_20', ",
    "because it was not proven against real published tables: it has no ",
    "reference tables, and 7 of its 18 field sources are an editorial ",
    "choice. table1_styles() gives the installed styles."
  )
  expect_identical(
    error_message(table1(
      d20,
      by = "g",
      vars = vars20,
      style = "ijoa_brief_report_2026_11_20"
    )),
    withdrawn
  )
  # The message stays the same when a style folder holds the file.
  dir <- withr::local_tempdir()
  file.copy(
    test_path("fixtures", "released", "ijoa_brief_report_2026_11_20.yml"),
    dir
  )
  local_mocked_bindings(table1_style_dir = function() return(dir))
  expect_identical(
    error_message(read_table1_style("ijoa_brief_report_2026_11_20")),
    withdrawn
  )
})

test_that("table1_styles() does not list a withdrawn style, and pbn installs no file of it", {
  expect_identical(
    system.file("table1", "ijoa_brief_report_2026_11_20.yml", package = "pbn"),
    ""
  )
  expect_false("ijoa_brief_report_2026_11_20" %in% table1_styles())
  dir <- withr::local_tempdir()
  file.create(file.path(
    dir,
    c("ijoa_brief_report_2026_11_20.yml", "a_2026_01_01.yml")
  ))
  local_mocked_bindings(table1_style_dir = function() return(dir))
  expect_identical(table1_styles(), "a_2026_01_01")
})

# decimal.mark ------------------------------------------------------------------

# The style `base` with decimal.mark `mark`.
with_decimal <- function(mark, env = parent.frame(), base = fixture_style) {
  return(style_with(
    function(s) {
      s$decimal <- list(mark = list(value = mark, source = "editorial choice"))
      return(s)
    },
    env = env,
    base = base
  ))
}

test_that("decimal.mark prints the mid-line decimal point in pct, mean, sd, median, q1, q3 and p", {
  mid <- with_decimal("\u00b7")
  # 12 of 267 = 4.494%. The mean of z is 23.4 and its sd is 0.
  d <- data.table::data.table(
    g = rep(c("a", "b"), c(167, 100)),
    x = c(rep(1, 12), rep(0, 255)),
    z = rep(23.4, 267)
  )
  t1 <- table1(d, by = "g", vars = vars20, style = mid)
  expect_identical(t1$value_pretty[1], "12 (4\u00b75)")
  expect_identical(t1$value_pretty[4], "23\u00b74 (0\u00b700)")
  f <- style_with(
    function(s) {
      s$bin$template$value <- "{events} ({pct}%)"
      s$p$template$value <- "{p}"
      return(s)
    },
    base = mid
  )
  t1 <- table1(d, by = "g", vars = vars20, style = f)
  expect_identical(t1$value_pretty[1], "12 (4\u00b75%)")
  style <- read_table1_style(f)
  expect_identical(
    format_p(c(0.0341, 0.0004, 0.9996), style),
    c("0\u00b7034", "P <0\u00b7001", "P >0\u00b7999")
  )
  # Each number of the default output, with the mid-line point. The full
  # style gives the median, the quartiles and the pct of a Missing row.
  for (base in c(fixture_style, full_style)) {
    dot <- table1(d20, by = "g", vars = vars20, style = base)
    t1 <- table1(
      d20,
      by = "g",
      vars = vars20,
      style = with_decimal("\u00b7", base = base)
    )
    expect_identical(
      t1$value_pretty,
      gsub(".", "\u00b7", dot$value_pretty, fixed = TRUE)
    )
    expect_identical(
      t1$p_pretty,
      gsub(".", "\u00b7", dot$p_pretty, fixed = TRUE)
    )
  }
  # The thousands mark stays.
  t1 <- table1(dbig, by = "g", vars = varsbig, style = mid)
  expect_identical(
    t1$value_pretty,
    c("13,581 (54\u00b73)", "12,347 (61\u00b77)", "1234 (24\u00b77)")
  )
})

test_that("without decimal.mark, and with decimal.mark \".\", a style prints as before", {
  # The strings of pbn 2026.12.24, before decimal.mark.
  before <- list(
    fixture = list(
      value = c(
        "9 (50.0); 2 missing",
        "3 (30.0)",
        "6 (75.0); 2 missing",
        "8.7 (7.35)",
        "1.8 (1.01)",
        "15.5 (3.03)"
      ),
      p = c(rep("P =0.153", 3), rep(NA, 3))
    ),
    full = list(
      value = c(
        "9 (50.0)",
        "3 (30.0)",
        "6 (75.0)",
        "2 (10.0%)",
        "0 (0.0%)",
        "2 (20.0%)",
        "7.2 (1.9-15.2)",
        "1.8 (1.1-2.6)",
        "15.5 (13.2-17.8)"
      ),
      p = c(rep("P =0.153", 3), rep(NA, 6))
    )
  )
  bases <- c(fixture = fixture_style, full = full_style)
  for (name in names(bases)) {
    t1 <- table1(d20, by = "g", vars = vars20, style = bases[[name]])
    expect_identical(t1$value_pretty, before[[name]]$value, label = name)
    expect_identical(t1$p_pretty, before[[name]]$p, label = name)
    dot <- with_decimal(".", base = bases[[name]])
    expect_identical(
      table1(d20, by = "g", vars = vars20, style = dot),
      t1,
      label = name
    )
  }
})

test_that("decimal.mark must be one character that is not a digit, and not thousands.mark", {
  for (mark in list(",", "..", "", "5", 1)) {
    f <- with_decimal(mark)
    expect_identical(
      error_message(read_table1_style(f)),
      paste0(
        "The field decimal.mark of the style file ",
        f,
        " ",
        if (identical(mark, ",")) {
          "must differ from thousands.mark."
        } else {
          "must be one character that is not a digit."
        }
      ),
      label = deparse(mark)
    )
  }
  # With no thousands mark, the comma is a good decimal mark.
  f <- style_with(
    function(s) {
      s$thousands$mark$value <- ""
      return(s)
    },
    base = with_decimal(",")
  )
  t1 <- table1(d20, by = "g", vars = vars20, style = f)
  expect_identical(t1$value_pretty[4], "8,7 (7,35)")
})

test_that("table1() formats as without OutDec when options(OutDec = \",\") is set", {
  withr::local_options(OutDec = ",")
  t1 <- table1(dbig, by = "g", vars = varsbig, style = fixture_style)
  expect_identical(
    t1$value_pretty,
    c("13,581 (54.3)", "12,347 (61.7)", "1234 (24.7)")
  )
  th <- read_table1_style(fixture_style)$thousands
  expect_identical(
    format_number(c(9999.94, 9999.96, 1234567.891, NA), 1, th),
    c("9999.9", "10,000.0", "1,234,567.9", NA)
  )
  expect_identical(
    format_number(c(12.34, 12345.6), 1, th, decimal = "·"),
    c("12·3", "12,345·6")
  )
})

# A style with p.significant 2, p.digits 4 and p.lower 0.0001, as The Lancet
# asks: two significant figures, at most four decimals, or <0.0001.
significant_style <- function(env = parent.frame()) {
  return(style_with(
    function(s) {
      s$p$digits$value <- 4
      s$p$lower$value <- 0.0001
      s$p$significant <- list(value = 2, source = "editorial choice")
      return(s)
    },
    env = env
  ))
}

test_that("p.significant prints p with that many significant figures, capped at p.digits decimals", {
  st <- read_table1_style(significant_style())
  expect_identical(
    format_p(c(0.0234, 0.5, 0.0995, 0.00012, 0.00004, 0.99, NA), st),
    c(
      "P =0.023",
      "P =0.50",
      "P =0.10",
      "P =0.0001",
      "P <0.0001",
      "P =0.99",
      NA
    )
  )
  # Without p.significant, p keeps p.digits decimals.
  st$p$significant <- NULL
  expect_identical(format_p(c(0.0234, 0.5), st), c("P =0.0234", "P =0.5000"))
})

test_that("p.significant must be a whole number from 1 to 10", {
  for (bad in list(0, 1.5, 11, "2")) {
    f <- style_with(function(s) {
      s$p$significant <- list(value = bad, source = "editorial choice")
      return(s)
    })
    expect_match(
      error_message(table1(d20, by = "g", vars = vars20, style = f)),
      "The field p.significant of the style file .* must be a whole number from 1 to 10.",
      info = format(bad)
    )
  }
})

# The fixture style with cont.other_template, the median and quartiles.
other_style <- function(env = parent.frame()) {
  return(style_with(
    function(s) {
      s$cont$other_template <- list(
        value = "{median} [{q1}-{q3}]",
        source = "editorial choice"
      )
      s$cont$median_digits <- list(value = 1, source = "editorial choice")
      return(s)
    },
    env = env
  ))
}

test_that("a cont variable with template \"other\" in vars gets cont.other_template, and the others keep cont.template", {
  d <- data.table::copy(d20)
  d$w <- d$z
  vars <- data.table::data.table(
    var = c("z", "w"),
    type = c("cont", "cont"),
    template = c(NA, "other")
  )
  t1 <- table1(d, by = "g", vars = vars, style = other_style())
  plain <- table1(
    d,
    by = "g",
    vars = vars[, c("var", "type")],
    style = other_style()
  )
  expect_identical(
    t1$value_pretty[t1$var == "z"],
    plain$value_pretty[plain$var == "z"]
  )
  w <- t1[t1$var == "w", ]
  expect_identical(
    w$value_pretty,
    sprintf(
      "%s [%s-%s]",
      formatC(w$median, format = "f", digits = 1),
      formatC(w$q1, format = "f", digits = 1),
      formatC(w$q3, format = "f", digits = 1)
    )
  )
  # "" in template is the same as NA.
  vars$template <- c("", "other")
  expect_identical(table1(d, by = "g", vars = vars, style = other_style()), t1)
})

test_that("the column template of vars is checked: other needs cont.other_template, a cont variable and no other value", {
  d <- data.table::copy(d20)
  vars <- data.table::data.table(
    var = c("x", "z"),
    type = c("bin", "cont"),
    template = c(NA, "other")
  )
  expect_identical(
    error_message(table1(d, by = "g", vars = vars, style = fixture_style)),
    paste0(
      "The style file ",
      fixture_style,
      " has no field cont.other_template, so it cannot format the variable ",
      "z with the template \"other\"."
    )
  )
  vars$template <- c("other", NA)
  expect_identical(
    error_message(table1(d, by = "g", vars = vars, style = other_style())),
    "The column template of `vars` can be \"other\" only for a \"cont\" variable. It is not for: x"
  )
  vars$template <- c(NA, "median")
  expect_identical(
    error_message(table1(d, by = "g", vars = vars)),
    "The column template of `vars` must be NA, \"\" or \"other\". It is not for: z"
  )
  # cont.other_template needs the digits of each number it holds.
  f <- style_with(function(s) {
    s$cont$other_template <- list(
      value = "{median} [{q1}-{q3}]",
      source = "editorial choice"
    )
    return(s)
  })
  expect_match(
    error_message(table1(d20, by = "g", vars = vars20, style = f)),
    "The field cont.other_template of the style file .* holds \\{median\\}, so the style needs the field cont.median_digits."
  )
})
