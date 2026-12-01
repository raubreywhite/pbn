# The checklists of a project: the files guidelines/*.yml. Each file is one
# reporting guideline in the checklist schema of the methods repository,
# reporting-guidelines/SCHEMA.md. The rule guidelines_valid of the set
# house_2026_11_26 checks each file, and read_guidelines() gives the items of
# all of them.
#
# All list access uses [[ ]], never $. `$` matches a part of a name, so
# y$design gives y$designs when the file has no key design.

# The top-level keys of a checklist file, and the keys of one entry of items.
guideline_keys <- c(
  "id",
  "title",
  "version",
  "source",
  "citation",
  "designs",
  "design",
  "items"
)
guideline_item_keys <- c("item", "section", "topic", "kind", "designs", "text")

# The key of an entry of a project copy, from the set house_2026_11_28: the
# reason why the item does not apply to the project. The checklist schema of
# the methods repository does not have it.
guideline_na_key <- "not_applicable"

# The key of a prose or an author entry of a project copy, from the set
# house_2026_12_02: the location in the manuscript that the authors give.
# The checklist schema of the methods repository does not have it.
guideline_reported_key <- "reported_in"

# The keys of an entry that only a project copy has, named by the first rule
# set that has them. Each key MUST be one string.
guideline_extra_keys <- c(
  not_applicable = "house_2026_11_28",
  reported_in = "house_2026_12_02"
)

# The keys of guideline_extra_keys that the rule set `set` has.
guideline_set_keys <- function(set) {
  has <- vapply(guideline_extra_keys, set_is_from, logical(1), set = set)
  return(names(guideline_extra_keys)[has])
}

# The top-level keys that MAY be missing. A key of these that is there MUST
# have a value.
guideline_optional_keys <- c(
  "version",
  "source",
  "citation",
  "designs",
  "design"
)

# The values of the key kind of an entry.
guideline_kinds <- c("result", "prose", "author")

# The columns of read_guidelines(), in their order.
guideline_columns <- c(
  "id",
  "item",
  "section",
  "topic",
  "kind",
  "text",
  "designs",
  "file",
  "file_md5"
)

# The checklist files of the project in `home`: each file guidelines/<x>.yml
# in the list of files of the rules, as paths relative to `home`, sorted.
# A file in a folder under guidelines/ and a file with another extension,
# such as .yaml, are not checklist files. The key ignore of pbn.yml does not
# remove them.
guideline_files <- function(home) {
  entries <- project_entries(home, ignore = character(0))
  files <- entries[grepl("^guidelines/[^/]+\\.yml$", entries)]
  files <- files[!dir.exists(file.path(home, files))]
  return(sort(files, method = "radix"))
}

# TRUE when `x` is one string that is not NA and not empty.
is_nonempty_string <- function(x) {
  return(is.character(x) && length(x) == 1 && !is.na(x) && nzchar(x))
}

# TRUE when `x` is a YAML sequence of strings with at least one element.
# read_guideline_file() keeps each sequence as an unnamed list, so a scalar
# string, such as designs: cohort, is a character vector and fails, and a
# map is a named list and fails.
is_string_list <- function(x) {
  return(
    is.list(x) &&
      is.null(names(x)) &&
      length(x) > 0 &&
      all(vapply(x, is_nonempty_string, logical(1)))
  )
}

# Reads and checks the checklist file `file` of the project in `home`.
# Returns a list:
# - problems: a character vector, one element per way that the file breaks
#   the schema. Empty for a valid file.
# - items: NULL when there is a problem, else the data.frame of the entries
#   that the key design keeps, with the columns of read_guidelines().
# - id: the key id when it is one string, else NA.
# An entry MAY have each key of `keys`, a subset of the names of
# guideline_extra_keys, and items has a column for each, NA for an entry
# without it.
read_guideline_file <- function(home, file, keys = character(0)) {
  full <- file.path(home, file)
  y <- tryCatch(
    yaml::yaml.load(
      paste(readLines(full, warn = FALSE, encoding = "UTF-8"), collapse = "\n"),
      eval.expr = FALSE,
      handlers = list(seq = function(x) return(x))
    ),
    error = function(e) return(e)
  )
  if (inherits(y, "error")) {
    msg <- gsub("\\s+", " ", conditionMessage(y))
    return(list(
      problems = paste0("it is not valid YAML: ", trimws(msg)),
      items = NULL,
      id = NA_character_
    ))
  }
  if (!is.list(y) || is.null(names(y))) {
    return(list(
      problems = "it is not a YAML map with the keys id, title and items",
      items = NULL,
      id = NA_character_
    ))
  }
  problems <- guideline_top_problems(y)
  entries <- guideline_entries(y, keys)
  problems <- c(problems, entries$problems)
  id <- if (is_nonempty_string(y[["id"]])) y[["id"]] else NA_character_
  if (length(problems) > 0) {
    return(list(problems = problems, items = NULL, id = id))
  }
  items <- entries$items
  items$id <- rep(id, nrow(items))
  items$file <- rep(file, nrow(items))
  items$file_md5 <- rep(unname(tools::md5sum(full)), nrow(items))
  return(list(
    problems = character(0),
    items = items[, guideline_columns_of(keys)],
    id = id
  ))
}

# The problems of the top-level keys of the parsed checklist file `y`.
guideline_top_problems <- function(y) {
  return(c(
    guideline_key_problems(y),
    guideline_optional_problems(y),
    guideline_design_problems(y),
    guideline_items_problems(y)
  ))
}

# The problems of the keys of the parsed checklist file `y`: a key outside
# the schema, a missing id or title, and an id with another character than
# a-z, 0-9 and -.
guideline_key_problems <- function(y) {
  out <- character(0)
  unknown <- setdiff(names(y), guideline_keys)
  if (length(unknown) > 0) {
    out <- c(out, paste0("the key ", unknown, " is not a key of the schema"))
  }
  for (key in c("id", "title")) {
    if (!is_nonempty_string(y[[key]])) {
      out <- c(out, paste0("the key ", key, " is missing or not one string"))
    }
  }
  if (is_nonempty_string(y[["id"]]) && !grepl("^[a-z0-9-]+$", y[["id"]])) {
    out <- c(
      out,
      paste0("the id ", y[["id"]], " has a character other than a-z, 0-9 and -")
    )
  }
  return(out)
}

# The problems of the optional keys of the parsed checklist file `y`: a key
# that is present but empty, and a version, source or citation that is not
# one string.
guideline_optional_problems <- function(y) {
  out <- character(0)
  # A key with no value, such as "version:" or "citation: ~", is NULL in
  # `y` but is in names(y). It fails, and is not treated as a missing key.
  empty <- names(y)[vapply(y, is.null, logical(1))]
  for (key in intersect(guideline_optional_keys, empty)) {
    out <- c(out, paste0("the key ", key, " is present but empty"))
  }
  for (key in c("version", "source", "citation")) {
    if (!is.null(y[[key]]) && !is_nonempty_string(y[[key]])) {
      out <- c(out, paste0("the key ", key, " is not one string"))
    }
  }
  return(out)
}

# The problems of the keys designs and design of the parsed checklist file
# `y`.
guideline_design_problems <- function(y) {
  out <- character(0)
  designs <- y[["designs"]]
  if (!is.null(designs) && !is_string_list(designs)) {
    out <- c(out, "the key designs is not a list of strings")
  }
  design <- y[["design"]]
  if (
    !is.null(design) &&
      !(is_nonempty_string(design) &&
        is_string_list(designs) &&
        design %in% unlist(designs))
  ) {
    out <- c(out, "the key design is not one of the key designs")
  }
  return(out)
}

# The problem of the key items of the parsed checklist file `y`, or nothing.
guideline_items_problems <- function(y) {
  items <- y[["items"]]
  if (!is.list(items) || length(items) == 0) {
    return("the key items is missing or empty")
  }
  if (!is.null(names(items))) {
    return("the key items is not a YAML sequence of entries")
  }
  return(character(0))
}

# The entries of the key items of the parsed checklist file `y` that the key
# design keeps, and the problems of all entries. An entry without the key
# designs belongs to each design of the file. The key design keeps the
# entries of that design. Returns list(problems, items). `keys` is that of
# read_guideline_file().
guideline_entries <- function(y, keys = character(0)) {
  entries <- y[["items"]]
  if (!is.list(entries) || !is.null(names(entries))) {
    return(list(problems = character(0), items = NULL))
  }
  all_designs <- if (is_string_list(y[["designs"]])) {
    unlist(y[["designs"]])
  } else {
    character(0)
  }
  design <- if (is_nonempty_string(y[["design"]])) y[["design"]] else NULL
  problems <- character(0)
  rows <- list()
  for (i in seq_along(entries)) {
    e <- entries[[i]]
    found <- guideline_entry_problems(e, all_designs, keys)
    problems <- c(
      problems,
      paste0(guideline_entry_label(e, i), ": ", found, recycle0 = TRUE)
    )
    if (length(found) == 0) {
      rows[[length(rows) + 1]] <- guideline_entry_row(
        e,
        all_designs,
        design,
        keys
      )
    }
  }
  items <- guideline_entry_rows(rows, keys)
  return(list(
    problems = c(problems, guideline_duplicates(items)),
    items = items
  ))
}

# The label of the entry `e`, number `i` of items, in a problem: "item
# <item>" when it has an item id, and else "entry <i>".
guideline_entry_label <- function(e, i) {
  if (is.list(e) && is_nonempty_string(e[["item"]])) {
    return(paste0("item ", e[["item"]]))
  }
  return(paste0("entry ", i))
}

# The row of items of the valid entry `e`, or NULL when the key design
# `design` of the file, NULL for none, leaves it out. `all_designs` holds
# the key designs of the file, and an entry without designs has them all.
# The row has a column for each key of `keys`.
guideline_entry_row <- function(e, all_designs, design, keys = character(0)) {
  d <- if (is.null(e[["designs"]])) all_designs else unlist(e[["designs"]])
  if (!is.null(design) && !design %in% d) {
    return(NULL)
  }
  row <- data.frame(
    item = e[["item"]],
    section = e[["section"]],
    topic = e[["topic"]],
    kind = e[["kind"]],
    text = e[["text"]],
    designs = if (is.null(design)) paste(d, collapse = ", ") else design
  )
  for (key in keys) {
    row[[key]] <- if (is.null(e[[key]])) NA_character_ else e[[key]]
  }
  return(row)
}

# The rows `rows` of guideline_entry_row() as one data.frame, with the
# columns of an empty one when there is no row. `keys` is that of
# read_guideline_file().
guideline_entry_rows <- function(rows, keys = character(0)) {
  if (length(rows) == 0) {
    return(empty_guidelines(keys)[, c(
      "item",
      "section",
      "topic",
      "kind",
      "text",
      "designs",
      keys
    )])
  }
  return(do.call(rbind, rows))
}

# The problems of the entry `e` of items. `all_designs` holds the key designs
# of the file. `keys` is that of read_guideline_file().
guideline_entry_problems <- function(e, all_designs, keys = character(0)) {
  if (!is.list(e) || is.null(names(e))) {
    return("it is not a YAML map")
  }
  return(c(
    guideline_entry_key_problems(e, keys),
    guideline_entry_design_problems(e, all_designs)
  ))
}

# The problems of the keys of the entry `e`, a YAML map: a key outside the
# keys of an item, a missing key, and an unknown kind. Each key of `keys` is
# a key of an item too, see guideline_extra_problems().
guideline_entry_key_problems <- function(e, keys = character(0)) {
  out <- character(0)
  unknown <- setdiff(names(e), c(guideline_item_keys, keys))
  if (length(unknown) > 0) {
    out <- c(out, paste0("the key ", unknown, " is not a key of an item"))
  }
  for (key in c("item", "section", "topic", "kind", "text")) {
    if (!is_nonempty_string(e[[key]])) {
      out <- c(out, paste0("the key ", key, " is missing or not one string"))
    }
  }
  if (is_nonempty_string(e[["kind"]]) && !e[["kind"]] %in% guideline_kinds) {
    out <- c(
      out,
      paste0("the kind ", e[["kind"]], " is not result, prose or author")
    )
  }
  return(c(out, guideline_extra_problems(e, keys)))
}

# The problems of the keys `keys` of the entry `e`, a YAML map: a key that
# is there and is not one string. The key reported_in fails on a result
# entry, whose location comes from its blocks, and on an entry with the key
# not_applicable too.
guideline_extra_problems <- function(e, keys) {
  there <- intersect(keys, names(e))
  bad <- there[!vapply(e[there], is_nonempty_string, logical(1))]
  out <- paste0("the key ", bad, " is not one string", recycle0 = TRUE)
  if (!guideline_reported_key %in% there) {
    return(out)
  }
  if (identical(e[["kind"]], "result")) {
    out <- c(
      out,
      "it has the key reported_in, and the location of a result item comes from its blocks"
    )
  }
  if (guideline_na_key %in% names(e)) {
    out <- c(out, "it has both the keys not_applicable and reported_in")
  }
  return(out)
}

# The problems of the key designs of the entry `e`, a YAML map.
# `all_designs` holds the key designs of the file.
guideline_entry_design_problems <- function(e, all_designs) {
  out <- character(0)
  if ("designs" %in% names(e) && is.null(e[["designs"]])) {
    out <- c(out, "the key designs is present but empty")
  }
  d <- e[["designs"]]
  if (!is.null(d)) {
    if (length(all_designs) == 0) {
      out <- c(out, "it has the key designs, and the file has none")
    } else if (!is_string_list(d)) {
      out <- c(out, "the key designs is not a list of strings")
    } else if (!all(unlist(d) %in% all_designs)) {
      out <- c(out, "the key designs holds a value that the file does not")
    }
  }
  return(out)
}

# The problems of the item ids in `items`: an item id that comes twice for
# one design. A file without designs has one design.
guideline_duplicates <- function(items) {
  if (nrow(items) == 0) {
    return(character(0))
  }
  designs <- strsplit(items$designs, ", ", fixed = TRUE)
  designs[lengths(designs) == 0] <- ""
  item <- rep(items$item, lengths(designs))
  design <- unlist(designs)
  twice <- duplicated(paste(item, design, sep = "\r"))
  item <- item[twice]
  design <- design[twice]
  keep <- !duplicated(paste(item, design, sep = "\r"))
  return(paste0(
    "item ",
    item[keep],
    ": the item id comes more than once",
    ifelse(nzchar(design[keep]), paste0(" for the design ", design[keep]), ""),
    recycle0 = TRUE
  ))
}

# The columns of read_guidelines(), and a column for each key of `keys`.
guideline_columns_of <- function(keys = character(0)) {
  return(c(guideline_columns, keys))
}

# A data.frame with the columns of read_guidelines() and no row. `keys` is
# that of read_guideline_file().
empty_guidelines <- function(keys = character(0)) {
  columns <- guideline_columns_of(keys)
  out <- as.data.frame(
    stats::setNames(rep(list(character(0)), length(columns)), columns)
  )
  return(out)
}

# Reads each checklist file guidelines/<x>.yml of the project in `home`, and
# checks it. Returns a list with one element per file, named by the file, as
# read_guideline_file() gives it. A second file with the id of a file before
# it, in sorted order, gets a problem. `keys` is that of
# read_guideline_file().
check_guidelines <- function(home, keys = character(0)) {
  files <- guideline_files(home)
  out <- stats::setNames(
    lapply(files, read_guideline_file, home = home, keys = keys),
    files
  )
  ids <- vapply(out, function(x) return(x[["id"]]), character(1))
  for (i in seq_along(out)) {
    first <- match(ids[i], ids)
    if (!is.na(ids[i]) && first < i) {
      out[[i]][["problems"]] <- c(
        out[[i]][["problems"]],
        paste0("the id ", ids[i], " is also the id of ", files[first])
      )
      out[[i]][["items"]] <- NULL
    }
  }
  return(out)
}

# The items of the checklists of the project in `home`, for the rules and the
# manuscript code of pbn. `home` is the top folder of the project.
#
# Reads each file guidelines/<x>.yml of guideline_files(), and keeps the
# entries of its key design. Stops with an error that names each file that
# breaks the schema, with its first problem, because a result from a broken
# file is not a checklist. The rule guidelines_valid gives each problem.
#
# Returns one data.frame, a row per entry that the key design keeps, in the
# order of the files and of their entries. Every column is character:
# - id: the key id of the file.
# - item, section, topic, kind and text: the keys of the entry.
# - designs: the designs of the entry, joined by ", ". These are its key
#   designs, or the key designs of the file for an entry without it. A file
#   with the key design gives that design. A file without designs gives "".
# - file: the path of the file, such as guidelines/strobe.yml.
# - file_md5: the md5 of the bytes of the file.
# - one column for each key of `keys`, a subset of the names of
#   guideline_extra_keys: the value of that key of the entry, or NA. A key
#   that is not in `keys` fails, as in the sets before the set that adds it.
# With no checklist file, the data.frame has these columns and no row.
read_guidelines <- function(home, keys = character(0)) {
  checked <- check_guidelines(home, keys)
  bad <- Filter(function(x) return(length(x[["problems"]]) > 0), checked)
  if (length(bad) > 0) {
    first <- vapply(bad, function(x) return(x[["problems"]][1]), character(1))
    stop(
      "These checklist files break the schema of ?check_project:\n",
      paste0("- ", names(bad), ": ", first, collapse = "\n"),
      call. = FALSE
    )
  }
  items <- lapply(checked, function(x) return(x[["items"]]))
  out <- do.call(rbind, c(list(empty_guidelines(keys)), unname(items)))
  rownames(out) <- NULL
  return(out)
}

# The number of problems that one finding of guidelines_valid names. The
# detail counts the rest.
guideline_problems_shown <- 3

# The rule guidelines_valid: each file guidelines/<x>.yml of
# guideline_files() follows the checklist schema. One FAIL per file that
# breaks it. From the set house_2026_11_28 of `set`, an entry MAY have the
# key not_applicable, and from the set house_2026_12_02 the key reported_in,
# see guideline_extra_keys.
rule_guidelines_valid <- function(path, set = "house_2026_11_26") {
  checked <- check_guidelines(path, guideline_set_keys(set))
  bad <- Filter(function(x) return(length(x[["problems"]]) > 0), checked)
  detail <- vapply(
    names(bad),
    function(f) {
      p <- bad[[f]][["problems"]]
      shown <- utils::head(p, guideline_problems_shown)
      rest <- length(p) - length(shown)
      return(paste0(
        f,
        ": ",
        paste(shown, collapse = "; "),
        if (rest > 0) paste0("; and ", rest, " more")
      ))
    },
    character(1),
    USE.NAMES = FALSE
  )
  return(project_row("guidelines_valid", "FAIL", names(bad), detail))
}

# The rule guidelines_covered: each result item of the valid checklist
# files has a block, and each tag of a block names an item. The blocks are
# those of vNN_functions/blocks.R of the newest functions folder, the
# version that the manuscript reads, and their tags are the literal items of
# each pbn::block(), read without running code. Older versions are frozen or
# out of date, so their tags give no finding. A broken checklist file gives
# no finding here, because guidelines_valid fails it, and a tag of its id
# gives none either. Returns one WARN per result item without a block, with
# the path of its checklist file, and one WARN per tag with no item, with
# the path of the blocks.R.
#
# From the set house_2026_11_28 of `set`, a result item with the key
# not_applicable needs no block. A tag of an item with that key gives one
# WARN, with the path of the blocks.R.
rule_guidelines_covered <- function(path, set = "house_2026_11_26") {
  keys <- guideline_set_keys(set)
  checked <- check_guidelines(path, keys)
  ok <- vapply(
    checked,
    function(x) return(length(x[["problems"]]) == 0),
    logical(1)
  )
  items <- do.call(
    rbind,
    c(
      list(empty_guidelines(keys)),
      unname(lapply(checked[ok], function(x) return(x[["items"]])))
    )
  )
  broken <- vapply(checked[!ok], function(x) return(x[["id"]]), character(1))
  tags <- covered_tags(path)
  known <- paste0(items$id, ":", items$item, recycle0 = TRUE)
  where <- if (is.na(tags$file)) "vNN_functions/blocks.R" else tags$file
  skipped <- not_applicable_tags(items, tags, where)
  items <- items[!known %in% skipped$tags, , drop = FALSE]
  result <- items[items$kind == "result", , drop = FALSE]
  result_tags <- paste0(result$id, ":", result$item, recycle0 = TRUE)
  result <- result[!duplicated(result_tags), , drop = FALSE]
  bare <- result[
    !paste0(result$id, ":", result$item, recycle0 = TRUE) %in% tags$tag,
    ,
    drop = FALSE
  ]
  rows <- project_row(
    "guidelines_covered",
    "WARN",
    bare$file,
    paste0(
      bare$file,
      ": no block of ",
      where,
      " names the result item ",
      bare$id,
      ":",
      bare$item,
      " in its items",
      recycle0 = TRUE
    )
  )
  unknown <- !tags$tag %in% known & !sub(":.*$", "", tags$tag) %in% broken
  extra <- project_row(
    "guidelines_covered",
    "WARN",
    rep(where, sum(unknown)),
    paste0(
      where,
      ": the block \"",
      tags$block[unknown],
      "\" names ",
      tags$tag[unknown],
      ", and no file guidelines/*.yml has that item",
      recycle0 = TRUE
    )
  )
  return(rbind(rows, extra, skipped$rows))
}

# The tags "<id>:<item>" of the items `items` of guidelines_covered with the
# key not_applicable, and one WARN of guidelines_covered for each tag of the
# blocks `tags` of covered_tags() that names such an item. `where` is the
# path of the blocks.R. Items without the column not_applicable give none.
not_applicable_tags <- function(items, tags, where) {
  na <- if (is.null(items[[guideline_na_key]])) {
    rep(FALSE, nrow(items))
  } else {
    !is.na(items[[guideline_na_key]])
  }
  skip <- unique(paste0(items$id[na], ":", items$item[na], recycle0 = TRUE))
  hit <- tags$tag %in% skip
  rows <- project_row(
    "guidelines_covered",
    "WARN",
    rep(where, sum(hit)),
    paste0(
      where,
      ": the block \"",
      tags$block[hit],
      "\" names ",
      tags$tag[hit],
      ", which is tagged but marked not applicable in guidelines/*.yml",
      recycle0 = TRUE
    )
  )
  return(list(tags = skip, rows = rows))
}

# The tags of the blocks of the newest functions folder of the project in
# `path`: `file`, its blocks.R relative to `path`, or NA when there is no
# functions folder; `tag` and `block`, each tag of the literal items of a
# pbn::block() and the name of that block. A blocks.R that is missing or
# that blocks_list fails for its list gives no tag.
covered_tags <- function(path) {
  folders <- sort(functions_folders(path), method = "radix")
  out <- list(file = NA_character_, tag = character(0), block = character(0))
  if (length(folders) == 0) {
    return(out)
  }
  out$file <- paste0(folders[length(folders)], "/blocks.R")
  elements <- blocks_elements_of_file(file.path(path, out$file))
  for (name in names(elements)) {
    tags <- elements[[name]]$items
    out$tag <- c(out$tag, tags)
    out$block <- c(out$block, rep(name, length(tags)))
  }
  return(out)
}
