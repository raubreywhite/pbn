# The state of the project version. initialize_project() sets it, and
# run_plan() and save_results() read it.
state <- new.env(parent = emptyenv())

#' Start a project version
#'
#' `initialize_project()` sets the paths of a project version and sources its
#' functions folder. It MUST be the first call in every `vNNN_run.R`.
#'
#' @param version The version, written as `"v"` and three digits, for example
#'   `"v001"`.
#' @param home The project folder. It holds `<version>_run.R`,
#'   `<version>_functions/` and the file of the rules `pbn.yml`.
#' @param folders The folders outside the project that the project reads, as
#'   a named character vector, for example
#'   `c(main = "../data", lookup = "../codes")`. One folder MAY have no name,
#'   and it then gets the name `main`. Each name MUST be a syntactic R name,
#'   once. A folder MAY be absent, for example on a computer without the real
#'   data. Only [save_results()] for the scenario `"real"` then stops.
#' @param env The environment that the functions folder is sourced into.
#' @param ... Nothing. A call with the removed argument `data_raw` stops, and
#'   the error says how to use `folders`. Each argument after `...` MUST be
#'   given with its full name.
#' @param fake_real_data `TRUE` when the folders of `folders` on this
#'   computer hold fake files in the formats of the real data, and `FALSE`,
#'   the default, otherwise. See the section Fake real data. A call with
#'   `one_file_home` MUST NOT give `fake_real_data = TRUE`, and it stops.
#' @param one_file_home The project folder on the server without a network,
#'   one string, for example `"N:/durable/project"`, or `NULL`, the default.
#'   [to_one_file()] writes it into its file. See the sections Paths of the
#'   server and The folder fake/.
#' @param one_file_folders The folders of `folders` on the server, as a named
#'   character vector, or `NULL`, the default. It MUST name exactly the
#'   folders of `folders`. One folder MAY have no name on both sides, and it
#'   then gets the name `main`.
#' @param one_file_workers The number of workers of [run_plan()] on the
#'   server, one whole number of 1 or more, for example `1L`, or `NULL`, the
#'   default. [to_one_file()] writes it as the argument `workers` of the one
#'   call `pbn::run_plan()` of its file. The run script keeps its own
#'   `workers` for this computer. It needs `one_file_home`. See the section
#'   Paths of the server.
#' @param generated `NULL`. The file of [to_one_file()] gives a value here.
#'   Do not write it by hand. See the section One file.
#' @param packages_missing_ok The packages that MAY be missing on this
#'   computer, as a character vector, for example `"qs"`.
#'   `initialize_project()` gives it to [org::initialize_project()], whose
#'   check of the packages of the functions folder then leaves them out. The
#'   default `character()` leaves out no package. The file of [to_one_file()]
#'   never gives it, so the server needs each package.
#' @details
#' `initialize_project()` does these steps in this order:
#' 1. It reads the rules of [check_all()] from `home/pbn.yml`. It stops
#'    on each error of `pbn.yml` that stops [check_all()], also when the
#'    file is missing. It stops when an `.R` file at the top of
#'    `<version>_functions/` is a FAIL of the rule `loc_per_file`. The limit,
#'    the level and the section `allow` of `pbn.yml` act as in
#'    [check_all()]. The error names each file with its count of code
#'    lines and the limit.
#' 2. It computes the md5 of `<version>_run.R` and of each file in
#'    `<version>_functions/`, before it sources them. [save_results()] stores
#'    those of the functions folder in `manifest$source_md5`, and that of the
#'    run script in `manifest$run_script_md5`.
#'    The section The md5 of the run script gives the text of the run script
#'    that the md5 leaves out.
#' 3. It lists each file under each folder of `folders` that exists, at any
#'    depth, with its size and its modification time. This is the
#'    fingerprint of the data. This step reads no content of a data file, so
#'    a file of 60 GB costs what a small file costs. [run_plan()] adds the md5 of
#'    each file, which reads each file once. [save_results()] stores
#'    the fingerprint in `manifest$data_files` of the scenario `"real"`. A
#'    file that the run writes later is not in the list. The section The
#'    fingerprint of the data gives the rules.
#' 4. It calls [org::initialize_project()] with `packages_missing_ok`, which checks the
#'    packages that the files of the functions folder name. pbn gives org
#'    no folder of `folders`, so `org::project` holds `home`, `computer_id`
#'    and `env` only. Before this step, it sets the value of
#'    [real_data_is_fake()], so the functions folder can read it.
#' 5. It sources each `.R` file directly in the functions folder, in the order of
#'    [org::sort_for_sourcing()]: first the analysis into `env`, and then the assertion
#'    files. The section The assertion files gives the rules.
#'
#' Project code finds a folder with [folder()], for example
#' `file.path(pbn::folder("main"), "d.csv")`. Call [folder()] inside a
#' function: a top-level call in a file of the functions folder runs before
#' `initialize_project()` sets the folders, and it stops.
#'
#' `initialize_project()` drops a final `/` or `\` of `home` and of each path
#' of `folders`, `one_file_home` and `one_file_folders`. So
#' `"N:/durable/project/"` is `"N:/durable/project"`, and a path that pbn
#' builds from it never holds `//`. A root keeps its separator: `"N:/"` and
#' `"/"` stay as they are.
#'
#' `initialize_project()` stops when the run script runs from another folder than `home`.
#' Such a script is a copy whose `home` is the full path of the original, and it would write
#' there. Write `home = "."`. The paths of a server do not count. It does not see a copy that
#' [source()] runs from a third folder.
#'
#' `initialize_project()`, [rules()] and [check_all()] download the articles of pbn into the
#' folder `docs/pbn-<version>/` of the project, and those of writeit into
#' `docs/writeit-<version>/`. They come from the website in the field `URL` of each package. These
#' rules apply:
#'
#' - pbn asks a website only when the installed version is newer than each folder of the package.
#'   It waits for at most 10 seconds for each file. After a failed connection, it asks no website
#'   again in the same R session.
#' - pbn writes nothing when a file of the website is missing, or when the website has another
#'   version than the installed one. One message says so, and the run goes on.
#' - These folders belong to pbn. After a download, it removes the older folders of the package
#'   with all their files. Every other file and folder in `docs/` stays.
#' - After a download, pbn also removes the file of an older pbn, `docs/pbn.md` or
#'   `docs/writing-a-manuscript.md`, when its first line names the version. While `AGENTS.md` names
#'   such a file, a message gives the new lines for it.
#' - A project in the temporary folder of the computer gets no articles.
#'
#' Commit the folder `docs/` after an update, so coworkers get the articles. The file of
#' [to_one_file()] downloads nothing, and neither does a worker of [run_plan()].
#'
#' The results folder is `<home>/results/<version>`. [save_results()] creates
#' it. `initialize_project()` creates no folder, also no folder with today's
#' date. It stops when `<version>_functions/` does not exist.
#'
#' `initialize_project()` reads no scenario, no simulation, no command-line
#' argument and no environment variable, and it sets no seed. [scenarios()]
#' chooses the scenarios, and [add_data()] and [add_analyses()] set the seeds.
#' @section The assertion files:
#' The files `expect.R` and `expect_*.R` directly in the functions folder are the assertion
#' files, and each other file belongs to the analysis. pbn sources the assertion files into
#' an environment below `env`. So an assertion sees `CFG` and the functions of the
#' analysis. The analysis, also on a worker, does not see a function or a constant of an
#' assertion file: a use gives an error. [get_expect()] returns one `expect_` function at
#' the console.
#'
#' `initialize_project()` stops in these cases:
#' - The top level of an assertion file holds other code than the assignment of a function
#'   or a constant. A constant MAY use a few functions, such as [c()], [list()] and
#'   [log()]. The error gives the line.
#' - An assertion file and an analysis file define one name. The error names both files.
#' - The workspace already has an object with a name of an assertion file, for example
#'   after `source("v001_functions/expect.R")` by hand. The analysis could use it.
#'
#' [scenarios()] stops when an analysis file defines `expect_<scenario>()`.
#'
#' A second call in one R session first removes the objects that the last call sourced into
#' `env`. An object that a person assigned since then stays.
#'
#' The limits: an analysis that reads an assertion file itself, for example with
#' [source()], sees it. A block of `manuscript/blocks.R` sees the assertion files too. The
#' md5 of each assertion file is in `manifest$source_md5`, so a change of one makes the
#' results old.
#' @section The fingerprint of the data:
#' The fingerprint is a data.frame with one row for each file, sorted by
#' `file` in the C locale:
#' - `file`, the name `<folder name>/<path in the folder>` with `/`, for
#'   example `main/sub/d.csv`. It never holds the path of the folder.
#' - `size`, the size in bytes.
#' - `mtime`, the modification time in whole seconds since 1970-01-01 UTC,
#'   with the fraction of a second cut off. A copy of a file can lose part
#'   of that fraction, for example on Windows, and whole seconds stay the
#'   same.
#' - `md5`, the md5 of the bytes of the file. [run_plan()] adds it for a run with
#'   the scenario `"real"`. It is `NA` for a file that R cannot read. The cache
#'   key does not hold it.
#'
#' Hidden files count. A link to a file gives the size and the time of its
#' target, and [list.files()] follows a link to a folder. A broken link stops
#' `initialize_project()`. It also stops when a folder of `folders` is inside
#' another or is the same folder. It stops when a folder holds or is inside
#' `results/<version>/` or `<version>_cache_gitexclude/`, because pbn writes
#' there in each run. A folder elsewhere inside `home` is allowed.
#'
#' The cache and [check_all()] do not see a file that changed in place, and kept
#' its size and the second of its modification time. A copy that does not keep the modification times looks
#' like changed data, so the cache computes the data again. `file.copy(...,
#' copy.date = TRUE)` keeps them.
#' @section Fake real data:
#' The real data of a project MAY be on a server only. Its folders on this
#' computer MAY then hold fake files in the formats of the real data. Then the code
#' that reads the real data runs here, and [check_one_file()] has results to
#' compare. In a project that is not one-file, give `fake_real_data = TRUE`
#' in the run script of such a computer. A one-file project gets the same
#' labels without it, see the section The folder fake/. It is about the
#' scenario `"real"` only:
#' - The manifest of the real results gets `fake = TRUE`. It is
#'   `FALSE` without the flag. A fake scenario always has `fake = TRUE`.
#' - The run log says that the scenario `real` ran on fake real data, in the
#'   sections Run and History. The sections Data and Exclusions name the
#'   scenario `real (fake real data)`.
#' - [make_outputs()] starts the name of
#'   each file of `"real"` with `fake_data_`, and puts the label "FAKE DATA" on
#'   each figure.
#' - [show_blocks()] and [show_block()] print `FAKE REAL DATA`.
#'
#' The argument decides only what [save_results()] writes into the
#' manifest. [make_outputs()], [show_blocks()] and [show_block()] read `fake`
#' from the manifest of the real results on the disk. So an R session without the argument still marks
#' such results, and an R session with it never marks results from real
#' data.
#' - The rule `real_results_are_fake` of [check_all()] warns while such
#'   real results are on the disk.
#'
#' [read_results()] reads such results as usual. The file of [to_one_file()]
#' never gives `fake_real_data`, because the server holds the real data.
#' Project code reads the flag with [real_data_is_fake()].
#' `fake_real_data = TRUE` together with `generated` stops.
#' @section The folder fake/:
#' A one-file project is a project whose run script `<version>_run.R` gives
#' `one_file_home` in a top-level call `pbn::initialize_project()`. pbn
#' finds this from the parse of the run script, and evaluates nothing. In a
#' one-file project on this computer, the scenario `"real"` is in
#' `results/<version>/fake/`, and not in `results/<version>/real/`:
#' - [save_results()], [read_results()], [make_outputs()], [show_block()],
#'   [check_one_file()] and [verify()] read and write the scenario `"real"` in `fake/`. No function of pbn creates
#'   `real/` there.
#' - `real/` holds only the real results that come back from the server.
#' - `one_file_home` says that the data on this computer are fake. So pbn
#'   writes `fake = TRUE` into the manifest of `fake/`, and the
#'   labels of the section Fake real data apply. The call MUST NOT give
#'   `fake_real_data = TRUE`, and it stops.
#'
#' `fake/` stands in for the real results. It is not one of the fake
#' scenarios of `CFG$scenarios`, which have planted effects and an
#' `expect_<scenario>()` function. So [scenarios()] refuses the name `fake`.
#'
#' The file of [to_one_file()] calls `initialize_project()` without
#' `one_file_home`, and the server has no run script. So on the server the
#' scenario `"real"` is in `real/`, as in a project that is not one-file.
#' @section Paths of the server:
#' Give `one_file_home` and `one_file_folders` together, or neither. A
#' project that never goes to a server gives neither. The run script holds
#' the paths, and a commented line `# pbn::to_one_file()` follows the call:
#'
#' ```r
#' pbn::initialize_project(
#'   version = "v001",
#'   home = ".",
#'   folders = c(main = "../data"),
#'   one_file_home = "N:/durable/project",
#'   one_file_folders = c(main = "N:/durable/data")
#' )
#' # pbn::to_one_file()
#' ```
#'
#' A server MAY have fewer cores or less memory than this computer. Then
#' give `one_file_workers` too, for example `one_file_workers = 1L`. The file
#' of [to_one_file()] then calls `pbn::run_plan()` with that number of
#' workers, and the run script keeps its own number for this computer.
#'
#' Write both values as literal strings: `one_file_home` as one string, and
#' `one_file_folders` as one string or as `c()` of strings. Only then does
#' the md5 of the run script leave them out, because a value that is code
#' could change the results. See the section The md5 of the run script.
#'
#' The paths are text only. `initialize_project()` stops on one of the two
#' without the other, and on a folder of `folders` that `one_file_folders`
#' does not name, or the reverse. It checks no folder on the disk and uses
#' no path in the run. It drops a final `/` or `\` of each path, as the
#' section Details says, and changes nothing else. The paths never go into
#' the manifest, a cache key or the run log.
#' @section The md5 of the run script:
#' `manifest$run_script_md5` holds the md5 of `<version>_run.R` without the
#' text that cannot change the results and that a project adds for the
#' server:
#' - each argument `one_file_home`, `one_file_folders` and
#'   `one_file_workers` of a top-level call `pbn::initialize_project()` with
#'   a literal value, from the comma before its name to the end of its value.
#'   A literal value of `one_file_home` is one string constant. A literal
#'   value of `one_file_folders` is one string constant, or a call `c()`
#'   whose arguments are each one string constant, with or without a name. A
#'   literal value of `one_file_workers` is one number constant, such as
#'   `1L` or `1`. pbn reads this from the parse data and
#'   evaluates nothing.
#' - each line that holds only a comment with a call of `to_one_file()` or
#'   `check_one_file()` without arguments, for example
#'   `# pbn::to_one_file()`, with its line end. The call MAY have `pbn::`
#'   and any spaces.
#'
#' So the results of a run before such an edit stay current. A run script
#' without such text has the md5 of its bytes, as before. An argument
#' without a comma before it, for example the first argument of the call,
#' stays in the md5, and so does an argument with another value, for
#' example `paste0(base, "/a")`, a name or a block `{ }`. Such a value
#' counts as code: its edit makes the results of an earlier run older than
#' the code.
#' [to_one_file()] works with such a value too. The md5 of each other file
#' is the md5 of its bytes.
#' @section One file:
#' The file of [to_one_file()] calls `initialize_project()` with `generated`,
#' a list with these elements:
#' - `project`, the name of the project folder on the computer that made the
#'   file. The run log names the project with it.
#' - `source_md5`, the md5 of the run script and of each file of the
#'   functions folder on that computer. The manifest stores them.
#' - `code`, the code of the analysis files as one quoted block, in the
#'   order that pbn sources the files.
#' - `assertions`, the code of the assertion files in the same form, without the functions of
#'   the fake scenarios.
#' - `files`, a list with the md5 and the text of each file of the functions
#'   folder, of `manuscript/blocks.R` and of `manuscript/formatters.R`. A list
#'   without one of them stops.
#'
#' With `generated`, `initialize_project()` reads no `pbn.yml`, needs no
#' functions folder, and checks no code lines. It evaluates `code` in `env`
#' and `assertions` in the environment below it. It writes `files` byte by
#' byte into a new temporary folder. It stops when an md5 is not that of the
#' project. [save_results()], [make_outputs()],
#' [show_blocks()] and [export_blocks()] read the code of the blocks there. R
#' deletes the folder at the end of the R session. A use of the cache then
#' does not check the `data_*.R` files on the disk, because the code is in the
#' file.
#' @return Invisibly, a list with `version`, `home`, `results` and
#'   `folders`. `results` is the results folder, and `folders` the named
#'   paths of the folders.
#' @examples
#' home <- file.path(tempdir(), "pbn_initialize_example")
#' dir.create(file.path(home, "v001_functions"), recursive = TRUE)
#' writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
#' writeLines(
#'   "CFG <- list(scenarios = data.frame(scenario = c('real', 'null'), sims = c(1, 3)))",
#'   file.path(home, "v001_functions", "_cfg.R")
#' )
#'
#' env <- new.env()
#' p <- pbn::initialize_project(
#'   version = "v001",
#'   home = home,
#'   folders = c(main = file.path(home, "data")),
#'   env = env
#' )
#' p$results
#' pbn::folder("main")
#' env$CFG$scenarios
#'
#' unlink(home, recursive = TRUE)
#' @family project setup
#' @seealso `vignette("pbn")`, which builds and runs a small fake project.
#' @export
initialize_project <- function(
  version,
  home,
  folders,
  env = .GlobalEnv,
  ...,
  fake_real_data = FALSE,
  one_file_home = NULL,
  one_file_folders = NULL,
  one_file_workers = NULL,
  generated = NULL,
  packages_missing_ok = character()
) {
  # The state stays empty until the last step sets it. A call that stops
  # leaves no project for run_plan() or save_results().
  earlier <- list(env = state$env, sourced_at = state$sourced_at)
  rm(list = ls(state, all.names = TRUE), envir = state)
  check_no_dots(...names(), ...length())
  folders <- check_init_args(version, home, folders, env, generated)
  check_fake_real_data(fake_real_data, generated, one_file_home)
  server <- check_one_file_paths(
    one_file_home,
    one_file_folders,
    folders,
    generated
  )
  one_file_workers <- check_one_file_workers(one_file_workers, server$home)
  home <- drop_final_separator(normalizePath(
    home,
    winslash = "/",
    mustWork = TRUE
  ))
  if (is.null(generated)) {
    check_run_folder(version, home)
    code <- functions_folder_code(version, home)
  } else {
    code <- list(
      md5 = generated$source_md5,
      raw_md5 = generated$source_md5,
      stat = NULL
    )
  }
  found <- folders_listing(folders, home, version)
  # Before the run, so that a fault of the copy stops at once.
  embedded <- if (!is.null(generated)) write_embedded(generated$files)
  # A name that went from the analysis since the last run in this R session MUST NOT stay.
  remove_earlier(env, earlier)
  # The objects that the folder defines are the new ones and those with a
  # new address. run_plan() fails an analysis that changes one of them.
  before <- object_addresses(env)
  # The file of to_one_file() runs on the server, where "real" is real/.
  one_file <- is.null(generated) && is_one_file_version(version, home)
  # Before the source, so that a top-level _cfg.R can read
  # real_data_is_fake(). A call that stops leaves no value.
  state$real_data_is_fake <- if (is.null(generated)) {
    fake_real_data || one_file
  } else {
    isTRUE(getOption("pbn.one_file_check_fake"))
  }
  done <- FALSE
  on.exit(
    if (!done) rm(list = ls(state, all.names = TRUE), envir = state),
    add = TRUE
  )
  if (is.null(generated)) {
    assertions <- source_functions(home, version, env, packages_missing_ok)
  } else {
    org::initialize_project(
      env = env,
      home = home,
      folders_to_be_sourced = character(0),
      packages_missing_ok = packages_missing_ok
    )
    eval(generated$code, envir = env)
    assertions <- assertion_env(env, assigned_names(generated$assertions[-1]))
    eval(generated$assertions, envir = assertions)
  }
  code_folder <- if (is.null(generated)) home else embedded
  out <- list(
    version = version,
    home = home,
    results = file.path(home, "results", version),
    folders = found$folders
  )
  script <- paste0(version, "_run.R")
  sourced <- defined_names(env, before)
  # Every step that can stop is above this line.
  list2env(
    c(
      out,
      list(
        folders_absent = found$absent,
        data_files = found$files,
        source_md5 = code$md5,
        source_raw_md5 = code$raw_md5,
        manifest_md5 = code$md5[names(code$md5) != script],
        run_script_md5 = as.vector(code$md5[script]),
        source_stat = code$stat,
        generated = !is.null(generated),
        code_folder = code_folder,
        fake_real_data = fake_real_data || one_file,
        one_file = one_file,
        real_data_is_fake = state$real_data_is_fake,
        one_file_home = server$home,
        one_file_folders = server$folders,
        one_file_workers = one_file_workers,
        project = if (is.null(generated)) basename(home) else generated$project,
        env = env,
        assertions = assertions,
        sourced = c(sourced, ls(assertions, all.names = TRUE)),
        sourced_at = object_addresses(env)[sourced]
      )
    ),
    envir = state
  )
  done <- TRUE
  if (is.null(generated)) {
    write_docs(home)
  }
  return(invisible(out))
}

# Stops when the run script of `version` runs from another folder than `home`, for example
# in a copy of a project whose `home` is the full path of the original. The folder is that of
# the script of Rscript. Without one it is the working directory, when that holds the script.
check_run_folder <- function(version, home) {
  script <- paste0(version, "_run.R")
  file <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
  file <- c(gsub("~+~", " ", file, fixed = TRUE), script)
  file <- utils::head(file[basename(file) == script & file.exists(file)], 1)
  here <- normalizePath(dirname(file), winslash = "/")
  other <- here[drop_final_separator(here) != home]
  if (length(other) > 0) {
    stop(
      script,
      " runs in ",
      other[1],
      ", and its `home` is another folder, ",
      home,
      ", where the run would write: write home = \".\".",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# The md5 and the size and mtime of the run script and of each file of the
# functions folder of `version` in `home`. Stops on a missing functions
# folder, a bad pbn.yml or a FAIL of loc_per_file, see stop_on_long_files().
functions_folder_code <- function(version, home) {
  # org creates a missing folder with a warning. pbn stops instead, so that a
  # wrong `home` or `version` leaves no folder.
  folder <- file.path(home, paste0(version, "_functions"))
  if (!dir.exists(folder)) {
    stop("There is no functions folder ", folder, call. = FALSE)
  }
  # pbn checks the code lines, and not org, so that check_all() and the start
  # judge a file with one limit and one section allow of pbn.yml.
  stop_on_long_files(home, version)
  # Before org sources the functions folder, so the md5 is of the files as
  # the run found them.
  raw_md5 <- source_md5(home, version, raw = TRUE)
  md5 <- with_run_script_md5(raw_md5, home, version)
  return(list(
    md5 = md5,
    raw_md5 = raw_md5,
    stat = file_stat(file.path(home, names(md5)), names(md5))
  ))
}

# Stops on an argument in `...` of initialize_project(), with the names
# `names` and the count `n`. The removed argument data_raw gets the way to
# the new argument folders.
check_no_dots <- function(names, n) {
  if (n == 0) {
    return(invisible(NULL))
  }
  if ("data_raw" %in% names) {
    stop(
      "pbn::initialize_project() has no argument data_raw. Give the folder ",
      "as folders = c(main = \"<the folder>\"), and read it in the data code ",
      "with pbn::folder(\"main\") in the place of org::project$data_raw.",
      call. = FALSE
    )
  }
  if ("one_file" %in% names) {
    stop(
      "pbn::initialize_project() has no argument one_file. An older ",
      "pbn::to_one_file() wrote this file. Generate the file again with ",
      "pbn::to_one_file() in the project folder.",
      call. = FALSE
    )
  }
  named <- names[!is.na(names) & nzchar(names)]
  stop(
    "pbn::initialize_project() has no argument ",
    if (length(named) > 0) named[1] else "without a name after env",
    ".",
    call. = FALSE
  )
}

check_init_args <- function(version, home, folders, env, generated) {
  check_version(version)
  if (!is_one_string(home) || !dir.exists(home)) {
    stop("`home` must be the path of one existing folder.", call. = FALSE)
  }
  folders <- check_folders(folders)
  if (!is.environment(env)) {
    stop("`env` must be an environment.", call. = FALSE)
  }
  check_generated_arg(generated)
  return(folders)
}

# Stops when `fake_real_data` is not TRUE or FALSE, and on TRUE with
# `generated`: the file of to_one_file() runs on the server, where the data
# is real.
check_fake_real_data <- function(fake_real_data, generated, one_file_home) {
  if (!isTRUE(fake_real_data) && !isFALSE(fake_real_data)) {
    stop("`fake_real_data` must be TRUE or FALSE.", call. = FALSE)
  }
  if (fake_real_data && !is.null(one_file_home)) {
    stop(
      "A one-file project takes no fake_real_data = TRUE: one_file_home ",
      "already says that the data on this computer are fake. Drop ",
      "fake_real_data from the call. pbn writes fake = TRUE into ",
      "the manifest of the folder fake/ itself.",
      call. = FALSE
    )
  }
  if (fake_real_data && !is.null(generated)) {
    stop(
      "The file of pbn::to_one_file() runs on real data, so it takes no ",
      "fake_real_data = TRUE.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# Stops when `generated` is not NULL and not the list that the file of
# to_one_file() writes: `project`, `source_md5`, `code`, `assertions` and `files`.
check_generated_arg <- function(generated) {
  if (is.null(generated)) {
    return(invisible(NULL))
  }
  shape <- is.list(generated) &&
    identical(
      names(generated),
      c("project", "source_md5", "code", "assertions", "files")
    )
  ok <- shape &&
    is_one_string(generated$project) &&
    is_data_md5(generated$source_md5) &&
    all(vapply(generated[c("code", "assertions")], is_block_call, TRUE)) &&
    is_embedded(generated$files, generated$source_md5)
  if (!ok) {
    stop(
      "`generated` is for the file of pbn::to_one_file() only. Generate the ",
      "file again with pbn::to_one_file().",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# The paths of the server, `one_file_home` as `home` and `one_file_folders`
# as `folders`, after their checks: `folders` gets the names and the order
# of the folders `project` of the project. Both are NULL without the paths.
# pbn never uses the paths on this computer, so it checks no folder on the
# disk. It only drops a final separator, see drop_final_separator(). Stops on one of the two without the other,
# on the paths in the file of to_one_file() (`generated`), and on a folder
# of the project that `folders` does not name, or the reverse.
check_one_file_paths <- function(home, folders, project, generated) {
  given <- c(
    one_file_home = !is.null(home),
    one_file_folders = !is.null(folders)
  )
  if (!any(given)) {
    return(list(home = NULL, folders = NULL))
  }
  if (!is.null(generated)) {
    stop(
      "The file of pbn::to_one_file() runs on the server, so it takes no ",
      "one_file_home and no one_file_folders.",
      call. = FALSE
    )
  }
  if (!all(given)) {
    stop(
      "Give one_file_home and one_file_folders together, or neither. This ",
      "call gives ",
      names(given)[given],
      " only.",
      call. = FALSE
    )
  }
  if (!is_one_string(home) || !nzchar(home)) {
    stop(
      "`one_file_home` must be one path, the project folder on the server, ",
      "for example \"N:/durable/project\".",
      call. = FALSE
    )
  }
  folders <- check_folders(folders, "one_file_folders")
  want <- names(project)
  missing <- setdiff(want, names(folders))
  extra <- setdiff(names(folders), want)
  if (length(missing) > 0 || length(extra) > 0) {
    stop(
      "`one_file_folders` must name exactly the folders of `folders`: ",
      paste(want, collapse = ", "),
      ".",
      if (length(missing) > 0) {
        paste0(" Missing: ", paste(missing, collapse = ", "), ".")
      },
      if (length(extra) > 0) {
        paste0(" Not of the project: ", paste(extra, collapse = ", "), ".")
      },
      call. = FALSE
    )
  }
  return(list(
    home = drop_final_separator(home),
    folders = drop_final_separator(folders[want])
  ))
}

# The workers of the server `workers` as an integer, or NULL without them.
# Stops on a value that is not one whole number of 1 or more, and on workers
# without `home`, the path of the server. The file of to_one_file() gives no
# one_file_home, so it stops there too.
check_one_file_workers <- function(workers, home) {
  if (is.null(workers)) {
    return(NULL)
  }
  if (is.null(home)) {
    stop(
      "one_file_workers is for the file of pbn::to_one_file(), so it needs ",
      "one_file_home and one_file_folders.",
      call. = FALSE
    )
  }
  if (!is_count(workers)) {
    stop(
      "`one_file_workers` must be one whole number of 1 or more, for ",
      "example 1L.",
      call. = FALSE
    )
  }
  return(as.integer(workers))
}

# TRUE when `x` is a call of `{`, the block of quote({ ... }).
is_block_call <- function(x) {
  return(is.call(x) && identical(x[[1]], as.name("{")))
}

# One whole number of 1 or more, and not Inf.
is_count <- function(x) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x)) {
    return(FALSE)
  }
  return(is.finite(x) && x >= 1 && x == round(x))
}

# Stops when initialize_project() has not set the state of a project.
check_state <- function(caller) {
  if (is.null(state$results)) {
    stop(
      "Call pbn::initialize_project() before pbn::",
      caller,
      "().",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# The size and the modification time of each of the files `files`, under the
# names `names`. pbn hashes a source file again only when one of them
# changed.
file_stat <- function(files, names) {
  return(data.frame(
    file = names,
    size = file.size(files),
    mtime = as.numeric(file.mtime(files))
  ))
}

# tools::md5sum() of the files `files`, without names, and NA for a file that R
# cannot read. In one place, so that the tests can count the files that pbn
# hashes: source files, and the data files in run_plan() and check_all().
hash_files <- function(files) {
  return(unname(tools::md5sum(files)))
}

# The md5 of the deparsed code of the functions `fns`, named by the names of
# `fns`. removeSource() and a fixed deparse control leave out the source
# references, so the value is the same with keep.source TRUE or FALSE, for
# example under RStudio and under Rscript.
function_md5 <- function(fns) {
  text <- unlist(lapply(names(fns), function(nm) {
    return(c(
      nm,
      deparse(
        utils::removeSource(fns[[nm]]),
        width.cutoff = 500L,
        control = c("keepNA", "keepInteger", "niceNames", "showAttributes")
      )
    ))
  }))
  file <- tempfile()
  on.exit(unlink(file), add = TRUE)
  # writeBin(), not writeLines(), so the bytes are the same on each OS.
  writeBin(charToRaw(enc2utf8(paste(text, collapse = "\n"))), file)
  return(unname(tools::md5sum(file)))
}

# The md5 of the run script and of each file in the functions folder of
# `version`, named by the path relative to `home` and sorted in the C locale.
# A file that does not exist is not in the vector. With `raw = FALSE`, the
# md5 of the run script is that of run_script_md5(). With `raw = TRUE`, each
# md5 is that of the bytes of the file.
source_md5 <- function(home, version, raw = FALSE) {
  folder <- paste0(version, "_functions")
  inner <- list.files(
    file.path(home, folder),
    recursive = TRUE,
    all.files = TRUE,
    no.. = TRUE
  )
  rel <- c(paste0(version, "_run.R"), file.path(folder, inner, fsep = "/"))
  rel <- sort(rel[file.exists(file.path(home, rel))], method = "radix")
  md5 <- unname(tools::md5sum(file.path(home, rel)))
  names(md5) <- rel
  if (raw) {
    return(md5)
  }
  return(with_run_script_md5(md5, home, version))
}

# The md5 values `md5` of source_md5(raw = TRUE), with the md5 of
# run_script_md5() for the run script of `version` in `home`.
with_run_script_md5 <- function(md5, home, version) {
  script <- paste0(version, "_run.R")
  if (script %in% names(md5)) {
    md5[[script]] <- run_script_md5(file.path(home, script), md5[[script]])
  }
  return(md5)
}

check_version <- function(version) {
  if (is_one_string(version) && grepl("^v[0-9]{2}$", version)) {
    stop(
      "Versions have three digits: write \"v0",
      substring(version, 2),
      "\" and not \"",
      version,
      "\".",
      call. = FALSE
    )
  }
  if (
    !is.character(version) ||
      length(version) != 1 ||
      !grepl("^v[0-9]{3}$", version)
  ) {
    stop(
      "`version` must be \"v\" and three digits, for example \"v001\".",
      call. = FALSE
    )
  }
  return(invisible(version))
}

is_scenario_name <- function(x) {
  return(
    is.character(x) &&
      length(x) == 1 &&
      !is.na(x) &&
      grepl("^[a-z0-9_]+$", x)
  )
}

# The name of one simulation, sim_<kkkk>, in the names of its files and
# its analyses.
sim_folder <- function(sim) {
  return(sprintf("sim_%04d", sim))
}
