# The check of each analysis kind: the probe of save_results(), which records the kinds
# whose numbers an assertion needs, and the rule estimates_checked, which reads the record.

# The name of the record in the manifest of results.qs2 of a fake scenario: a named
# character vector with one element for each kind without control = TRUE. The values:
# - `checked`: an assertion failed after the change of the numbers of the kind.
# - `not_checked`: each assertion passed after that change.
# - `no_number`: the kind holds no number that the probe can change.
# - `not_run`: an assertion failed before the probe, so the probe did not run.
probe_record <- "estimates_checked"

# Adds the record of the scenario `scenario` to its results.qs2. `fn` is its expect_
# function, `passed` tells whether each assertion passed, and `seed` is the state of the
# random numbers before these assertions. Only the record changes: the run date and each
# result stay.
record_probe <- function(fn, scenario, passed, info, seed) {
  file <- file.path(scenario_dir(state, scenario), "results.qs2")
  x <- qs2::qs_read(file)
  kinds <- info$kinds$analysis[!info$kinds$control]
  record <- rep("not_run", length(kinds))
  if (passed) {
    results <- merge_gitexclude(x, file)
    # pbn adds these columns. They name a row, and hold no estimate.
    labels <- lapply(info$dims[kinds], c, if (is_stacked(x)) "sim")
    record <- probe_kinds(fn, scenario, results, kinds, labels, seed)
  }
  x$manifest[[probe_record]] <- stats::setNames(record, kinds)
  tmp <- tempfile("results_", tmpdir = dirname(file), fileext = ".qs2.tmp")
  on.exit(unlink(tmp), add = TRUE)
  qs2::qs_save(x, tmp)
  if (!rename_file(tmp, file)) {
    stop("pbn could not write ", file, call. = FALSE)
  }
  return(invisible(NULL))
}

# The value of probe_record for each of `kinds`, without names. It changes the numbers of
# one kind of `results` at a time, and calls `fn` again. `labels` holds, for each kind,
# the columns that stay.
probe_kinds <- function(fn, scenario, results, kinds, labels, seed) {
  now <- random_state()
  on.exit(set_random_state(now), add = TRUE)
  is_red <- function(x) {
    set_random_state(seed)
    rows <- NULL
    with_copied_objects(
      state$env,
      with_copied_objects(
        state$assertions,
        quietly(rows <- assertion_rows(fn, scenario, data.table::copy(x)))
      )
    )
    return(!all(rows$pass %in% TRUE))
  }
  out <- vapply(
    seq_along(kinds),
    function(i) {
      changed <- change_numbers(results[[kinds[i]]], labels[[i]])
      if (identical(changed, results[[kinds[i]]])) {
        return("no_number")
      }
      results[kinds[i]] <- list(changed)
      return(if (is_red(results)) "checked" else "not_checked")
    },
    character(1)
  )
  # A function that fails on its second call, whatever the results, checks nothing. This
  # call is the last one, so a file that `fn` writes holds the values of the run.
  if (is_red(results)) {
    out[out == "checked"] <- "not_checked"
  }
  return(out)
}

# `x` with its numbers times 1.5, plus 1, at each depth of a list. The columns `labels` of
# a data.frame, a factor, a date and a text stay. With `fractions` TRUE, a column or a
# vector of whole numbers stays too: it can be a year or the number of a group, and a check
# of it is no check of an estimate. An integer stays an integer, so a check of the type
# passes.
change_numbers <- function(
  x,
  labels = character(0),
  fractions = has_fraction(x, labels)
) {
  if (is_plain_list(x)) {
    return(change_list(x, labels, fractions))
  }
  if (is_table_matrix(x)) {
    # Each value of a column that changes. The other values and the attributes stay.
    at <- rep(!fractions | matrix_fractions(x), each = nrow(x))
    x[at] <- change_vector(as.vector(unclass(x))[at])
    return(x)
  }
  if (!is.numeric(x) || (fractions && !has_fraction(x))) {
    return(x)
  }
  return(change_vector(x))
}

# The value of change_numbers() for the list or the data.frame `x`.
change_list <- function(x, labels, fractions) {
  parts <- lapply(seq_along(x), function(i) return(.subset2(x, i)))
  change <- changing_parts(x, labels)
  out <- parts
  out[change] <- lapply(parts[change], change_numbers, labels, fractions)
  if (identical(out, parts)) {
    return(x)
  }
  attributes(out) <- attributes(x)
  return(if (data.table::is.data.table(x)) table_again(out) else out)
}

# TRUE for a list or a data.frame. A POSIXlt is a date.
is_plain_list <- function(x) {
  return(is.list(x) && !inherits(x, "POSIXlt"))
}

# The places in the list `x` that MAY change: each one outside the columns `labels` of a
# data.frame.
changing_parts <- function(x, labels) {
  return(which(!(is.data.frame(x) & names_of(x) %in% labels)))
}

# TRUE for a numeric matrix with names of its columns. It counts as a table.
is_table_matrix <- function(x) {
  return(is.numeric(x) && length(dim(x)) == 2 && !is.null(colnames(x)))
}

# Whether each column of the matrix `x` holds a finite number that is not whole.
matrix_fractions <- function(x) {
  x <- unclass(x)
  return(vapply(
    seq_len(ncol(x)),
    function(j) return(has_fraction(as.vector(x[, j]))),
    logical(1)
  ))
}

# The numeric vector, matrix or array `x` with each finite number times 1.5, plus 1, in the
# type and with the attributes of `x`.
change_vector <- function(x) {
  old <- as.vector(unclass(x))
  new <- old * 1.5 + 1
  if (is.integer(old)) {
    new <- round(new)
    large <- !is.na(new) & abs(new) > .Machine$integer.max
    new[large] <- old[large] - sign(old[large])
  }
  # -2 is the one number that the change leaves as it is.
  same <- is.finite(old) & new == old
  new[same] <- old[same] + 1
  storage.mode(new) <- typeof(old)
  attributes(new) <- attributes(x)
  return(new)
}

# TRUE when `x` holds a finite number that is not whole, at any depth of a list, outside
# the columns `labels` of a data.frame.
has_fraction <- function(x, labels = character(0)) {
  if (is_plain_list(x)) {
    return(any(vapply(
      changing_parts(x, labels),
      function(i) return(has_fraction(.subset2(x, i), labels)),
      logical(1)
    )))
  }
  if (!is.numeric(x)) {
    return(FALSE)
  }
  value <- as.vector(unclass(x))
  return(any(is.finite(value) & value != round(value)))
}

# The names of the list `x`, with "" for each element of a list without names.
names_of <- function(x) {
  return(if (is.null(names(x))) rep("", length(x)) else names(x))
}

# The data.table `x`, whose columns changed, with a valid key and no index.
table_again <- function(x) {
  key <- attr(x, "sorted", exact = TRUE)
  attr(x, "sorted") <- NULL
  attr(x, "index") <- NULL
  # setkeyv() sorts each column in place, and a column that stays is also in the original.
  x <- data.table::copy(x)
  if (!is.null(key)) {
    data.table::setkeyv(x, key)
  }
  return(x)
}

# Runs `code` while each object of checked_names() of `env` is a copy, and then puts the
# objects back. So a change of CFG in place, or a new object, does not stay.
with_copied_objects <- function(env, code) {
  names <- as.character(checked_names(env))
  names <- names[!vapply(names, bindingIsLocked, logical(1), env = env)]
  kept <- mget(names, envir = env)
  there <- ls(env, all.names = TRUE)
  on.exit(
    {
      rm(
        list = setdiff(ls(env, all.names = TRUE), c(there, ".Random.seed")),
        envir = env
      )
      list2env(kept, envir = env)
    },
    add = TRUE
  )
  list2env(lapply(kept, data.table::copy), envir = env)
  force(code)
  return(invisible(NULL))
}

# Runs `code` without its output, messages and warnings, because each can hold a changed
# number.
quietly <- function(code) {
  null <- file(nullfile(), open = "w")
  before <- sink.number(type = "message")
  sink(null, type = "message")
  on.exit(
    {
      sink(getConnection(before), type = "message")
      close(null)
    },
    add = TRUE
  )
  utils::capture.output(suppressWarnings(suppressMessages(force(code))))
  return(invisible(NULL))
}

# The state of the random numbers of this R session, or NULL before the first draw.
random_state <- function() {
  return(get0(".Random.seed", envir = globalenv(), inherits = FALSE))
}

# Sets the state of the random numbers to `seed`, a value of random_state().
set_random_state <- function(seed) {
  if (!is.null(seed)) {
    list2env(list(.Random.seed = seed), envir = globalenv())
  } else if (!is.null(random_state())) {
    rm(list = ".Random.seed", envir = globalenv())
  }
  return(invisible(NULL))
}

# The rule estimates_checked, on the records of the fake scenarios of the newest version.
# One scenario that checks a kind is enough. `without_check` holds the written reasons,
# named by the kind.
rule_estimates_checked <- function(path, files, without_check = list()) {
  rule <- "estimates_checked"
  version <- files$newest
  every <- if (length(version) == 1) scenario_manifests(path, version)
  # The names of the kinds are in real results and in those of an older pbn too.
  known <- unlist(lapply(every, function(m) return(m[["analyses"]]$analysis)))
  unknown <- if (length(every) > 0) setdiff(names(without_check), known)
  wrong <- project_row(
    rule,
    "FAIL",
    rep("", length(unknown)),
    paste0(
      "without_check of ",
      rules_file,
      " names ",
      unknown,
      ", which is no analysis kind of the newest version",
      recycle0 = TRUE
    )
  )
  # The scenario real counts by its manifest, so fake/ of a one-file version is no fake
  # scenario.
  found <- Filter(
    function(m) return(!identical(m[["scenario"]], "real")),
    every
  )
  if (length(found) == 0) {
    none <- "there are no results of a fake scenario"
    return(rbind(wrong, project_row(rule, "SKIP", "", none)))
  }
  records <- lapply(found, valid_record)
  kinds <- unique(unlist(lapply(records, names)))
  open <- setdiff(kinds, names(without_check))
  open <- open[
    !vapply(
      open,
      function(k) return("checked" %in% kind_states(records, k)),
      logical(1)
    )
  ]
  return(rbind(wrong, open_kinds_rows(rule, records, open)))
}

# The record of the manifest `manifest`, or NULL without a named character vector.
valid_record <- function(manifest) {
  record <- manifest[[probe_record]]
  return(if (is.character(record) && !is.null(names(record))) record)
}

# The state of the kind `kind` in each of `records`. A record without it gives nothing.
kind_states <- function(records, kind) {
  states <- lapply(records, function(r) return(unname(r[names(r) %in% kind])))
  return(as.character(unlist(states)))
}

# The rows of estimates_checked on the kinds `open`, which no record has as checked and
# which have no written reason. A scenario without a record gives SKIP, also when `open` is
# empty: its results can hold a kind that no record names. A scenario whose probe did not
# run can hold the check of an open kind, so it gives SKIP too.
open_kinds_rows <- function(rule, records, open) {
  old <- names(records)[vapply(records, is.null, logical(1))]
  if (length(old) > 0) {
    return(project_row(
      rule,
      "SKIP",
      "",
      paste0(
        "the results of ",
        paste(old, collapse = ", "),
        " do not record which kinds have a check: run the analysis again"
      )
    ))
  }
  red <- names(records)[vapply(
    records,
    function(r) return("not_run" %in% r),
    logical(1)
  )]
  if (length(open) > 0 && length(red) > 0) {
    return(project_row(
      rule,
      "SKIP",
      "",
      paste0(
        "an assertion of ",
        paste(red, collapse = ", "),
        " failed, so pbn did not test its assertions: correct the analysis, and ",
        "run it again"
      )
    ))
  }
  why <- vapply(
    open,
    function(k) {
      if (all(kind_states(records, k) == "no_number")) {
        return(
          "it holds no number that pbn can change, so no assertion checks one"
        )
      }
      return(paste(
        "each assertion still passes after a change of its numbers, or of its",
        "columns with decimals when it has one"
      ))
    },
    character(1)
  )
  return(project_row(
    rule,
    "FAIL",
    rep("", length(open)),
    paste0("the analysis kind ", open, ": ", why, recycle0 = TRUE)
  ))
}

# The manifest of the results of each scenario folder of the version `version`, by name. For
# imported real blocks without results, it is what their stamp records of the manifest.
scenario_manifests <- function(path, version) {
  folders <- scenario_folders(path, version)
  out <- lapply(folders, function(s) {
    return(case_record(
      path,
      list(
        version = version,
        scenario = s,
        imported = is_imported(path, version, s)
      )
    ))
  })
  names(out) <- folders
  return(Filter(is.list, out))
}

# The check of the parameter without_check for checkit::rule(): a map from a kind to a
# reason that is not empty.
check_without_check <- function(entry, name, config) {
  value <- entry[["without_check"]]
  where <- paste0(config, ": rules: ", name, ": without_check")
  nm <- names(value)
  if (
    !is.list(value) || (length(value) > 0 && (is.null(nm) || !all(nzchar(nm))))
  ) {
    stop(
      where,
      " MUST be a map from an analysis kind to a reason, such as ",
      "{table1: \"it describes the cohort, and holds no estimate\"}.",
      call. = FALSE
    )
  }
  ok <- vapply(
    value,
    function(x) return(is_one_string(x) && nzchar(trimws(x))),
    logical(1)
  )
  if (!all(ok)) {
    stop(
      where,
      ": the reason of ",
      nm[!ok][1],
      " is empty or no text. Write why no assertion checks this kind.",
      call. = FALSE
    )
  }
  return(entry)
}
