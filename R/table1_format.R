# The formatting of table1() with a style, moved from table1.R to keep each
# file under 1000 code lines.

# formatting ------------------------------------------------------------------

# The decimal mark of `style`. A style without decimal.mark has ".".
decimal_mark <- function(style) {
  mark <- style[["decimal"]][["mark"]]$value
  if (is.null(mark)) {
    return(".")
  }
  return(mark)
}

# `x` rounded by formatC() with `digits` decimals and the decimal mark
# `decimal`. formatC() always gets decimal.mark, because its default is
# getOption("OutDec"), which a user MAY set to ",".
format_fixed <- function(x, digits, decimal, big.mark = "") {
  return(formatC(
    x,
    format = "f",
    digits = digits,
    big.mark = big.mark,
    decimal.mark = decimal
  ))
}

# `template` with each {key} replaced by the element of values[[key]]. The
# result is NA where a value of a placeholder in the template is NA.
fill_template <- function(template, values) {
  out <- rep(template, length(values[[1]]))
  for (key in names(values)) {
    out <- vapply(
      seq_along(out),
      function(i) {
        return(gsub(
          paste0("{", key, "}"),
          values[[key]][i],
          out[i],
          fixed = TRUE
        ))
      },
      character(1)
    )
  }
  return(out)
}

# `x` with `digits` decimals and the decimal mark `decimal`. A number whose
# rounded absolute value is thousands.from or more gets the thousands mark.
# NA stays NA.
format_number <- function(x, digits, thousands, decimal = ".") {
  out <- formatC(x, format = "f", digits = digits, decimal.mark = ".")
  big <- !is.na(x)
  big[big] <- abs(as.numeric(out[big])) >= thousands$from$value
  out <- format_fixed(x, digits, decimal)
  out[big] <- format_fixed(x[big], digits, decimal, thousands$mark$value)
  out[is.na(x)] <- NA_character_
  return(out)
}

# The cell of a "bin" or a "cat" row. `fields` is the section bin or cat.
format_count <- function(rows, fields, thousands, decimal) {
  return(fill_template(
    fields$template$value,
    list(
      events = format_number(rows$events, 0, thousands),
      n = format_number(rows$n, 0, thousands),
      pct = format_number(
        rows$pct,
        fields$pct_digits$value,
        thousands,
        decimal
      )
    )
  ))
}

# The cell of each "cont" row, from the field `template` of the section cont
# of each row. A number is a placeholder only when the style has its digits:
# the mean, the SD, and the median and the quartiles.
format_cont <- function(rows, style, template) {
  th <- style$thousands
  s <- style$cont
  digits <- list(
    mean = s[["mean_digits"]]$value,
    sd = s[["sd_digits"]]$value,
    median = s[["median_digits"]]$value,
    q1 = s[["median_digits"]]$value,
    q3 = s[["median_digits"]]$value
  )
  values <- list()
  for (key in names(Filter(Negate(is.null), digits))) {
    values[[key]] <- format_number(
      rows[[key]],
      digits[[key]],
      th,
      decimal_mark(style)
    )
  }
  out <- rep(NA_character_, length(rows$mean))
  for (name in unique(template)) {
    keep <- template == name
    out[keep] <- if (length(values) == 0) {
      s[[name]]$value
    } else {
      fill_template(
        s[[name]]$value,
        lapply(values, function(v) return(v[keep]))
      )
    }
  }
  return(out)
}

# The percent of all rows of the group that are missing, missing ones
# included. NA for a group with no row.
missing_pct <- function(missing, n) {
  total <- missing + n
  pct <- 100 * missing / total
  pct[total == 0] <- NA_real_
  return(pct)
}

# The cell of a Missing row: the missing count, and its percent of all rows
# of the group, missing ones included.
format_missing_row <- function(missing, n, style) {
  pct <- missing_pct(missing, n)
  return(fill_template(
    style$missing$row_template$value,
    list(
      missing = format_number(missing, 0, style$thousands),
      pct = format_number(
        pct,
        style$missing$row_pct_digits$value,
        style$thousands,
        decimal_mark(style)
      )
    )
  ))
}

# The rows of one variable with the rows that the style adds: for a "cat"
# variable a heading row first, which takes the P of the variable, and the
# Missing row last when missing.show asks for it. The first `n_groups` rows
# hold one row per group.
add_style_rows <- function(rows, type, n_groups, style, label) {
  first <- data.table::as.data.table(rows_of(rows, seq_len(n_groups)))
  heading <- NULL
  if (type == "cat") {
    heading <- extra_rows(
      first,
      "heading",
      rep(style$cat$heading_template$value, n_groups),
      first$p_pretty,
      label
    )
    data.table::set(rows, j = "p_pretty", value = NA_character_)
    rows <- data.table::as.data.table(rows_of(rows, !is.na(rows$level)))
    prefix <- style$cat[["level_prefix"]]$value
    if (!is.null(prefix)) {
      data.table::set(rows, j = "label", value = paste0(prefix, rows$level))
    }
  }
  missing <- NULL
  show <- style$missing$show$value
  if (
    show == "row_always" || (show == "row_if_any" && any(first$missing > 0))
  ) {
    row_label <- style$missing[["row_label"]]$value
    missing <- extra_rows(
      first,
      "missing",
      format_missing_row(first$missing, first$n, style),
      NA_character_,
      if (is.null(row_label)) NA_character_ else row_label
    )
    data.table::set(
      missing,
      j = "pct",
      value = missing_pct(first$missing, first$n)
    )
  }
  return(data.table::rbindlist(list(heading, rows, missing)))
}

# A heading row or a Missing row for each group of `first`. It keeps var,
# grp, n, missing, p and test, and the other numbers are NA.
extra_rows <- function(first, row, value, p_pretty, label) {
  out <- data.table::copy(first)
  for (j in c("mean", "sd", "pct", "median", "q1", "q3")) {
    data.table::set(out, j = j, value = NA_real_)
  }
  data.table::set(out, j = "events", value = NA_integer_)
  data.table::set(out, j = "level", value = NA_character_)
  data.table::set(out, j = "label", value = label)
  data.table::set(out, j = "row", value = row)
  data.table::set(out, j = "value_pretty", value = value)
  data.table::set(out, j = "p_pretty", value = p_pretty)
  return(out)
}

# One section row for each group of `first`: `row` "section", `grp` the
# group, `label` the section, and NA in every other column.
section_rows <- function(first, section) {
  out <- data.table::copy(first)
  for (j in setdiff(names(out), c("grp", "label", "row"))) {
    data.table::set(out, j = j, value = out[[j]][NA_integer_])
  }
  data.table::set(out, j = "label", value = section)
  data.table::set(out, j = "row", value = "section")
  return(out)
}

# Adds missing.template to the end of each cell that missing.show selects.
add_missing <- function(value, missing, style) {
  show <- style$missing$show$value
  add <- !is.na(value) &
    (show == "always" | (show == "if_any" & missing > 0))
  value[add] <- paste0(
    value[add],
    fill_template(
      style$missing$template$value,
      list(missing = format_number(missing[add], 0, style$thousands))
    )
  )
  return(value)
}

# The text of each p of `p`. With p.significant, p has that many
# significant figures and at most p.digits decimals.
format_p <- function(p, style) {
  s <- style$p
  digits <- s$digits$value
  decimal <- decimal_mark(style)
  significant <- s[["significant"]]$value
  text <- if (is.null(significant)) {
    format_fixed(p, digits, decimal)
  } else {
    format_significant(p, significant, digits, decimal)
  }
  out <- fill_template(s$template$value, list(p = text))
  out[is.na(p)] <- NA_character_
  lower <- s$lower$value
  if (!is.null(lower)) {
    out[!is.na(p) & p < lower] <- fill_template(
      s$below_template$value,
      list(lower = format_fixed(lower, digits, decimal))
    )
  }
  upper <- s$upper$value
  if (!is.null(upper)) {
    out[!is.na(p) & p > upper] <- fill_template(
      s$above_template$value,
      list(upper = format_fixed(upper, digits, decimal))
    )
  }
  return(out)
}

# Each number of `x` with `significant` significant figures and at most
# `digits` decimals. The decimals come from the number after the rounding to
# significant figures, so 0.0995 with 2 gives 0.10.
format_significant <- function(x, significant, digits, decimal) {
  r <- signif(x, significant)
  d <- significant - 1 - floor(log10(abs(r)))
  d[!is.finite(d)] <- digits
  d <- pmin(pmax(d, 0), digits)
  return(vapply(
    seq_along(x),
    function(i) return(format_fixed(x[i], d[i], decimal)),
    character(1)
  ))
}

# The columns of `out` at the rows `keep`, as a list. pbn does not import
# data.table, so `out[keep]` would select columns.
rows_of <- function(out, keep) {
  return(lapply(as.list(out), function(v) return(v[keep])))
}

# The output of table1() with the columns row, value_pretty and p_pretty, the
# rows that the style adds, and the attribute footnotes. `type` is the type
# of each row, `index` the number of its variable in `vars`, and `n_groups`
# the number of groups, "All" included. `template` is the field of the
# section cont that formats each row.
format_table1 <- function(
  out,
  type,
  template,
  index,
  n_groups,
  style,
  labels,
  sections
) {
  value <- rep(NA_character_, nrow(out))
  for (t in intersect(c("bin", "cat"), type)) {
    keep <- type == t
    value[keep] <- format_count(
      rows_of(out, keep),
      style[[t]],
      style$thousands,
      decimal_mark(style)
    )
  }
  cont <- type == "cont"
  value[cont] <- format_cont(rows_of(out, cont), style, template[cont])
  value <- add_missing(value, out$missing, style)
  data.table::set(out, j = "row", value = rep("value", nrow(out)))
  data.table::set(out, j = "value_pretty", value = value)
  data.table::set(out, j = "p_pretty", value = format_p(out$p, style))
  show <- style$missing$show$value
  starts <- nzchar(sections) & !duplicated(sections)
  if (
    any(type == "cat") || show %in% c("row_if_any", "row_always") || any(starts)
  ) {
    pieces <- split(seq_len(nrow(out)), index)
    out <- data.table::rbindlist(lapply(seq_along(pieces), function(k) {
      i <- pieces[[k]]
      rows <- data.table::as.data.table(rows_of(out, i))
      first <- data.table::as.data.table(rows_of(rows, seq_len(n_groups)))
      rows <- add_style_rows(rows, type[i[1]], n_groups, style, labels[k])
      if (!starts[k]) {
        return(rows)
      }
      return(data.table::rbindlist(list(
        section_rows(first, sections[k]),
        rows
      )))
    }))
  }
  notes <- vapply(
    style$footnotes,
    function(f) return(f$value),
    character(1)
  )
  data.table::setattr(out, "footnotes", notes)
  return(out)
}
