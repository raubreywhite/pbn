# The value of a data function: a cohort turned into its data, and the disk
# cache of add_data(cache = TRUE).
#
# The functions of the first part run where the data runs, also on a PSOCK
# worker without pbn. data_wrapper_env() copies them into the environment of
# the wrapper, and sets their environment to it. They call base R, qs2, tools,
# utils and data.table only, each with `::`.

# The functions that data_wrapper_env() copies into the environment of each
# data wrapper.
worker_functions <- c(
  "data_value",
  "data_compute",
  "timed_compute",
  "log_data",
  "cohort_value",
  "cohort_lineage",
  "cohort_leaf",
  "cohort_exclusions",
  "cache_value",
  "cache_parts",
  "cache_md5",
  "cache_reason",
  "changed_parts",
  "part_change",
  "raw_data_change",
  "fingerprint_keys",
  "and_list",
  "differing_names",
  "cache_read",
  "cache_save",
  "cache_line",
  "loaded_versions",
  "changed_packages",
  "set_value_attr",
  "run_steps",
  "call_step",
  "check_clean_rows",
  "check_cohort_rows",
  "keep_cohort_table"
)

# The environment of a data wrapper: that of wrapper_env(), with the
# functions of worker_functions, .pbn_cache, the cache context, and
# .pbn_plan, the key of the plan in the registry, or NULL without a cache.
# run_plan() sets .pbn_cache for a data function with cache = TRUE, and sets
# it back to NULL after the run. For the steps form, `steps` holds the steps
# that add_data() got, and the environment holds each step after raw as
# .pbn_<step>, NULL when it was not given, and .pbn_step_args. `log` is the
# log of the timings of the plan, or NULL. .pbn_clock holds the timings and
# the cache line of the current call of the data.
data_wrapper_env <- function(fn, plan_key = NULL, steps = NULL, log = NULL) {
  e <- wrapper_env(fn, log)
  assign(".pbn_clock", new.env(parent = emptyenv()), envir = e)
  assign(".pbn_cache", NULL, envir = e)
  assign(".pbn_plan", plan_key, envir = e)
  for (s in setdiff(step_names, "raw")) {
    assign(paste0(".pbn_", s), steps[[s]], envir = e)
  }
  assign(".pbn_step_args", step_args(steps), envir = e)
  for (nm in worker_functions) {
    f <- get(nm, mode = "function")
    environment(f) <- e
    assign(nm, f, envir = e)
  }
  return(e)
}

# The value that the analyses get as data[[name]]. compute() sets the seed
# and calls the data function. `where` is list(scenario, sim), or NULL for a
# data function without both. `ctx` is NULL, or the cache context. `plan` is
# NULL without a cache, or the key of the plan. Outside run_plan(), for
# example in p$get_data() by hand, `ctx` is NULL, and pbn builds it from the
# state of the project at the time of the call. That happens in the main
# session only, where pbn is loaded.
# While run_plan() runs, it adds one record of the timings to the log of the
# plan, also when the data fails.
data_value <- function(compute, name, where, ctx, plan = NULL) {
  if (is.null(ctx) && !is.null(plan)) {
    ctx <- get("hand_cache_context", envir = asNamespace("pbn"))(plan, name)
  }
  if (!.pbn_catch || !is.environment(.pbn_log)) {
    return(data_compute(compute, name, where, ctx))
  }
  for (field in c("steps", "line", "reused")) {
    assign(field, NULL, envir = .pbn_clock)
  }
  start <- proc.time()[["elapsed"]]
  done <- FALSE
  on.exit(log_data(name, where, done, start), add = TRUE)
  value <- data_compute(compute, name, where, ctx)
  done <- TRUE
  return(value)
}

# The value of the data: from the cache with a context `ctx`, and from
# compute() otherwise.
data_compute <- function(compute, name, where, ctx) {
  if (is.null(ctx)) {
    return(cohort_value(timed_compute(compute), name))
  }
  return(cache_value(compute, name, where, ctx))
}

# compute(), with its elapsed time as the one step `fn` in .pbn_clock. For
# the steps form, run_steps() records the time of each step instead.
timed_compute <- function(compute) {
  start <- proc.time()[["elapsed"]]
  value <- compute()
  if (is.null(.pbn_clock[["steps"]])) {
    assign(
      "steps",
      c(fn = proc.time()[["elapsed"]] - start),
      envir = .pbn_clock
    )
  }
  return(value)
}

# Adds the record of one call of the data `name` to the log of the plan: the
# scenario and simulation, the seconds of each step, the elapsed seconds of
# the whole call since `start`, whether the data came from the cache, the
# cache line, and whether the call failed (`done` is FALSE). `pid` names the
# R session, so that the analysis that counts the rows takes the records of
# its own session only, see take_records().
log_data <- function(name, where, done, start) {
  record <- list(
    pid = Sys.getpid(),
    data = name,
    scenario = if (is.null(where)) NA_character_ else where[["scenario"]],
    sim = if (is.null(where)) NA_integer_ else as.integer(where[["sim"]]),
    steps = .pbn_clock[["steps"]],
    seconds = proc.time()[["elapsed"]] - start,
    at = as.numeric(Sys.time()),
    reused = isTRUE(.pbn_clock[["reused"]]),
    line = if (is.null(.pbn_clock[["line"]])) {
      NA_character_
    } else {
      .pbn_clock[["line"]]
    },
    failed = !done
  )
  assign("pending", c(.pbn_log[["pending"]], list(record)), envir = .pbn_log)
  return(invisible(NULL))
}

# `x`, or for a cohort::CohortPipeline the data.table of its one cohort
# without a child. The value carries the exclusion table in the attribute
# pbn_exclusions, and the number of rows given to the pipeline in the
# attribute pbn_n_before. A value of keep_exclusions() carries both already:
# its table gets the name of the data.
cohort_value <- function(x, name) {
  if (!inherits(x, "CohortPipeline")) {
    table <- attr(x, "pbn_exclusions", exact = TRUE)
    if (is.data.frame(table)) {
      table$data <- rep(name, nrow(table))
      x <- set_value_attr(x, "pbn_exclusions", table)
    }
    return(x)
  }
  where <- cohort_lineage(x, name)
  out <- x$get_included(where$leaf)
  out <- set_value_attr(
    out,
    "pbn_exclusions",
    cohort_exclusions(x$consort(), where$lineage, name)
  )
  return(set_value_attr(out, "pbn_n_before", as.integer(x$n_total())))
}

# The one cohort without a child of the pipeline `x`, `leaf`, and the
# cohorts from the root down to it, `lineage`.
cohort_lineage <- function(x, name) {
  cohorts <- as.data.frame(x$list_cohorts())
  leaf <- cohort_leaf(cohorts, name)
  lineage <- leaf
  repeat {
    up <- cohorts$parent[cohorts$name == lineage[1]]
    if (length(up) != 1 || is.na(up)) {
      break
    }
    lineage <- c(up, lineage)
  }
  return(list(leaf = leaf, lineage = lineage))
}

# The one cohort that no other cohort of the pipeline branches from. `name`
# is the name of the data, or NA outside a data function.
cohort_leaf <- function(cohorts, name) {
  leaf <- setdiff(cohorts$name, cohorts$parent)
  if (length(leaf) != 1) {
    stop(
      if (is.na(name)) {
        "The cohort::CohortPipeline has "
      } else {
        paste0(
          "The data function \"",
          name,
          "\" returned a cohort::CohortPipeline with "
        )
      },
      length(leaf),
      " cohorts that no other cohort branches from: ",
      paste(leaf, collapse = ", "),
      ". pbn needs exactly one, the cohort of the analyses.",
      call. = FALSE
    )
  }
  return(leaf)
}

# The exclusion table of the cohorts `lineage`, from the root to the cohort
# of the analyses, out of the table of $consort(), in the order of the steps.
cohort_exclusions <- function(consort, lineage, name) {
  log <- as.data.frame(consort)
  log <- log[log$branch %in% lineage, , drop = FALSE]
  log <- log[order(log$step), , drop = FALSE]
  return(data.frame(
    data = rep(name, nrow(log)),
    step = as.character(log$reason),
    n_before = log$n_excluded + log$n_remaining,
    n_excluded = log$n_excluded,
    n_after = log$n_remaining
  ))
}

# `x` with the attribute `which` set to `value`. attr<-() gives a data.table
# a new list of columns, so setalloccol() gives it a valid self-reference
# again. The object of the caller does not change.
set_value_attr <- function(x, which, value) {
  attr(x, which) <- value
  if (inherits(x, "data.table")) {
    x <- data.table::setalloccol(x)
  }
  return(x)
}

# The value of the data from the cache when the key is the same, and from
# compute() otherwise. Either way, the value carries the attribute pbn_cache:
# the name of the data, whether it came from the cache, the key and the
# printed line. Data from the cache adds the versions of the packages that computed it.
# Without the cache, they would differ between runs with other numbers of workers.
cache_value <- function(compute, name, where, ctx) {
  parts <- cache_parts(ctx, where)
  key <- cache_md5(parts)
  file <- file.path(
    ctx[["dir"]],
    where[["scenario"]],
    sprintf("sim_%04d.qs2", where[["sim"]])
  )
  key_file <- sub("\\.qs2$", "_key.qs2", file)
  reason <- cache_reason(file, key_file, parts, ctx[["memo"]])
  value <- NULL
  if (is.null(reason)) {
    got <- cache_read(file, key)
    reason <- got$reason
    value <- got$value
  }
  from_cache <- is.null(reason)
  line <- cache_line(name, where, reason, file)
  assign("line", line, envir = .pbn_clock)
  assign("reused", from_cache, envir = .pbn_clock)
  if (isTRUE(ctx[["print_now"]])) {
    cat(line, "\n", sep = "")
    utils::flush.console()
  }
  if (!from_cache) {
    value <- cohort_value(timed_compute(compute), name)
    if (is.null(value)) {
      stop(
        "The data function \"",
        name,
        "\" returned NULL, and cache = TRUE needs a value.",
        call. = FALSE
      )
    }
    # The record of the packages comes after the data function, so it holds
    # each package that the data function loaded. qs2 saves the cache below,
    # and loading it loads Rcpp, RcppParallel and stringfish. Load it first,
    # so that the record of each simulation holds them, not only the records
    # after the first save of the R session.
    loadNamespace("qs2")
    packages <- loaded_versions(ctx[["skip"]])
    cache_save(list(key = key, value = value), file)
    cache_save(list(key = key, parts = parts, packages = packages), key_file)
  }
  return(set_value_attr(
    value,
    "pbn_cache",
    c(
      list(data = name, from_cache = from_cache, key = key, line = line),
      if (from_cache) qs2::qs_read(key_file)["packages"]
    )
  ))
}

# The parts of the cache key of one scenario and simulation, in a fixed
# order.
cache_parts <- function(ctx, where) {
  s <- where[["scenario"]]
  return(list(
    scenario = s,
    sim = where[["sim"]],
    settings = ctx[["settings"]][[s]],
    raw_data = if (identical(s, "real")) ctx[["raw_data"]] else NULL,
    data_files = ctx[["data_files"]],
    data_function = ctx[["data_function"]],
    helpers = ctx[["helpers"]],
    cfg_data = ctx[["cfg_data"]],
    cfg_read = ctx[["cfg_read"]],
    versions = ctx[["versions"]],
    rng = ctx[["rng"]]
  ))
}

# The md5 of the serialization of `x`.
cache_md5 <- function(x) {
  file <- tempfile()
  on.exit(unlink(file), add = TRUE)
  writeBin(serialize(x, NULL, xdr = TRUE, version = 3), file)
  return(unname(tools::md5sum(file)))
}

# Why the cache of `file` cannot be used for the key parts `parts`, or NULL
# when its key file holds the same parts and no recorded package has another
# version now. `memo` keeps the installed versions that this use looked up.
cache_reason <- function(file, key_file, parts, memo) {
  if (!file.exists(file)) {
    return("there is no cache file")
  }
  got <- tryCatch(qs2::qs_read(key_file), error = function(e) return(NULL))
  old <- if (is.list(got)) got[["parts"]] else NULL
  packages <- if (is.list(got)) got[["packages"]] else NULL
  if (
    !is.list(old) ||
      !all(names(parts) %in% names(old)) ||
      !is.character(packages)
  ) {
    return("the key file of the cache is missing or misses parts of the key")
  }
  changed <- changed_parts(old, parts)
  if (length(changed) == 0) {
    changed <- changed_packages(packages, memo)
  }
  if (length(changed) > 0) {
    return(paste0(paste(changed, collapse = ", "), " changed"))
  }
  return(NULL)
}

# The version of each loaded package that is not in `skip`, named by the
# package and sorted. package_version() writes "1.1.1-1" as "1.1.1.1", the
# form of utils::packageVersion(), so the two compare.
loaded_versions <- function(skip) {
  ns <- sort(setdiff(loadedNamespaces(), skip), method = "radix")
  return(vapply(
    ns,
    function(n) {
      return(as.character(package_version(getNamespaceVersion(n))))
    },
    character(1)
  ))
}

# "the version of <pkg>" for each package of the record `packages` whose
# installed version now differs from the recorded one. A package that is not
# installed counts as changed.
changed_packages <- function(packages, memo) {
  out <- character(0)
  for (nm in names(packages)) {
    if (!exists(nm, envir = memo, inherits = FALSE)) {
      now <- tryCatch(
        as.character(utils::packageVersion(nm)),
        error = function(e) return(NA_character_)
      )
      assign(nm, now, envir = memo)
    }
    if (!identical(get(nm, envir = memo, inherits = FALSE), packages[[nm]])) {
      out <- c(out, paste("the version of", nm))
    }
  }
  return(out)
}

# The names of the parts of the key that differ between `old` and `new`. A
# changed data_*.R file, a changed version, a changed step of the data and
# a changed function of the functions folder that the data calls are each
# named.
changed_parts <- function(old, new) {
  out <- character(0)
  for (nm in names(new)) {
    if (!identical(old[[nm]], new[[nm]])) {
      out <- c(out, part_change(nm, old[[nm]], new[[nm]]))
    }
  }
  return(out)
}

# The name of the change of the part `nm` of the key from `a` to `b`. The
# part data_function of the steps holds one md5 for each step, named by the
# step, and the part data_function of `fn` holds one md5 without a name.
part_change <- function(nm, a, b) {
  if (nm == "data_function" && !is.null(names(a)) && !is.null(names(b))) {
    return(paste0("the function given as `", differing_names(a, b), "`"))
  }
  # The words before and after each changed name of the part.
  around <- list(
    versions = c("the version of ", ""),
    helpers = c("the function `", "`"),
    cfg_read = c("CFG$", "")
  )
  if (nm %in% names(around)) {
    return(paste0(around[[nm]][1], differing_names(a, b), around[[nm]][2]))
  }
  if (nm == "data_files") {
    return(differing_names(a, b))
  }
  if (nm == "raw_data") {
    return(raw_data_change(a, b))
  }
  labels <- c(
    scenario = "the scenario",
    sim = "the simulation",
    settings = "the settings of the scenario",
    data_function = "the data function of add_data()",
    cfg_data = "CFG$data",
    rng = "the kind of random number generator"
  )
  return(labels[[nm]])
}

# The change of the raw data from the fingerprint `a` to `b`: "the raw data
# in the folder lookup", or in the folders that changed. A new, a removed
# and a changed file count. A key of a build of pbn that kept the md5 of
# each file, named <folder name>/<file>, works too. A key without folder
# names gives "the raw data".
raw_data_change <- function(a, b) {
  changed <- differing_names(fingerprint_keys(a), fingerprint_keys(b))
  folders <- unique(sub("/.*$", "", changed[grepl("/", changed, fixed = TRUE)]))
  if (length(folders) == 0) {
    return("the raw data")
  }
  return(paste0(
    "the raw data in the ",
    if (length(folders) == 1) "folder " else "folders ",
    and_list(folders)
  ))
}

# The fingerprint `x` as one string for each file, the size and the time,
# named by the file. Any other value stays as it is.
fingerprint_keys <- function(x) {
  if (!is.data.frame(x)) {
    return(x)
  }
  out <- paste(sprintf("%.17g", x$size), sprintf("%.17g", x$mtime))
  names(out) <- x$file
  return(out)
}

# The names of the named vectors `a` and `b` whose values differ, also a
# name that only one of them has, in the order of union().
differing_names <- function(a, b) {
  each <- union(names(a), names(b))
  same <- vapply(
    each,
    function(f) return(identical(unname(a[f]), unname(b[f]))),
    logical(1)
  )
  return(each[!same])
}

# The value in the cache file `file`, and a reason when it cannot be used:
# the file cannot be read, or it holds another key than its key file.
cache_read <- function(file, key) {
  got <- tryCatch(qs2::qs_read(file), error = function(e) return(NULL))
  if (!is.list(got) || !all(c("key", "value") %in% names(got))) {
    return(list(value = NULL, reason = "the cache file cannot be read"))
  }
  if (!identical(got[["key"]], key)) {
    return(list(
      value = NULL,
      reason = "the cache file holds another key than its key file"
    ))
  }
  return(list(value = got[["value"]], reason = NULL))
}

# Writes `x` to a temporary file in the folder of `file`, then renames it to
# `file`. A reader sees the old file or the new one, never a part of one.
cache_save <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile("cache_", tmpdir = dirname(file), fileext = ".qs2.tmp")
  on.exit(unlink(tmp), add = TRUE)
  qs2::qs_save(x, tmp)
  if (!file.rename(tmp, file)) {
    stop("pbn could not write the cache file ", file, call. = FALSE)
  }
  return(invisible(file))
}

# The line that run_plan() prints for one scenario and simulation.
cache_line <- function(name, where, reason, file) {
  head <- paste0(
    "pbn: data ",
    name,
    ", ",
    where[["scenario"]],
    " ",
    sprintf("sim_%04d", where[["sim"]]),
    ": "
  )
  if (is.null(reason)) {
    return(paste0(
      head,
      "reused the cache of ",
      format(file.mtime(file), "%Y-%m-%d %H:%M"),
      "."
    ))
  }
  return(paste0(head, "computed, because ", reason, "."))
}

# The main session ----------------------------------------------------------

# Sets the cache context of each data function of the plan with
# cache = TRUE, before the run. Stops when the project has no state, or when
# git does not ignore the cache folder. Returns the names of those data
# functions.
set_cache <- function(p, info, workers) {
  cached <- names(info$cache)[vapply(info$cache, isTRUE, logical(1))]
  if (length(cached) == 0) {
    return(character(0))
  }
  check_state("run_plan")
  check_cache_ignored(cached, "pbn ran nothing.")
  check_data_code("pbn ran nothing.")
  for (nm in cached) {
    ctx <- cache_context(info, nm, print_now = workers == 1)
    assign(".pbn_cache", ctx, envir = info$data_envs[[nm]])
  }
  return(cached)
}

# The cache context of the data `name` of a plan, from the state of the
# project now. The md5 of the data_*.R files comes from initialize_project(),
# which computed it before it sourced them, and check_data_code() stops when
# a file on disk differs from it. The fingerprint of the raw data is that of
# the last refresh_data_files(). `skip` names the packages that the record of the
# loaded packages leaves out, and `memo` keeps the installed version of each
# package that a use of the cache looked up.
cache_context <- function(info, name, print_now) {
  return(list(
    settings = info$scenario_settings,
    raw_data = state$data_files,
    data_files = data_files_md5(state$source_md5),
    cfg_data = cfg_data(state$env),
    cfg_read = cfg_read(info, name, state$env),
    versions = cache_versions(),
    rng = RNGkind(),
    skip = record_skip(),
    memo = new.env(parent = emptyenv()),
    print_now = print_now,
    dir = file.path(
      state$home,
      paste0(state$version, "_cache_gitexclude"),
      name
    ),
    data_function = data_function_md5(info, name),
    helpers = helper_md5(info, name)
  ))
}

# The cache context of the data `name` of the plan with the registry key
# `plan`, for a call outside run_plan(), for example p$get_data() by hand. It
# prints the line of the cache at once.
hand_cache_context <- function(plan, name) {
  info <- get0(plan, envir = plans, inherits = FALSE)
  if (is.null(info)) {
    stop("pbn has no record of this plan.", call. = FALSE)
  }
  if (is.null(state$results)) {
    stop(
      "The data \"",
      name,
      "\" has cache = TRUE. Call pbn::initialize_project() before you get ",
      "the data.",
      call. = FALSE
    )
  }
  check_cache_ignored(name, "pbn computed nothing.")
  check_data_code("pbn computed nothing.")
  refresh_data_files()
  return(cache_context(info, name, print_now = TRUE))
}

# The packages that pbn uses to run the plan and that tests and documents use
# to run R. The record of the loaded packages leaves them out, with the base
# packages, which the version of R covers. The key holds the version of pbn.
machinery_packages <- c(
  "pbn",
  "plnr",
  "foreach",
  "doParallel",
  "doFuture",
  "future",
  "future.apply",
  "globals",
  "listenv",
  "parallelly",
  "progressr",
  "iterators",
  "qs2",
  "digest",
  "uuid",
  "progress",
  "testthat",
  "pkgload",
  "devtools",
  "callr",
  "processx",
  "ps",
  "knitr",
  "rmarkdown",
  "evaluate"
)

record_skip <- function() {
  base <- rownames(utils::installed.packages(
    lib.loc = .Library,
    priority = "base"
  ))
  return(c(base, machinery_packages))
}

# Stops when a data_*.R file of the functions folder is not the file that
# initialize_project() hashed and sourced: changed, added or removed. A file
# with the size and mtime of the record is not hashed again. The file of
# to_one_file() holds the code, so there it checks nothing.
check_data_code <- function(done) {
  if (isTRUE(state$generated)) {
    return(invisible(NULL))
  }
  folder <- paste0(state$version, "_functions")
  inner <- list.files(
    file.path(state$home, folder),
    recursive = TRUE,
    all.files = TRUE,
    no.. = TRUE
  )
  now <- file.path(folder, inner, fsep = "/")
  now <- now[startsWith(basename(now), "data_")]
  recorded <- data_files_md5(state$source_md5)
  both <- intersect(now, names(recorded))
  changed <- setdiff(union(now, names(recorded)), both)
  moved <- both[!same_stat(state$home, both, state$source_stat)]
  moved <- moved[hash_files(file.path(state$home, moved)) != recorded[moved]]
  changed <- sort(c(changed, moved), method = "radix")
  if (length(changed) > 0) {
    stop(
      "These data files changed after pbn::initialize_project() ran: ",
      paste(changed, collapse = ", "),
      ". This R session may hold the old code. Run pbn::initialize_project() ",
      "again. ",
      done,
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# TRUE for each file `rel`, relative to `home`, whose size and mtime are
# those of the record `stat`.
same_stat <- function(home, rel, stat) {
  now <- file_stat(file.path(home, rel), rel)
  i <- match(rel, stat$file)
  same <- !is.na(i) & now$size == stat$size[i] & now$mtime == stat$mtime[i]
  return(same %in% TRUE)
}

# Sets state$data_files to the fingerprint of the files in the folders of
# the project now, see folder_files(): the listing again, with no content of
# a file. A folder that did not exist at initialize_project() stays out.
refresh_data_files <- function() {
  if (is.null(state$data_files)) {
    return(invisible(NULL))
  }
  present <- state$folders[!names(state$folders) %in% state$folders_absent]
  state$data_files <- folder_files(present)
  return(invisible(state$data_files))
}

# Stops when git does not ignore the cache folders of the data `cached`.
check_cache_ignored <- function(cached, done) {
  folder <- paste0(state$version, "_cache_gitexclude")
  check_gitignored(
    state$home,
    file.path(folder, cached, "real", "sim_0001.qs2", fsep = "/"),
    done
  )
  return(invisible(NULL))
}

# Sets the cache context of the data functions `cached` back to NULL.
clear_cache <- function(info, cached) {
  for (nm in cached) {
    assign(".pbn_cache", NULL, envir = info$data_envs[[nm]])
  }
  return(invisible(NULL))
}

# The md5 of each file of the functions folder whose name starts with
# "data_", from the md5 that initialize_project() computed.
data_files_md5 <- function(source_md5) {
  return(source_md5[startsWith(basename(names(source_md5)), "data_")])
}

# CFG$data of the sourced environment, or NULL.
cfg_data <- function(env) {
  cfg <- get0("CFG", envir = env, inherits = FALSE)
  if (!is.list(cfg)) {
    return(NULL)
  }
  return(cfg[["data"]])
}

# The elements of CFG of the sourced environment, other than CFG$data, that
# the code of the data `name` reads: `fn` or each step, and each function of
# the part helpers, see cfg_names(). Sorted by name in the C locale. When the
# code uses CFG in another way than CFG$x or CFG[["x"]], each element counts.
# NULL when the code reads none or there is no CFG.
cfg_read <- function(info, name, env) {
  cfg <- get0("CFG", envir = env, inherits = FALSE)
  if (!is.list(cfg) || is.null(names(cfg))) {
    return(NULL)
  }
  steps <- info$steps[[name]]
  code <- c(
    if (is.null(steps)) info$data[name] else steps,
    project_functions()[helper_names(info, name)]
  )
  used <- unique(unlist(lapply(code, cfg_names)))
  if (anyNA(used)) {
    used <- names(cfg)
  }
  used <- sort(setdiff(intersect(used, names(cfg)), "data"), method = "radix")
  if (length(used) == 0) {
    return(NULL)
  }
  return(cfg[used])
}

# The versions of R and pbn. The record beside each cache file holds the
# versions of the other loaded packages.
cache_versions <- function() {
  return(c(
    R = R.version.string,
    pbn = as.character(getNamespaceVersion("pbn"))
  ))
}

# The versions `packages` of the workers, or NULL, with those of the records of the cache
# that the run read. A package that only the data code loads is in no R session of such a
# run. `counted` holds the values of the analyses that count the rows.
with_cached_packages <- function(packages, counted) {
  for (x in unlist(lapply(unname(counted), attr, "cache"), recursive = FALSE)) {
    new <- x[["packages"]]
    new <- new[!names(new) %in% names(packages)]
    packages <- c(packages, installed_form(new))
  }
  return(packages)
}

# The versions `versions` of a cache record, as DESCRIPTION writes them, for example
# "1.1.1-1" for "1.1.1.1". pbn uses a cache only when each version is the installed one.
installed_form <- function(versions) {
  for (nm in names(versions)) {
    now <- suppressWarnings(utils::packageDescription(nm, fields = "Version"))
    if (!is.na(now)) {
      versions[[nm]] <- now
    }
  }
  return(versions)
}

# Prints the cache line of each scenario and simulation of the run `r`, in
# the order of the plan. run_plan() calls it after a run with more than one
# worker, where a worker prints to no console.
print_cache_lines <- function(r, info) {
  for (nm in info$hidden) {
    found <- attr(r[[nm]], "cache", exact = TRUE)
    for (x in found) {
      cat(x[["line"]], "\n", sep = "")
    }
  }
  utils::flush.console()
  return(invisible(NULL))
}

# Stops when `home` is in a git repository, and git does not ignore each of
# the paths `rel`, relative to `home`. Each such path holds data for each
# person. Without git, or outside a git repository, it checks nothing. One
# call of git checks every path, so 1000 paths cost one process. The error
# names the first 3 paths that git does not ignore.
check_gitignored <- function(home, rel, done) {
  git <- git_binary()
  if (length(rel) == 0 || !nzchar(git) || !in_git_repository(git, home)) {
    return(invisible(NULL))
  }
  missed <- setdiff(rel, git_ignored(git, home, rel))
  if (length(missed) == 0) {
    return(invisible(NULL))
  }
  shown <- missed[seq_len(min(3, length(missed)))]
  stop(
    "The project ",
    home,
    " is a git repository, and git does not ignore ",
    if (length(missed) > 3) {
      paste0(
        paste(shown, collapse = ", "),
        " and ",
        length(missed) - 3,
        " more"
      )
    } else {
      and_list(shown)
    },
    ". ",
    if (length(missed) == 1) "That file holds" else "These files hold",
    " data for each person. Add the line *gitexclude* to ",
    file.path(home, ".gitignore"),
    ". ",
    done,
    call. = FALSE
  )
}

# The paths of `rel` that git ignores in `home`, from one call of git. In
# one place, so that the tests can count the calls.
git_ignored <- function(git, home, rel) {
  # With --stdin, git reads the paths from its input and prints each one
  # that it ignores. git keeps a CR at the end of a line as part of the
  # path, and system2(input = ) ends each line in CR LF on Windows. So pbn
  # writes the input file itself, with LF line ends on each platform.
  input <- tempfile("pbn_paths_")
  on.exit(unlink(input), add = TRUE)
  write_lf_lines(rel, input)
  ignored <- suppressWarnings(system2(
    git,
    c(
      "-C",
      shQuote(home),
      "-c",
      "core.quotePath=false",
      "check-ignore",
      "--no-index",
      "--stdin"
    ),
    stdin = input,
    stdout = TRUE,
    stderr = FALSE
  ))
  status <- attr(ignored, "status")
  if (!is.null(status) && !status %in% c(0L, 1L)) {
    stop("git check-ignore failed in ", home, call. = FALSE)
  }
  return(ignored)
}

# Writes the strings `x` to `file` as UTF-8, each followed by LF. A file
# connection in text mode writes CR LF on Windows, so this one writes bytes.
write_lf_lines <- function(x, file) {
  bytes <- charToRaw(paste0(enc2utf8(x), "\n", collapse = ""))
  writeBin(bytes, file)
  return(invisible(file))
}

# The strings `x` as "a", "a and b" or "a, b and c".
and_list <- function(x) {
  if (length(x) == 1) {
    return(x)
  }
  return(paste(
    paste(x[-length(x)], collapse = ", "),
    "and",
    x[length(x)]
  ))
}

# The path of git, or "" when git is not installed. In one place, so that
# the tests can mock it.
git_binary <- function() {
  return(Sys.which("git"))
}

# TRUE when the folder `path` is in the work tree of a git repository.
in_git_repository <- function(git, path) {
  inside <- suppressWarnings(system2(
    git,
    c("-C", shQuote(path), "rev-parse", "--is-inside-work-tree"),
    stdout = TRUE,
    stderr = FALSE
  ))
  return(identical(as.character(inside), "true"))
}

# The files under `folder` that git tracks, relative to `folder`. None without git, and
# none for a folder outside a git repository.
git_tracked <- function(folder) {
  git <- git_binary()
  folder <- path.expand(folder)
  if (!nzchar(git) || !in_git_repository(git, folder)) {
    return(character(0))
  }
  args <- c("-C", shQuote(folder), "-c", "core.quotePath=false", "ls-files")
  out <- suppressWarnings(system2(git, args, stdout = TRUE, stderr = FALSE))
  Encoding(out) <- "UTF-8"
  return(out)
}
