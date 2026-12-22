# The checks of a results object, contract_rows(). Each rule returns one row:
# rule, status, detail.

exclusions_columns <- c("step", "n_before", "n_excluded", "n_after")

# The attributes that the walk of the results does not go into. R sets names,
# dim, dimnames, row.names, class, levels, tzone, units and comment, and
# each holds names, sizes or labels. data.table sets .internal.selfref, an
# external pointer to the table itself that holds no code, sorted, the key
# columns, and index, a row order with one entry for each row. Each other
# attribute is walked, for example label and format.spss on a column read
# from an SPSS file.
skipped_attributes <- c(
  "names",
  "dim",
  "dimnames",
  "row.names",
  "class",
  "levels",
  "tzone",
  "units",
  "comment",
  "sorted",
  "index",
  ".internal.selfref"
)

result_row <- function(rule, failures, pass_detail) {
  if (length(failures) == 0) {
    return(data.frame(rule = rule, status = "PASS", detail = pass_detail))
  }
  return(data.frame(
    rule = rule,
    status = "FAIL",
    detail = paste(failures, collapse = "; ")
  ))
}

# The checks of a results object: the rules of writeit::check_results(), without
# results_current, which needs the files, and the rules of pbn on its own
# parts. One row for each rule, with `rule`, `status` and `detail`.
contract_rows <- function(x) {
  found <- writeit::check_results(x)
  return(rbind(
    found[found$rule != "results_current", , drop = FALSE],
    rule_exclusions_table(x),
    rule_person_rows_by_sim(x),
    rule_manifest_scenario(x),
    rule_manifest_pbn(x)
  ))
}

rule_exclusions_table <- function(x) {
  rule <- "exclusions_table"
  if (!is.list(x) || !"exclusions" %in% names(x)) {
    return(result_row(
      rule,
      character(0),
      "there is no element exclusions, so nothing to check"
    ))
  }
  e <- x[["exclusions"]]
  if (!is.data.frame(e)) {
    return(result_row(rule, "exclusions is not a data.frame", ""))
  }
  want <- exclusions_want(x, e)
  if (!setequal(names(e), want) || ncol(e) != length(want)) {
    return(result_row(
      rule,
      paste0(
        "the columns are ",
        paste(names(e), collapse = ", "),
        "; they must be ",
        paste(want, collapse = ", ")
      ),
      ""
    ))
  }
  counts <- e[, exclusions_columns[-1], drop = FALSE]
  if (!all(vapply(counts, is.numeric, logical(1)))) {
    return(result_row(
      rule,
      "n_before, n_excluded and n_after must be numeric",
      ""
    ))
  }
  ok <- e$n_before - e$n_excluded == e$n_after
  bad <- which(is.na(ok) | !ok)
  failures <- if (length(bad) > 0) {
    paste0(
      "n_before - n_excluded != n_after on these rows: ",
      paste(bad, collapse = ", ")
    )
  } else {
    character(0)
  }
  return(result_row(
    rule,
    failures,
    paste0("the counts add up on every row; the number of rows is ", nrow(e))
  ))
}

# The columns that the exclusion table `e` of the results `x` MUST have.
# save_results() adds the column sim when it stacks simulations. The column
# data, which names the data of a cohort, is optional.
exclusions_want <- function(x, e) {
  want <- exclusions_columns
  if (is_stacked(x)) {
    want <- c("sim", want)
  }
  if ("data" %in% names(e)) {
    want <- c(want, "data")
  }
  return(want)
}

# The rule of writeit on rows for each person reads one count for the whole
# object. The rule person_rows_by_sim is that rule for stacked results. It takes
# them apart into the value of each simulation, and checks it against the row
# counts of the data of that simulation in manifest$n_rows_by_sim. A stacked
# table of 400 simulations with 1 row each passes when each simulation has 400
# rows of data. The manifest and the exclusion table do not count.
rule_person_rows_by_sim <- function(x) {
  rule <- "person_rows_by_sim"
  m <- if (is.list(x)) x[["manifest"]] else NULL
  if (!is_stacked(x)) {
    return(result_row(rule, character(0), "the results are not stacked"))
  }
  by_sim <- m[["n_rows_by_sim"]]
  if (!is.data.frame(by_sim)) {
    return(result_row(rule, "manifest has no data.frame n_rows_by_sim", ""))
  }
  results <- x[!names(x) %in% c("manifest", "exclusions")]
  sims <- if (is_count(m[["sims"]])) m[["sims"]] else max(c(0, by_sim$sim))
  slices <- unstack_value(results, sims)
  where <- character(0)
  checked <- 0L
  for (k in seq_len(sims)) {
    here <- by_sim[by_sim$sim %in% k, , drop = FALSE]
    n <- unlist(here[intersect(names(here), n_rows_columns)], use.names = FALSE)
    n <- unique(n[is.finite(n) & n >= 2])
    if (length(n) == 0) {
      next
    }
    checked <- checked + 1L
    found <- find_paths(slices[[k]], "x", function(o) {
      return(person_size(o, n))
    })
    names(found) <- paste0(names(found), recycle0 = TRUE, " in simulation ", k)
    where <- c(where, found)
  }
  return(result_row(
    rule,
    person_failures(where),
    if (checked == 0) {
      "n_rows_data is NA, 0 or 1 in each simulation, so nothing to check"
    } else {
      paste0(
        "in each of the ",
        checked,
        " simulations with 2 or more rows of data, no data.frame has the ",
        "rows of that data, and no vector or matrix has that many values ",
        "in one dimension"
      )
    }
  ))
}

# The failure of person_rows_by_sim for the paths `where`, or character(0).
person_failures <- function(where) {
  if (length(where) == 0) {
    return(character(0))
  }
  return(paste0(
    paste0(names(where), " (", where, ")", collapse = ", "),
    " has one value for each row of the data. Save a summary of it ",
    "instead. If it is an aggregate that has this size by chance, change ",
    "its shape so that the size differs, for example to a long data.frame ",
    "with an explicit grouping column, and say so in a comment"
  ))
}

# The columns of manifest$n_rows_by_sim with a row count.
n_rows_columns <- c(
  "n_rows_data",
  "n_rows_before_exclusions",
  "n_rows_after_exclusions"
)

# The stacked value `o` taken apart into a list with the value of each of
# the `sims` simulations. This undoes the rules of the section Stacking of
# save_results(): a data.frame with the column sim gives its rows of each
# simulation without that column, a list named sim_0001 to sim_<sims> gives
# its entries, and another plain list is taken apart element by element.
# Each other value is the same in each simulation.
unstack_value <- function(o, sims) {
  if (is.data.frame(o)) {
    if (!"sim" %in% names(o)) {
      return(rep(list(o), sims))
    }
    f <- as.data.frame(o)
    keep <- setdiff(names(f), "sim")
    rows <- split(seq_len(nrow(f)), factor(f$sim, levels = seq_len(sims)))
    return(unname(lapply(rows, function(i) {
      return(f[i, keep, drop = FALSE])
    })))
  }
  if (!is.list(o) || !is.null(oldClass(o))) {
    return(rep(list(o), sims))
  }
  if (identical(names(o), sim_folder(seq_len(sims)))) {
    return(unname(o))
  }
  parts <- lapply(o, unstack_value, sims = sims)
  return(lapply(seq_len(sims), function(k) {
    out <- lapply(parts, function(p) return(p[[k]]))
    names(out) <- names(o)
    return(out)
  }))
}

# The size of `o` when it has one value for each row of the data, for one of
# the row counts `n`: a data.frame with that many rows, an atomic vector of
# that length, or a matrix or an array with a dimension of that size. NULL
# otherwise.
person_size <- function(o, n) {
  if (is.data.frame(o)) {
    if (nrow(o) %in% n) {
      return(paste("a data.frame with", nrow(o), "rows"))
    }
    return(NULL)
  }
  if (!is.atomic(o)) {
    return(NULL)
  }
  d <- dim(o)
  if (!is.null(d) && any(d %in% n)) {
    return(paste("dimensions", paste(d, collapse = "x")))
  }
  if (is.null(d) && length(o) %in% n) {
    return(paste("length", length(o)))
  }
  return(NULL)
}

# Each element of `obj` for which `test` gives a string, named by its path.
# The walk goes into each list, each data.frame and each attribute other than
# skipped_attributes, and it does not go into a match.
find_paths <- function(obj, where, test) {
  hit <- test(obj)
  if (!is.null(hit)) {
    return(stats::setNames(hit, where))
  }
  if (!is.list(obj) && !is.atomic(obj)) {
    return(character(0))
  }
  out <- character(0)
  for (a in setdiff(names(attributes(obj)), skipped_attributes)) {
    out <- c(
      out,
      find_paths(
        attr(obj, a, exact = TRUE),
        paste0("attr(", where, ", \"", a, "\")"),
        test
      )
    )
  }
  if (is.list(obj)) {
    for (i in seq_along(obj)) {
      out <- c(out, find_paths(obj[[i]], child_path(obj, i, where), test))
    }
  }
  return(out)
}

# The path of the element `i` of `obj`, when `where` is the path of `obj`.
child_path <- function(obj, i, where) {
  nm <- names(obj)
  if (!is.null(nm) && !is.na(nm[i]) && nzchar(nm[i])) {
    return(paste0(where, "$", nm[i]))
  }
  return(paste0(where, "[[", i, "]]"))
}

is_stacked <- function(x) {
  m <- if (is.list(x)) x[["manifest"]] else NULL
  return(is.list(m) && isTRUE(m[["stacked"]]))
}

rule_manifest_scenario <- function(x) {
  rule <- "manifest_scenario"
  m <- if (is.list(x)) x[["manifest"]] else NULL
  if (!is.list(m)) {
    return(result_row(rule, "manifest is not a list", ""))
  }
  failures <- character(0)
  missing <- setdiff(c("scenario", "sim", "sims"), names(m))
  if (length(missing) > 0) {
    failures <- paste("manifest has no", paste(missing, collapse = ", "))
  }
  if (!"scenario" %in% missing && !is_one_string(m[["scenario"]])) {
    failures <- c(failures, "manifest$scenario is not one string")
  }
  return(result_row(
    rule,
    failures,
    "the manifest names the scenario, the simulation and the simulations"
  ))
}

# The rule manifest_pbn: the elements that save_results() gives as
# manifest_extra agree with the scenario of the manifest.
rule_manifest_pbn <- function(x) {
  rule <- "manifest_pbn"
  m <- if (is.list(x)) x[["manifest"]] else NULL
  if (!is.list(m)) {
    return(result_row(rule, "manifest is not a list", ""))
  }
  # Each element comes from [[, because $ takes a part of a name: m$fake also
  # finds fake_md5.
  real <- identical(m[["scenario"]], "real")
  fake <- m[["fake"]]
  has <- function(name) return(!is.null(m[[name]]))
  problems <- c(
    "fake is not TRUE or FALSE" = !isTRUE(fake) && !isFALSE(fake),
    "run_script_md5 is not one md5" = !is_md5(m[["run_script_md5"]]),
    "a fake scenario needs fake = TRUE" = !real && isFALSE(fake),
    "a fake scenario needs fake_md5, one md5" = !real &&
      !is_md5(m[["fake_md5"]]),
    "a fake scenario has no data_files" = !real && has("data_files"),
    "the scenario \"real\" needs data_files" = real && !has("data_files"),
    "the scenario \"real\" has no fake_md5" = real && has("fake_md5"),
    "failed_fake_checks is not a vector of names of fake scenarios" = real &&
      !is_fake_scenario_names(m[["failed_fake_checks"]])
  )
  return(result_row(
    rule,
    names(problems)[problems],
    "fake, run_script_md5 and the fields of the scenario are there"
  ))
}

# TRUE when `x` is a character vector without attributes of distinct names of
# fake scenarios: lower-case letters, digits and underscores, and not "real".
is_fake_scenario_names <- function(x) {
  if (!is.character(x) || !is.null(attributes(x))) {
    return(FALSE)
  }
  return(all(
    !anyNA(x),
    grepl("^[a-z0-9_]+$", x),
    !"real" %in% x,
    !anyDuplicated(x)
  ))
}

# One md5 as tools::md5sum() writes it.
is_md5 <- function(x) {
  return(is_one_string(x) && grepl("^[0-9a-f]{32}$", x))
}

# A named character vector of md5 values, as `source_md5`.
is_data_md5 <- function(x) {
  nm <- names(x)
  return(
    is.character(x) &&
      !is.null(nm) &&
      !anyNA(nm) &&
      all(nzchar(nm)) &&
      all(grepl("^[0-9a-f]{32}$", x))
  )
}

is_one_string <- function(x) {
  return(is.character(x) && length(x) == 1 && !is.na(x))
}
