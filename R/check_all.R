# check_all(): the one check of a project, with the rules of pbn, writeit and checkit
# in one run of checkit::check_folder().

#' Check a project against the rules of pbn, writeit and checkit
#'
#' `check_all()` checks the project folder `home` in one call of
#' [checkit::check_folder()], and prints one line for each finding. In a session that is
#' not interactive, it quits R with status 1 when a rule fails.
#'
#' @param home The project folder. It MUST hold the file `pbn.yml`.
#' @details
#' It runs the 18 rules of pbn below, then the 31 rules of [writeit::writeit_rules()], then
#' the 12 rules of [checkit::general_rules()], each rule once. The help pages of writeit
#' and checkit give the details of their rules. [rules()] prints all 61 rules.
#'
#' The first line names the rule set of `pbn.yml`, and counts its changes and its allowed
#' paths. Each finding prints `PASS|WARN|FAIL|SKIP|OFF  <rule>  <detail>`. The detail of a
#' WARN or a FAIL ends with `Fix:` and the change that removes the finding. SKIP means that
#' the project does not have what the rule reads, such as a draft. A count line comes
#' last.
#'
#' @section The files that the rules read:
#' - In a git repository, the files that git tracks or does not ignore. Otherwise, the
#'   files on the disk. The rules on results, blocks and output read the disk in both
#'   cases, because git ignores the results of fake data.
#' - The rules on code read the `.R` files of the newest version, and those directly in
#'   `manuscript/`. The newest version is the `vNNN` with the largest `NNN`. They do not
#'   read `vNNN_one_file.R` of [to_one_file()], `adhoc/` or an older version.
#' - `frozen_versions_unchanged` reads the files that each `vNNN.frozen.md5` of
#'   [freeze_version()] and each manifest of [writeit::freeze_built()] covers. Each version
#'   but the newest needs its manifest.
#' - No rule reads the folder `archive/`. Move an old version there. No rule reads
#'   the articles that pbn writes into `docs/` either, see [initialize_project()].
#'
#' `results_pbn`, `results_contract`, `results_current`, `check_blocks` and
#' `drawings_current` read each scenario folder `results/vNNN/<scenario>/` of the newest
#' version, and the folder that the newest draft reads:
#' - Each folder needs its `results.qs2` and its `blocks.qs2`. So a project with results
#'   needs `manuscript/blocks.R`.
#' - The folder `real/` of a one-file version with `blocks.qs2` and without `results.qs2`
#'   holds the blocks from the server. There, the rules check the stamp of the blocks.
#' - The three rules on results fail when `run.md` names a run on real data and there are
#'   no real results. Results from fake real data are no real results.
#' - `drawings_current` reads each scenario whose manifest has `output` `TRUE`, also when
#'   its folder `output/` is gone. These are the scenarios that [make_outputs()] draws.
#'   It also reads each other scenario with output of an earlier run, so an old figure or
#'   table fails there too.
#'
#' Each other rule on the manuscript reads the scenario that the newest draft shows.
#'
#' @section The rules of pbn:
#' - `run_script_initialises` (FAIL): the newest `vNNN_run.R` has no call
#'   `pbn::initialize_project()` whose `version` argument is the string `"vNNN"`. A call
#'   with an argument that [initialize_project()] does not have does not count, and the
#'   detail names that argument.
#' - `version_items_complete` (FAIL): a `vNNN_run.R` has no `vNNN_functions/`, or the
#'   reverse.
#' - `unknown_path` (WARN): the house layout does not name a path. The rule reads the top
#'   level, `results/`, the files directly in `results/vNNN/`, the folders of `manuscript/`
#'   and the content of `manuscript/manual/`. A top-level dotfile and a top-level
#'   `*.Rproj` file are never unknown.
#' - `no_cross_version_reads` (FAIL): a string constant of the run script or of an `.R`
#'   file at the top of the functions folder names another version, an item of it or the
#'   folder `adhoc/`. The rule splits each string at `/` and `\`, and compares each part:
#'   - `"v001"`, `"../v001_functions/get_data.R"` and `"adhoc/helpers.R"` fail in version
#'     `v002`.
#'   - the own version, a column such as `"v001_age"`, `"v10"`, and a part with more words
#'     pass. The rule misses a string that `paste0()` builds.
#' - `no_local_copy_of_pbn_function` (FAIL): an `.R` file of the functions folder defines a
#'   function with the name of a pbn export. The one exception is `get_data`.
#' - `agents_points_to_rules` (FAIL): `AGENTS.md` does not hold this line. A line break or
#'   a run of spaces counts as one space.
#'
#'   ``Before you write code, run `Rscript -e 'pbn::rules()'`, and before you report, run `Rscript -e 'pbn::check_all()'`.``
#' - `pbn_yml_committed` (WARN): in a git repository, `pbn.yml` differs from the last
#'   commit. A person decides a change to `pbn.yml`, and the commit records the decision.
#' - `readme_and_changelog` (FAIL): `README.md` or `CHANGELOG.md` is missing, or
#'   `CHANGELOG.md` lacks one of these:
#'   - a section `## vNNN` for each version, and for each version of a file
#'     `manuscript/manual/vNNN_mKK_<INITIALS>.docx`.
#'   - a section `## vNNN_mKK` for each draft `manuscript/built/vNNN_mKK/`.
#'   - the name of each file `manuscript/manual/vNNN_mKK_<INITIALS>.docx`, in the section
#'     of its version or of its draft.
#' - `results_pbn` (FAIL, locked): the part of the check of the results that writeit does
#'   not have.
#'   - The exclusion table and the elements that [save_results()] adds to the manifest are
#'     valid. In a stack, no element has one value for each row of the data of a
#'     simulation.
#'   - `results_gitexclude.qs2` holds exactly the kinds that the manifest names. The same
#'     holds for each `sim_NNNN_gitexclude.qs2`.
#'   - The run script has the md5 `run_script_md5` of the manifest, and no file of the
#'     functions folder came or went.
#'   - Each data file of the real results is that of `data_files` of the manifest, in the
#'     folders that the run script gives. Another size fails. For a file with another
#'     modification time, `check_all()` computes the md5, and another md5 fails. So a copy
#'     with the same content passes. This holds for each file that is on this computer,
#'     also in a clone. A file that went fails too, when another file of its
#'     folder is still there. `.gitkeep` and each file that git tracks do not count as
#'     another file, because a clone has them without the data. No rule sees a new data
#'     file before the next run.
#' - `data_file_times` (WARN): a data file of the real results has another modification
#'   time and the same size. No md5 shows whether its content changed. The results of
#'   an older pbn than 2027.1.4 hold none, and R cannot compute one of a file that it
#'   cannot read. An empty file gives no finding. In a one-file version, this rule and `results_pbn` compare the fake data of
#'   `results/vNNN/fake/`. Data files that are not there give no finding when their
#'   folder is absent, as in a clone, and the PASS line names the folder. So does a folder whose path is no string in the run script.
#' - `scenario_checks` (FAIL): a `check.csv` of the newest version has a value of `pass`
#'   that is not `TRUE`, no assertion, or no column `pass` that R can read.
#' - `estimates_checked` (FAIL): for an analysis kind without `control = TRUE`, no assertion
#'   of a fake scenario fails when [save_results()] changes the numbers of the kind. One
#'   scenario that checks it is enough. The section The test of the assertions of
#'   [save_results()] describes the test.
#'   - The parameter `without_check` is a map from a kind to the written reason why no
#'     assertion checks it. An empty reason stops `check_all()`. A kind that the newest
#'     version does not have fails, also when there are real results only.
#'   - The rule gives SKIP without results of a fake scenario, and when an older pbn made
#'     the results of one or more. For a kind that no scenario checks, it also gives SKIP
#'     when an assertion of a scenario failed.
#' - `fake_displays` (FAIL): `manuscript/blocks.R` declares a figure or a table, and no
#'   results folder of fake data has an `output/` of [make_outputs()]. The folder `fake/`
#'   of a one-file version counts. `drawings_current` checks that the output is complete and
#'   new. The rule gives SKIP without results of fake data. A clone and a run of the scenario
#'   `real` alone look the same here. [verify()] fails such a run when a fake scenario has
#'   its `expect_` function.
#' - `fake_data_names` (FAIL, locked): in `results/vNNN/<scenario>/output/`, the name of a
#'   file of fake values does not start with `fake_data_`. Any other file with such a name
#'   fails too. `fake` of the stamp of `blocks.qs2` decides, or else `fake` of the manifest.
#'   The files of a [writeit::external()] and the copies in `manuscript/built/` do not
#'   count.
#' - `real_results_are_fake` (WARN): `results/vNNN/real/results.qs2` comes from a run with
#'   `fake_real_data = TRUE` of [initialize_project()].
#' - `real_folder_from_server` (FAIL): in a one-file version, `results/vNNN/real/` holds
#'   something other than `export_blocks.txt`, the files that [import_blocks()] writes and
#'   the output of [make_outputs()].
#' - `built_reads_source` (FAIL): the newest draft reads its numbers past the check of
#'   [writeit::writeit_rules()]. The rule reads the text of the `.qmd`, `.Rmd` and `.R` files
#'   of `resources/`, at any depth and hidden files too, and a comment counts:
#'   - The text `read_results` fails. [read_results()] reads a results file, and nothing in
#'     the draft shows whether its numbers are fake.
#'   - In a one-file version with the `real/blocks.qs2` of [import_blocks()], one piece of
#'     text of a `.qmd` or `.R` file MUST be `../../../../results/vNNN/real/blocks.qs2`. Each
#'     other piece that holds `.qs2` fails. So does a draft on blocks from pages of fake
#'     data.
#' - `no_nonum_outputs` (FAIL, locked): the name of an output file, after `fake_data_`, or
#'   of a sheet of an `.xlsx` output starts with `nonum_`, in any case.
#'
#' @section The file pbn.yml:
#' The smallest `pbn.yml` is one line, which names the one rule set of pbn:
#'
#' ```yaml
#' extends: pbn_2026_12_22
#' ```
#'
#' To read the set, with each parameter, run
#' `readLines(system.file("rules", "pbn_2026_12_22.yml", package = "pbn"))`.
#'
#' The key `rules` MAY change the level of a rule, `fail`, `warn` or `off`, or a parameter.
#' The key `allow` MAY list paths for each rule. The key `ignore` MAY list top-level
#' folders that only the locked rules read. It cannot name a folder of the layout.
#' [checkit::folder_findings()] gives the details. This `pbn.yml` uses each key:
#'
#' ```yaml
#' extends: pbn_2026_12_22
#' rules:
#'   cyclomatic_complexity: {limit: 25}
#'   unknown_path: off
#'   estimates_checked:
#'     without_check:
#'       table1: "It describes the cohort, and holds no estimate."
#' allow:
#'   lower_case_names: [adhoc/Old_notes.txt, adhoc/Drafts/]
#' ignore: [old_work/]
#' ```
#'
#' pbn decides these parameters of the rules of writeit itself, and `pbn.yml` cannot set
#' them: the paths of the results, the blocks, the output and the drafts, the patterns of
#' their versions, and `blocks_only`. The error names the parameter.
#'
#' `pbn.yml` cannot change the level of a locked rule or allow a path for it. The locked
#' rules are `results_pbn`, `fake_data_names`, `no_nonum_outputs`, `results_contract` and
#' `gitexclude_not_tracked`. `check_all()` and [initialize_project()] stop on an error in
#' `pbn.yml` before any rule runs, with a message that names the key.
#' @return Invisibly, a data.frame of the findings with the columns `rule`, `status`,
#'   `path` and `detail`.
#' @examples
#' home <- file.path(tempdir(), "pbn_check_example")
#' dir.create(file.path(home, "v001_functions"), recursive = TRUE)
#' writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
#' writeLines(
#'   'pbn::initialize_project(version = "v001", home = ".", folders = c(main = "x"))',
#'   file.path(home, "v001_run.R")
#' )
#' file.copy(system.file("templates", "AGENTS.md", package = "pbn"), home)
#' writeLines("# A fake project", file.path(home, "README.md"))
#' writeLines(c("# Changelog", "", "## v001"), file.path(home, "CHANGELOG.md"))
#' found <- pbn::check_all(home)
#' table(found$status)
#'
#' unlink(home, recursive = TRUE)
#' @family checks
#' @export
check_all <- function(home = ".") {
  write_docs(home)
  return(invisible(run_checks(home, quit = TRUE)))
}

# The one name of the file with the rules of a project.
rules_file <- "pbn.yml"

# The name of the rule set of pbn, the file inst/rules/<name>.yml.
pbn_set <- "pbn_2026_12_22"

# The pattern of the name of a rule set of pbn.
pbn_set_pattern <- "^pbn_([0-9]{4})_([0-9]{2})_([0-9]{2})$"

# The one line of a new pbn.yml.
starter_line <- function() {
  return(paste0("extends: ", pbn_set))
}

# The arguments of checkit::rules() for the project in `home`. `rules` is the registry.
config_arguments <- function(home, rules = all_rules()) {
  return(list(
    home,
    config = rules_file,
    rules = rules,
    sets = system.file("rules", package = "pbn"),
    messages = list(
      program = "pbn",
      version = as.character(utils::packageVersion("pbn")),
      check_function = "pbn::check_all()",
      help = "?pbn::check_all",
      starter_line = starter_line()
    ),
    set_pattern = pbn_set_pattern,
    reserved_ignore = function(set) return(layout_patterns())
  ))
}

# The one call of the runner of checkit in pbn. With `quit` TRUE it prints each finding,
# quits a session that is not interactive after a FAIL, and returns the findings, as
# check_all() does. Without it, it returns the findings only, so verify() can print its
# verdict before it quits.
run_checks <- function(
  home,
  quit = FALSE,
  rules = all_rules(),
  scope = pbn_scope
) {
  run <- if (quit) checkit::check_folder else checkit::folder_findings
  args <- c(config_arguments(home, rules), list(scope = scope))
  return(do.call(run, args))
}

# The findings of loc_per_file for the .R files `files` of the project in `home`, at
# the level, the limit and the section allow of pbn.yml. Each other rule does nothing,
# so checkit reads the whole pbn.yml and stops on each error in it.
config_findings <- function(home, files = character(0)) {
  rules <- all_rules()
  for (name in setdiff(names(rules), "loc_per_file")) {
    rules[[name]]$fn <- function(path, files, ...) return(bind_rows(list()))
  }
  found <- run_checks(home, rules = rules, scope = function(path, ignore) {
    return(list(code = files))
  })
  return(found[found$rule == "loc_per_file", , drop = FALSE])
}

# Stops when a file that org sources from `<version>_functions/` in `home` is a FAIL
# of loc_per_file under pbn.yml, and on each error in pbn.yml. The files are the .R
# files at the top of the folder, hidden files too: org sources no subfolder.
# initialize_project() then gives org max_loc_per_file = Inf.
stop_on_long_files <- function(home, version) {
  folder <- paste0(version, "_functions")
  files <- file.path(
    folder,
    list.files(file.path(home, folder), pattern = "\\.[rR]$", all.files = TRUE)
  )
  files <- files[!dir.exists(file.path(home, files))]
  found <- config_findings(home, files)
  fail <- found[found$status == "FAIL", , drop = FALSE]
  if (nrow(fail) == 0) {
    return(invisible(NULL))
  }
  stop(
    "These files of ",
    folder,
    "/ fail the rule loc_per_file of pbn.yml, so the project does not ",
    "start:\n",
    paste0("  ", sub("\\. Fix: .*$", "", fail$detail), collapse = "\n"),
    "\nSplit each file. A file that MUST stay long needs its path under ",
    "allow: loc_per_file: in pbn.yml, for example allow: {loc_per_file: [",
    fail$path[1],
    "]}.",
    call. = FALSE
  )
}

# The entries of the key allow of the pbn.yml in `home`, as a data.frame with the
# columns `rule`, `path`, without a final /, and `written`, as pbn.yml writes it.
# checkit checks the file first.
allowed_paths <- function(home) {
  config_findings(home)
  text <- readLines(
    file.path(home, rules_file),
    warn = FALSE,
    encoding = "UTF-8"
  )
  allow <- yaml::yaml.load(paste(text, collapse = "\n"))[["allow"]]
  written <- lapply(allow, function(x) return(as.character(unlist(x))))
  written <- unlist(unname(written))
  return(data.frame(
    rule = rep(as.character(names(allow)), lengths(allow)),
    path = sub("/$", "", as.character(written)),
    written = as.character(written)
  ))
}
