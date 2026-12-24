#' Save the results of a run
#'
#' `save_results()` writes one results object for each scenario and
#' simulation of a run, and stacks the simulations. It checks the fake
#' scenarios with their `expect_` functions, and writes no results file when
#' an object fails [writeit::check_results()].
#'
#' @param r The value of [run_plan()] for the plan `p`.
#' @param p The plan, with data from [add_data()] and analyses from
#'   [add_analyses()].
#' @param scenarios The scenarios of the run, from [scenarios()]. They MUST
#'   be the scenarios of the analyses of `p`.
#' @param gitexclude `NULL`, or the names of the analysis kinds whose
#'   results hold data for each person. See the section Two files.
#' @details
#' Call [initialize_project()] first. For each scenario and simulation,
#' `save_results()` builds one results object, a named list. [read_results()]
#' gives its element `manifest` first. When a data function returned a
#' `cohort::CohortPipeline`, the next element is `exclusions`, the exclusion
#' tables of the cohorts row-bound in the order of [add_data()]. The column
#' `data` names the data of each row. The section A cohort as the data of
#' [add_data()] gives the columns. A plan without a cohort has no element
#' `exclusions`. Then comes one element for each analysis kind of
#' [add_analyses()], under the kind name and in the order of the calls. The
#' scenario `"real"` has no element of a kind with `control = TRUE`. The
#' element of a kind holds the values of its analyses for that scenario and
#' simulation, in the order of the plan:
#' - When each value is a data.frame, the element is the values row-bound.
#'   Each extra dimension of the kind comes first as a column, unless the
#'   data.frame has a column of that name already. A data.table stays a
#'   data.table. A kind without extra dimensions has the data.frame of its one
#'   analysis.
#' - When each value is a list of data.frames with the same names, each name
#'   once, the element is a named list with these names. Each of its data.frames is the data.frames of that name
#'   row-bound, with the rule of a data.frame above. An example is
#'   `results$sem$estimates` and `results$sem$fit`.
#' - Otherwise, a kind without extra dimensions has the value of its one
#'   analysis.
#' - Otherwise, the element is a named list with one entry for each
#'   analysis. Each name is `<name>__<i>`, the analysis name without the
#'   scenario and the simulation. So the names are the same in each
#'   simulation. [add_analyses()] gives the order of `<i>`.
#'
#' [writeit::write_results()] writes each results file with its `manifest`. Its
#' help page gives the elements `writer`, `r_version`, `packages`, `run_date`,
#' `version`, `source_md5` and `data_files`. `save_results()` adds these rules:
#' - `packages` also holds the packages loaded on a worker of [run_plan()] at
#'   the end of the run. An example is the package of a model. With 2 or more
#'   workers, this R session also loads doFuture and the packages that it
#'   imports, such as future, so the list then holds these too.
#' - `source_md5` has the md5 of each file in `<version>_functions/` at any
#'   depth, also a file that is not an `.R` file. The names are the paths
#'   relative to `home`. [initialize_project()] computes the md5 before it sources the
#'   files. No file of `manuscript/` is in it, so a change of a block or a
#'   figure keeps the results current.
#' - `data_files` is there for the scenario `"real"` only. It is the
#'   fingerprint of the files under the folders of `folders` of
#'   [initialize_project()] when [run_plan()] started. It is a data.frame with
#'   the columns `file`, `size`, `mtime` and `md5`. Each `file` is
#'   `<folder name>/<path in the folder>`, for example `main/sub/d.csv`, and
#'   never the path of the folder. The section The fingerprint of the data of [initialize_project()] gives the
#'   rules. So the manifest names the data that the run read, also after a
#'   change of a file since [initialize_project()]. The same files in another
#'   place, with the same modification times, give the same manifest.
#'   `save_results()` stops for `"real"` when a folder did not exist when
#'   [initialize_project()] ran.
#'
#' `save_results()` gives these elements as `manifest_extra`:
#' - `pbn_version`, `scenario`, `sim` and `sims`.
#' - `fake`, `TRUE` for each fake scenario and for real results from fake real
#'   data, see `fake_real_data` of [initialize_project()], and `FALSE` otherwise. The stamp of the blocks takes it.
#' - `output`, `TRUE` when [make_outputs()] draws the scenario: `real`, and each scenario
#'   with `output` `TRUE` in `CFG$scenarios`.
#' - `run_script_md5`, the md5 of `<version>_run.R` without the paths of the
#'   server, see [initialize_project()]. It is not a part of `source_md5`,
#'   because writeit compares the md5 of the bytes. `save_results()` stops when
#'   `<version>_run.R` did not exist.
#' - `settings`, the named list of the setting columns of the scenario. It is
#'   an empty list when there are none.
#' - For the scenario `"real"` only, `failed_fake_checks`, a character
#'   vector. It holds each fake scenario of the same call of
#'   `save_results()` with a failed assertion, in the order of `scenarios`.
#'   It is empty when each one passed, or when `scenarios` has no fake
#'   scenario.
#'   [read_results()] stops on real results where it is not empty.
#' - For a fake scenario only, `fake_md5`, one md5 of the code of the data
#'   functions of [add_data()], without their source references. The code
#'   is each `fn`, each step of the steps form, and each function of the
#'   functions folder that `fn` or a step calls. A function counts also when
#'   another such function calls it. These are the functions of the cache
#'   key of `add_data(cache = TRUE)`.
#' - For a fake scenario only, `estimates_checked`, in `results.qs2`. It is a named
#'   character vector with one element for each analysis kind without `control = TRUE`.
#'   See the section The test of the assertions.
#' - `n_rows_data`, a named integer vector with the number of rows of each
#'   data element. A list of data.frames with one number of rows, for
#'   example a list of imputed data sets, has the rows of one of them. Each
#'   other element that is not a data.frame has `NA`.
#' - `n_rows_lists`, a named list with one entry for each data element that
#'   is a list of data.frames with 2 or more numbers of rows. The entry is
#'   an integer vector with the rows of each data.frame, in the order of the
#'   list. Such an element has `NA` in `n_rows_data`. The list is empty when
#'   no data element is such a list. The rule `no_row_per_person` checks
#'   each of these numbers. The
#'   analysis `<scenario>__sim_<kkkk>__pbn_n_rows` of [add_analyses()] counts
#'   them where the data is, also on a worker. The rule `no_row_per_person`
#'   reads it.
#' - `n_rows_before_exclusions`, a named integer vector with the number of
#'   rows given to the cohort of each data element, or `NA` for data without
#'   a cohort. `no_row_per_person` reads it too.
#' - `n_rows_after_exclusions`, the same for the rows after the exclusions:
#'   `n_after` of the last step of the exclusion table. It has a number also
#'   when `n_rows_data` is `NA`, for example for a `mids` object.
#' - `analyses`, a data.frame with the columns `analysis`, `control` and
#'   `file`: the analysis kinds in the object, and the file of each,
#'   `"results.qs2"` or `"results_gitexclude.qs2"`.
#' - `data_cache`, a data.frame with one row for each data element of
#'   [add_data()] and the columns `data`, `cache`, `from_cache` and
#'   `cache_key`. `cache` is the argument of [add_data()]. `from_cache` is
#'   `TRUE` when [run_plan()] read the data from the cache. `cache_key` is the
#'   md5 of the cache key, or `NA` without a cache.
#'
#' `save_results()` does these steps in this order. It stops at the first step
#' that fails:
#' 1. It checks its arguments. It stops when `r` has no stamp of
#'    [run_plan()] for `p`. It stops when the settings of `scenarios` are not
#'    the settings in the argsets of `p`. It stops when a fake scenario has no function
#'    `expect_<scenario>(results)` in the environment of
#'    [initialize_project()], or when an analysis of `r` failed. In a git
#'    repository, it stops when git does not ignore each file that it would
#'    write into a folder `sims_gitexclude/`. The error names the first 3 of
#'    the files that git does not ignore. It writes no results file then,
#'    and it writes the run log with its error.
#' 2. It builds every results object, and the stacked object of each scenario
#'    with more than 1 simulation. It checks each with [writeit::check_results()].
#'    It also checks the manifest and the exclusion table with rules of pbn. On
#'    a failure, it prints each failed rule with `cat()`, writes no results
#'    file and stops.
#' 3. When `scenarios` holds `"real"`, it first replaces the `check.csv`
#'    of `"real"` with one failed assertion, `not checked yet`. So
#'    [read_results()] refuses the real results of an earlier run, also when
#'    `save_results()` stops before it writes `"real"`. It does steps 3 and
#'    4 for the fake scenarios first, and then for `"real"`. So the manifest
#'    of the real results records each fake scenario of the same run with a
#'    failed assertion. The element `failed_fake_checks` holds them. For
#'    each scenario, it replaces `check.csv` with one failed assertion,
#'    `not checked yet`, so that [read_results()] refuses the new results
#'    until step 4 checks them. It leaves the folder `output/` of an
#'    earlier run as it is. [make_outputs()] then writes only the files whose values
#'    or code changed, so a run with the same values leaves a draft current. Without
#'    [make_outputs()], the rule `drawings_current` of [check_all()] fails each old file.
#'    The section Output of the run log then says that this run made no
#'    output, until [make_outputs()] runs. Then it writes the files of the
#'    section The files. The files of the scenarios that are not in
#'    `scenarios` stay as they are.
#' 4. For each scenario with a function `expect_<scenario>()`, it calls that
#'    function on the results of the scenario. `expect_real()` is optional.
#'    The function MUST return a data.frame with at least one row and the
#'    columns `assertion`, `expected`, `observed` and `pass`.
#'    `save_results()` writes it to `results/<version>/<scenario>/check.csv`
#'    and prints it. For `"real"` without `expect_real()`, it deletes
#'    `check.csv`. An error, zero rows or another shape is one failed
#'    assertion. A change of an object of the functions folder in place, for
#'    example `CFG`, adds one failed assertion that names the first element
#'    that changed. The section on these objects in [add_analyses()] gives
#'    the rules. This rule is the same for `expect_real()` and for the fake
#'    scenarios. `save_results()` writes `check.csv` to a temporary file in
#'    the same folder and renames it, so a reader never sees a part of it.
#' 5. It writes the run log `results/<version>/run.md`, also after a stop in
#'    step 2, 3 or 4. The section The run log gives its content.
#' 6. After every scenario, it stops when a value of `pass` is not `TRUE`.
#'    It prints each failed assertion in full with `cat()`, because R cuts an
#'    error message at 1000 bytes by default. The error gives the number of
#'    failed assertions, their scenarios and the path of `check.csv`. The
#'    files stay, so that you can find the fault, and [read_results()] stops
#'    on them until the assertions pass.
#' 7. It writes `results/<version>/<scenario>/blocks.qs2` of each scenario of
#'    `scenarios` with [writeit::make_blocks()]. It stops when the project has no
#'    `manuscript/blocks.R`. The results files of step 3 then stay. The results file of simulation
#'    1 serves to make, to check and to draw the blocks. That file is
#'    `results.qs2` for a scenario with 1 simulation, and
#'    `sims_gitexclude/sim_0001.qs2` for more. A block does not get the kinds
#'    of `gitexclude`. When a block fails on one scenario, it stops with the
#'    name of the block and of the scenario. No scenario of the call then keeps a
#'    `blocks.qs2`. So a block MUST work on the results of each fake scenario
#'    too. The run log of step 5 does not record this step.
#' @section The test of the assertions:
#' After each assertion of a fake scenario passed, `save_results()` tests whether they check
#' each analysis kind. For one kind at a time, it changes numbers of the kind to 1.5 times
#' the number, plus 1. When a column of the kind holds a number that is not whole, only such
#' columns change. So a check of a year or of the number of a group is no check of an
#' estimate. Otherwise each column of numbers changes. A matrix with names of its columns
#' counts as a table. Another matrix, and an array with more dimensions, count as one column.
#' It then calls `expect_<scenario>()` again on these results:
#' - `checked`: an assertion failed or stopped, so a wrong number of this kind fails.
#' - `not_checked`: each assertion still passed. A check of the number of rows or of the
#'   names of the columns gives this too. So does a wide limit, such as `estimate > 0`. A
#'   function that fails when pbn calls it again on the same results checks no kind.
#' - `no_number`: the kind holds no number to change, for example only text or dates. The
#'   rule `estimates_checked` treats it as not checked.
#' - `not_run`: an assertion failed before the test, so there was no test.
#'
#' The test does not show that an expected value is right. It leaves the columns `sim` and
#' those of the extra dimensions as they are. In a kind with whole numbers only, a year
#' changes with the counts, so a check of the year counts as a check.
#'
#' When another column has decimals, an estimate that is a whole number in each row stays
#' too. An example is `estimate = 2` beside `se = 0.4`. An assertion on that estimate
#' alone is then `not_checked` in this scenario. Plant a value with decimals, or add an
#' assertion on the other column.
#'
#' The changed results stay in memory. The test changes no result, no `check.csv` and no
#' object of the functions folder, and the run date stays. It adds one call of the function
#' for each kind, and one last call on the results of the run. These calls have limits:
#' - An `expect_` function SHOULD NOT write a file, because each call writes it again. A log
#'   that it appends to then holds changed numbers.
#' - The output, the messages and the warnings of R do not show. The output of another
#'   program that the function starts, for example with [system2()], can show a changed
#'   number.
#' - `.Random.seed` is the same after the test. With `RNGkind(normal.kind = "Box-Muller")`,
#'   R also keeps a second normal value, and the test can use it. A later `expect_` function
#'   or block that draws a normal value can then get another one. No result changes.
#'
#' The rule `estimates_checked` of [check_all()] fails a kind that no fake scenario checks.
#' @section The run log:
#' [run_plan()] replaces the run log at its start with a short log that says
#' that the run has not finished. A run that ends before the next log, for
#' example when R stops, leaves that log. [run_plan()] also writes the full
#' log when it stops on failed analyses, and [make_outputs()] adds its files
#' to it in the same R session. Each run replaces the file, and carries its
#' section `History` forward. The log is GitHub-flavoured Markdown in ASCII,
#' with these sections in this order:
#' - `When`: the date and the time of the start of the run.
#' - `Run`: the result in one sentence and the scenarios of the run. Then the
#'   run date of each other scenario on the disk, from its manifest. Then the
#'   versions of R, pbn, plnr and cohort, the number of the other packages,
#'   and the number of workers. The manifest of each results file lists the
#'   other packages.
#' - `Failures`, only after a failure: the failed analyses with their errors,
#'   the number of analyses that did not run after the stop of the run, the
#'   failed assertions, and the failed rules of [writeit::check_results()].
#' - `Scenarios`: the simulations and the analyses of each scenario.
#' - `Data`: the cache and the rows of each data element.
#' - `Exclusions`: the exclusion table of simulation 1 of each scenario. A
#'   cohort without an exclusion step gets one sentence instead.
#' - `Assertions`: the count for each scenario, and its assertions. For more
#'   than 30 assertions, the failed ones only.
#' - `Output` and `Files`: the files of [make_outputs()] and the number of
#'   warnings for each scenario, without their text.
#'   Then the results files, with their sizes.
#' - `Timings`: seconds on the clock. The wall seconds of each step of the
#'   main session, and of each scenario. Then the calls of each data step and
#'   analysis kind of each scenario, with the median and the maximum seconds
#'   of one call. The share gives its part of the seconds of all data steps
#'   and analyses.
#' - `History`: one line for each run of this version, oldest first. Each
#'   line gives the start and the result in a few words. It also gives the
#'   scenarios, the workers, the wall seconds of `run_plan()`,
#'   `save_results()` and [make_outputs()], and the version of pbn.
#'
#' The log holds counts, exclusion tables and the rows of `check.csv`. It
#' never holds the text of an error, because an error message can hold a
#' value of the data. These errors get a number in the log:
#' - the error of each failed analysis or data step, one number for each
#'   message,
#' - the error of an `expect_` function that stopped,
#' - the detail of each failed rule of [writeit::check_results()], which can quote a
#'   name of the project,
#' - the error of `save_results()` itself, also in the checks of its
#'   arguments,
#' - the error of [make_outputs()].
#'
#' The file `results/<version>/run_errors_gitexclude.md` holds the full text
#' of each error under its number. In a git repository, pbn writes it only
#' when git ignores it, as the line `*gitexclude*` of `.gitignore` does.
#' Otherwise the log says that the file is missing. Each run deletes the old
#' file, and pbn writes it only when the run has an error.
#'
#' A project string outside a table, for example a file name of
#' [make_outputs()], is on one line as a code span. A string in a table cell
#' is on one line too. So a line end in a string cannot start a heading or a
#' list item.
#'
#' Only the sections `When`, `Timings` and `History` change in every run. Two
#' runs of the same code on one day, with the same data and cache, give the
#' same other lines. So put `run.md` in git, and `git diff` shows the real
#' changes of a run.
#'
#' pbn measures each time with `proc.time()` in the R session that does the
#' work, also on a worker. A data step gets the time of its function. Data
#' from the cache gets the time of the read. An analysis gets the time of its
#' action function. Each one also records the time of the clock of the
#' computer at its end. A scenario runs from the start of its first data step
#' or analysis to the end of its last one. All workers run on this computer,
#' so their clocks are one clock. With workers, the scenarios overlap, so
#' their seconds do not add up to those of `run_plan()`. No timing goes to
#' the value of [run_plan()], a results file, `check.csv` or a cache key.
#'
#' The history is in `run.md` only. The log at the start of [run_plan()]
#' adds the line "did not finish" for the run. The full log replaces that
#' line, so each run has one line. A run that R stops keeps its line "did not
#' finish". pbn reads the history from the `run.md` on the disk. When it
#' cannot read a line, for example after a hand edit, it leaves the line out
#' and prints one line. The run goes on. A deleted `run.md` starts the
#' history again.
#' @section The files:
#' With the `.gitignore` of [create_project()], git tracks the folder `real/`, and
#' no result of a fake scenario. It never tracks the results of each simulation. These
#' are the files of
#' `results/<version>/<scenario>/`. In a one-file project, the folder of
#' `"real"` is `results/<version>/fake/`, see the section The folder fake/ of
#' [initialize_project()]:
#'
#' ```
#' blocks.qs2                 the values of the blocks, on simulation 1
#' check.csv                  the assertions of expect_<scenario>()
#' results.qs2                the results, stacked for more than 1 simulation
#' results_gitexclude.qs2     the kinds of `gitexclude`, stacked the same way
#' sims_gitexclude/           only for more than 1 simulation
#'   sim_<kkkk>.qs2           the results of simulation <kkkk>
#'   sim_<kkkk>_gitexclude.qs2  the kinds of `gitexclude` of simulation <kkkk>
#' ```
#'
#' A scenario with 1 simulation has no folder `sims_gitexclude/`. Its
#' `results.qs2` is the results object of its one simulation. For more
#' simulations, `results.qs2` holds the simulations stacked, with the rules
#' of the section Stacking. The name of `sims_gitexclude/` holds
#' `gitexclude`, so the line `*gitexclude*` of `.gitignore` keeps it out of
#' git. A clone of the repository thus has no results of one simulation.
#' [read_results()] with `sim` reads them.
#'
#' Before it writes a scenario, `save_results()` deletes each file in its
#' `sims_gitexclude/`, and prints one line when there was one. So no
#' simulation of an earlier run stays, for example after `sims` became
#' smaller. For a scenario that now has 1 simulation, it deletes the folder.
#'
#' Before it writes a scenario, `save_results()` also deletes its
#' `blocks.qs2`. So a call that stops before step 7 leaves no values of the
#' blocks of an earlier run beside the new results.
#'
#' `save_results()` stops when a file or a folder that it deletes is still
#' there afterwards, for example because another program holds it open on
#' Windows. The error names the file.
#' @section Stacking:
#' The stacked results hold every element of the results of simulation 1,
#' in the same order. These rules apply at each depth:
#' - A data.frame gets a first column `sim`, and the rows of the simulations
#'   in order. It keeps the class of simulation 1, so a data.table stays a
#'   data.table.
#' - A list is stacked element by element, and pbn matches the elements by
#'   name. So each element of a list MUST have its own name.
#' - Each other element becomes a list with one entry for each simulation,
#'   named `sim_0001`, `sim_0002` and so on. This includes an atomic vector,
#'   a matrix, a factor, a date and `NULL`.
#'
#' Stacking stops when two simulations differ in the structure at one path,
#' and the error names the path and the two simulations. It also stops on a
#' data.frame with a column `sim`, because pbn adds that column.
#'
#' The `manifest` is that of simulation 1. In it, `sim` and `n_rows_data`
#' are `NA`, `sims` is the number of simulations, and `stacked` is `TRUE`.
#' The columns `from_cache` and `cache_key` of `data_cache` are `NA`. The
#' counts `n_rows_before_exclusions` and `n_rows_after_exclusions` are `NA`
#' too, and `n_rows_lists` is an empty list. The element `n_rows_by_sim`
#' holds the counts of each simulation. It is a data.frame with one row for
#' each simulation and data element. Its columns are `sim`, `data`,
#' `n_rows_data`, `n_rows_before_exclusions` and `n_rows_after_exclusions`.
#' Each data.frame of an entry of `n_rows_lists` adds a row with the `data`
#' `<element>[[i]]` and its rows in `n_rows_data`. The rule
#' `no_row_per_person` reads it.
#' @section Two files:
#' `save_results()` writes the results of the kinds in `gitexclude` to
#' `results_gitexclude.qs2`, beside `results.qs2`, and to
#' `sim_<kkkk>_gitexclude.qs2`, beside each `sim_<kkkk>.qs2`. The section The
#' files shows them. `results.qs2` and `sim_<kkkk>.qs2` hold `manifest`,
#' `exclusions` and every other kind. Use `gitexclude` for a
#' kind with fitted models, imputations or one row for each person. The
#' project's `.gitignore` MUST hold the line `*gitexclude*`, so that git
#' never tracks that file. [read_results()] reads both files.
#'
#' These rules apply:
#' - `save_results()` stops before it writes anything when a name in
#'   `gitexclude` is not an analysis kind of `p`.
#' - In a git repository, it also stops when git does not ignore
#'   `results_gitexclude.qs2`.
#' - The checks of the contract read `results.qs2` and `sim_<kkkk>.qs2`, and not
#'   the files of `gitexclude`.
#' - The simulations of the two files are stacked apart, with the rules of
#'   the section Stacking.
#' - Without kinds in `gitexclude`, `save_results()` deletes an old
#'   `results_gitexclude.qs2` of the scenario, and prints one line. The old
#'   `sim_<kkkk>_gitexclude.qs2` files go with the rest of
#'   `sims_gitexclude/`, see the section The files.
#' @return Invisibly, a data.frame of every assertion, with the columns
#'   `scenario`, `assertion`, `expected`, `observed` and `pass`.
#' @examples
#' home <- file.path(tempdir(), "pbn_save_example")
#' dir.create(file.path(home, "v001_functions"), recursive = TRUE)
#' dir.create(file.path(home, "data"))
#' writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
#' writeLines("# The run script.", file.path(home, "v001_run.R"))
#' writeLines(
#'   c(
#'     "CFG <- list(scenarios = data.frame(scenario = c('real', 'null'), sims = 1))",
#'     "expect_null <- function(results) {",
#'     "  data.frame(assertion = 'one row', expected = 1,",
#'     "    observed = nrow(results$means), pass = nrow(results$means) == 1)",
#'     "}"
#'   ),
#'   file.path(home, "v001_functions", "_cfg.R")
#' )
#' dir.create(file.path(home, "manuscript"))
#' writeLines(
#'   c(
#'     "blocks <- list(",
#'     "  means = writeit::block(",
#'     "    function(results) return(results$means[1, c('mean', 'sd')]),",
#'     "    format = 'mean_sd'",
#'     "  )",
#'     ")"
#'   ),
#'   file.path(home, "manuscript", "blocks.R")
#' )
#' env <- new.env()
#' pbn::initialize_project("v001", home, c(main = file.path(home, "data")), env = env)
#'
#' scenarios <- pbn::scenarios(env$CFG)
#' p <- plnr::Plan$new()
#' pbn::add_data(p, "d", fn = function(scenario, sim) {
#'   return(data.frame(x = stats::rnorm(5)))
#' })
#' pbn::add_analyses(p, scenarios, name = "means", fn = function(data, argset) {
#'   return(data.frame(mean = mean(data$d$x), sd = stats::sd(data$d$x)))
#' })
#' r <- pbn::run_plan(p)
#' pbn::save_results(r, p, scenarios)
#' names(pbn::read_results("v001", home = home))
#'
#' unlink(home, recursive = TRUE)
#' @family results
#' @seealso `vignette("pbn")`, which builds and runs a small fake project.
#' @export
save_results <- function(r, p, scenarios, gitexclude = NULL) {
  start <- proc.time()[["elapsed"]]
  check_state("save_results")
  # A stop in the checks of the arguments writes the run log as failed, so
  # run.md never keeps the result of an earlier run.
  info <- NULL
  failed <- tryCatch(
    {
      check_plan(p)
      table <- check_scenario_table(scenarios, "`scenarios`")
      info <- plan_info(p)
      check_run(r, p, info)
      gitexclude <- check_gitexclude(gitexclude, info, table)
      check_sims_ignored(table, gitexclude)
      index <- analysis_index(p, info)
      check_coverage(index, table, info)
      check_settings(index, table, info)
      check_inputs(table)
      NULL
    },
    error = function(e) return(e)
  )
  if (!is.null(failed)) {
    write_preflight_log(info, failed)
    stop(failed)
  }

  # From here on, save_results() writes the run log, also when it stops.
  done <- new.env(parent = emptyenv())
  done$seconds <- c(write = 0, contract = 0, expect = 0)
  checks <- tryCatch(
    save_steps(r, index, table, info, gitexclude, done),
    error = function(e) return(e)
  )
  run <- info$run
  if (is.null(run)) {
    run <- run_record(p, info, r, NULL, 1, start, Sys.time())
  }
  write_run_log(saved_log(run, table, done, checks, elapsed_since(start)))
  if (inherits(checks, "error")) {
    stop(checks)
  }
  stop_on_failed_checks(checks, state$results)
  save_blocks(table$scenario)
  return(invisible(checks))
}

# Steps 2 to 4 of save_results(): builds, checks and writes the results, and
# returns the assertions of the expect_ functions. The environment `done`
# gets the seconds of each part, the failed rules of contract_rows() and the
# assertions.
save_steps <- function(r, index, table, info, gitexclude, done) {
  # The fingerprint of the raw data that run_plan() read, from its stamp.
  stamp <- attr(r, "pbn_run", exact = TRUE)
  data_files <- stamp[["data_files"]]
  if (is.null(data_files)) {
    data_files <- state$data_files
  }
  start <- proc.time()[["elapsed"]]
  objects <- build_objects(r, index, table, info, gitexclude, data_files)
  done$seconds[["write"]] <- elapsed_since(start)
  start <- proc.time()[["elapsed"]]
  done$contract <- contract_failures(objects)
  done$seconds[["contract"]] <- elapsed_since(start)
  stop_on_contract(done$contract)
  # The fake scenarios come first, so that the manifest of the real results
  # records the fake scenarios of this run whose assertions did not pass.
  # read_results() refuses the real results of an earlier run from here
  # on, also when this call stops before it writes "real".
  if ("real" %in% table$scenario) {
    mark_not_checked(scenario_dir(state, "real"))
  }
  fakes <- table$scenario[table$scenario != "real"]
  checks <- write_and_check(objects, fakes, done, list(), info)
  if ("real" %in% table$scenario) {
    objects$real <- record_failed_fakes(objects$real, checks)
    checks <- write_and_check(objects, "real", done, checks, info)
  }
  checks <- checks[intersect(table$scenario, names(checks))]
  checks <- if (length(checks) == 0) {
    empty_checks()
  } else {
    do.call(rbind, unname(checks))
  }
  done$checks <- checks
  return(checks)
}

# Writes the results of the scenarios `scenarios`, then checks
# each with its expect_ function. Returns `checks`, the list of the
# assertions of each scenario, with these scenarios added. The results of a fake
# scenario also get the record of record_probe(). The environment
# `done` gets the seconds of the writes and of the checks.
write_and_check <- function(objects, scenarios, done, checks, info) {
  start <- proc.time()[["elapsed"]]
  for (s in scenarios) {
    write_scenario(objects[[s]], s)
  }
  done$seconds[["write"]] <- done$seconds[["write"]] + elapsed_since(start)
  start <- proc.time()[["elapsed"]]
  for (s in scenarios) {
    fn <- expect_function(s)
    if (!is.null(fn)) {
      seed <- random_state()
      checks[[s]] <- check_expectations(fn, s)
      if (s != "real") {
        passed <- all(checks[[s]]$pass %in% TRUE)
        record_probe(fn, s, passed, info, seed)
      }
    } else {
      # Only "real" MAY have no expect_ function.
      delete_paths(file.path(scenario_dir(state, s), "check.csv"))
    }
  }
  done$seconds[["expect"]] <- done$seconds[["expect"]] + elapsed_since(start)
  return(checks)
}

# The results `o` of "real" from build_objects(), with each fake scenario
# of `checks` with a failed assertion in manifest$failed_fake_checks of each
# simulation, in the order of `checks`.
record_failed_fakes <- function(o, checks) {
  failed <- names(checks)[vapply(
    checks,
    function(x) return(!all(x$pass %in% TRUE)),
    logical(1)
  )]
  failed <- as.character(failed)
  for (k in seq_along(o$runs)) {
    o$runs[[k]]$manifest$failed_fake_checks <- failed
  }
  if (!is.null(o$stacked)) {
    o$stacked$manifest$failed_fake_checks <- failed
  }
  return(o)
}

# Stops when the plan has no data or analysis of pbn, or when `r` is not the
# value of run_plan(p): other names, an analysis that pbn did not add, or a
# failed analysis.
check_run <- function(r, p, info) {
  if (is.null(info) || length(info$names) == 0 || length(info$data) == 0) {
    stop(
      "save_results() needs a plan with data from pbn::add_data() and ",
      "analyses from pbn::add_analyses().",
      call. = FALSE
    )
  }
  check_stamp(r, p, info)
  other <- setdiff(names(p$analyses), c(info$names, info$hidden))
  if (length(other) > 0) {
    stop(
      "pbn::add_analyses() did not add these analyses of the plan, so pbn ",
      "saved nothing: ",
      paste(other, collapse = ", "),
      call. = FALSE
    )
  }
  stop_on_failed(r)
  return(invisible(NULL))
}

# Stops when `r` is not a list with the analyses of `p` and the stamp that
# run_plan() gives the value of the plan `p`.
check_stamp <- function(r, p, info) {
  stamp <- attr(r, "pbn_run", exact = TRUE)
  problem <- if (!is.list(r) || !identical(names(r), names(p$analyses))) {
    "It has other analyses."
  } else if (is.null(stamp)) {
    "It has no stamp of run_plan()."
  } else if (!identical(stamp[["plan"]], info$token)) {
    "Its stamp names another plan."
  }
  if (!is.null(problem)) {
    stop(
      "`r` must be the value of pbn::run_plan(p) for the plan `p`. ",
      problem,
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# One row for each analysis of the plan: its name, scenario, simulation,
# kind, whether it counts the rows, and its argset.
analysis_index <- function(p, info) {
  analyses <- p$analyses
  nm <- names(analyses)
  # One pass over the list. A lookup by name for each analysis takes a time
  # that grows with the square of the number of analyses.
  argsets <- unname(lapply(analyses, function(a) return(a[["argset"]])))
  out <- data.frame(
    name = nm,
    scenario = vapply(argsets, function(a) return(a[["scenario"]]), ""),
    sim = vapply(argsets, function(a) return(as.integer(a[["sim"]])), 1L),
    analysis = vapply(argsets, function(a) return(a[["analysis"]]), ""),
    hidden = nm %in% info$hidden
  )
  out$argset <- argsets
  return(out)
}

# Stops when the scenarios and simulations of the plan are not those of
# `table`, or when a kind has no analysis for one of them.
check_coverage <- function(index, table, info) {
  want <- paste(rep(table$scenario, table$sims), sequence(table$sims))
  have <- unique(paste(index$scenario, index$sim))
  if (!setequal(want, have)) {
    stop(
      "The analyses of the plan are not for the scenarios and simulations ",
      "of `scenarios`. Give save_results() the scenarios that ",
      "add_analyses() got. In the plan only: ",
      paste(setdiff(have, want), collapse = ", "),
      ". In `scenarios` only: ",
      paste(setdiff(want, have), collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  for (i in seq_len(nrow(info$kinds))) {
    kind <- info$kinds$analysis[i]
    need <- want
    if (info$kinds$control[i]) {
      need <- want[!startsWith(want, "real ")]
    }
    of_kind <- paste(index$scenario, index$sim)[index$analysis == kind]
    absent <- setdiff(need, of_kind)
    if (length(absent) > 0) {
      stop(
        "The analysis kind \"",
        kind,
        "\" has no analysis for these scenarios and simulations: ",
        paste(absent, collapse = ", "),
        ". Give each call of add_analyses() the same scenarios.",
        call. = FALSE
      )
    }
  }
  return(invisible(NULL))
}

# Stops when the settings of a scenario in `table` are not the settings in
# the argsets of its analyses, for example when `scenarios` comes from
# another CFG than the plan.
check_settings <- function(index, table, info) {
  cols <- union(setting_columns(table), info$settings)
  bad <- character(0)
  for (i in seq_len(nrow(index))) {
    want <- settings_of(table, index$scenario[i])
    got <- index$argset[[i]][intersect(cols, names(index$argset[[i]]))]
    # An empty list from settings_of() has no names, and an empty subset of
    # an argset has names character(0). Both mean no settings.
    same <- length(got) == 0 && length(want) == 0
    if (!same && !identical(got[sort(names(got))], want[sort(names(want))])) {
      bad <- union(bad, index$scenario[i])
    }
  }
  if (length(bad) > 0) {
    stop(
      "The settings of these scenarios in `scenarios` are not the settings ",
      "that add_analyses() put in the argsets: ",
      paste(bad, collapse = ", "),
      ". Give save_results() the scenarios that add_analyses() got. pbn ",
      "saved nothing.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# Stops when the run script is not in source_md5, when a folder of the
# project did not exist for "real", or when a fake scenario has no expect_
# function.
check_inputs <- function(table) {
  script <- paste0(state$version, "_run.R")
  if (!script %in% names(state$source_md5)) {
    stop(
      "There was no run script ",
      script,
      " in ",
      state$home,
      " when initialize_project() ran, so the manifest cannot name it. ",
      "pbn saved nothing.",
      call. = FALSE
    )
  }
  absent <- state$folders_absent
  if ("real" %in% table$scenario && length(absent) > 0) {
    stop(
      if (length(absent) == 1) "The folder " else "The folders ",
      paste0(
        absent,
        " (",
        state$folders[absent],
        ")",
        collapse = ", "
      ),
      " did not exist when initialize_project() ran, so pbn cannot save ",
      "the scenario \"real\". pbn saved nothing.",
      call. = FALSE
    )
  }
  fake <- table$scenario[table$scenario != "real"]
  missing <- fake[vapply(
    fake,
    function(s) return(is.null(expect_function(s))),
    logical(1)
  )]
  if (length(missing) > 0) {
    stop(
      "Each fake scenario needs a function expect_<scenario>(results) in ",
      state$version,
      "_functions/. These are missing: ",
      paste0("expect_", missing, "()", collapse = ", "),
      ". pbn saved nothing.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

# The function expect_<scenario>() of the sourced environment, or NULL.
expect_function <- function(scenario) {
  return(get0(
    paste0("expect_", scenario),
    envir = state$env,
    mode = "function",
    inherits = FALSE
  ))
}

# For each scenario of `table`, a list with `sims`, the object of
# results.qs2 of each simulation in `runs`, the object of
# results_gitexclude.qs2 or NULL of each simulation in `private`, and, for
# more than 1 simulation, the stacked object of results.qs2.
build_objects <- function(r, index, table, info, gitexclude, data_files) {
  fake_md5 <- function_md5(data_code(info))
  out <- list()
  for (i in seq_len(nrow(table))) {
    s <- table$scenario[i]
    runs <- lapply(seq_len(table$sims[i]), function(sim) {
      x <- build_object(r, index, table, info, s, sim, fake_md5, data_files)
      return(split_results(x, gitexclude))
    })
    out[[s]] <- list(
      sims = table$sims[i],
      runs = lapply(runs, function(x) return(x$public)),
      private = lapply(runs, function(x) return(x$private))
    )
    if (table$sims[i] > 1) {
      out[[s]]$stacked <- stack_results(out[[s]]$runs, s)
    }
  }
  return(out)
}

# The results object of one scenario and simulation, with every element.
# split_results() splits it into the two files.
build_object <- function(r, index, table, info, s, sim, fake_md5, data_files) {
  here <- index[index$scenario == s & index$sim == sim, , drop = FALSE]
  kinds <- info$kinds
  if (s == "real") {
    kinds <- kinds[!kinds$control, , drop = FALSE]
  }
  counted <- r[[here$name[here$hidden]]]
  results <- exclusions_element(attr(counted, "exclusions", exact = TRUE))
  for (kind in kinds$analysis) {
    rows <- !here$hidden & here$analysis == kind
    results[kind] <- list(combine_kind(
      r[here$name[rows]],
      here$argset[rows],
      kind,
      info$dims[[kind]]
    ))
  }
  rownames(kinds) <- NULL
  kinds$file <- rep("results.qs2", nrow(kinds))
  n_rows <- counted
  attributes(n_rows) <- list(names = names(counted))
  cohort_n <- cohort_counts(counted)
  manifest <- c(
    list(
      packages = loaded_packages(info$worker_packages),
      version = state$version,
      source_md5 = state$manifest_md5,
      pbn_version = as.character(getNamespaceVersion("pbn")),
      scenario = s,
      sim = sim,
      sims = table$sims[table$scenario == s],
      fake = s != "real" || isTRUE(state$fake_real_data),
      output = s %in% output_scenarios(table),
      run_script_md5 = state$run_script_md5,
      settings = settings_of(table, s)
    ),
    if (s == "real") {
      list(
        data_files = data_files,
        # save_steps() writes each fake scenario with a failed assertion
        # here before it writes the real results.
        failed_fake_checks = character(0)
      )
    } else {
      list(fake_md5 = fake_md5)
    },
    list(
      n_rows_data = n_rows,
      n_rows_lists = n_rows_lists(counted),
      n_rows_before_exclusions = cohort_n$before,
      n_rows_after_exclusions = cohort_n$after,
      analyses = kinds,
      data_cache = data_cache_table(info, attr(counted, "cache", exact = TRUE))
    )
  )
  return(c(list(manifest = manifest), results))
}

# The rows of each data.frame of each data element that is a list of
# data.frames with 2 or more numbers of rows, from the value `counted` of the
# analysis that counts the rows: a named list of integer vectors, empty
# when no data element is such a list.
n_rows_lists <- function(counted) {
  parts <- attr(counted, "parts", exact = TRUE)
  return(if (is.null(parts)) stats::setNames(list(), character(0)) else parts)
}

# The rows given to the cohort of each data element, `before`, and the rows
# after its exclusions, `after`, from the value `counted` of the analysis
# that counts the rows. `after` is n_after of the last step of the exclusion
# table, or `before` for a cohort without a step. Both are NA for data
# without a cohort.
cohort_counts <- function(counted) {
  start <- attr(counted, "n_before", exact = TRUE)
  tables <- attr(counted, "exclusions", exact = TRUE)
  nm <- names(counted)
  before <- vapply(
    nm,
    function(n) return(if (is.null(start[[n]])) NA_integer_ else start[[n]]),
    integer(1)
  )
  after <- vapply(
    nm,
    function(n) {
      e <- tables[[n]]
      if (is.null(e)) {
        return(NA_integer_)
      }
      if (nrow(e) == 0) {
        return(before[[n]])
      }
      return(as.integer(e$n_after[nrow(e)]))
    },
    integer(1)
  )
  return(list(before = before, after = after))
}

# The element exclusions: the exclusion tables of the cohorts, row-bound in
# the order of the data. An empty list without a cohort.
exclusions_element <- function(tables) {
  if (length(tables) == 0) {
    return(list())
  }
  out <- do.call(rbind, unname(tables))
  rownames(out) <- NULL
  return(list(exclusions = out))
}

# One row for each data element of the plan: whether it has a cache, whether
# the data came from the cache, and the md5 of its cache key. `cache` holds
# the record of each data element with a cache, from the analysis that
# counts the rows.
data_cache_table <- function(info, cache) {
  nm <- names(info$data)
  record <- function(n, field, none) {
    x <- cache[[n]]
    return(if (is.null(x)) none else x[[field]])
  }
  return(data.frame(
    data = nm,
    cache = vapply(nm, function(n) return(isTRUE(info$cache[[n]])), TRUE),
    from_cache = vapply(nm, record, TRUE, field = "from_cache", none = FALSE),
    cache_key = vapply(nm, record, "", field = "key", none = NA_character_),
    row.names = NULL
  ))
}

# The element of one analysis kind from the values `values` of its analyses
# and their argsets. `dims` names the extra dimensions of the kind.
combine_kind <- function(values, argsets, kind, dims) {
  if (all(vapply(values, is.data.frame, logical(1)))) {
    return(bind_frames(values, argsets, kind, dims))
  }
  if (is_list_of_frames(values)) {
    nm <- names(values[[1]])
    out <- lapply(nm, function(n) {
      parts <- lapply(values, function(v) return(v[[n]]))
      return(bind_frames(parts, argsets, paste0(kind, "$", n), dims))
    })
    names(out) <- nm
    return(out)
  }
  if (length(dims) == 0) {
    return(values[[1]])
  }
  return(stats::setNames(
    unname(values),
    paste0(kind, "__", seq_along(values))
  ))
}

# TRUE when each of `values` is a plain list with the same names as the
# first, each name once and not empty, and each element is a data.frame.
is_list_of_frames <- function(values) {
  nm <- names(values[[1]])
  if (length(nm) == 0 || anyNA(nm) || !all(nzchar(nm))) {
    return(FALSE)
  }
  if (anyDuplicated(nm) > 0) {
    return(FALSE)
  }
  return(all(vapply(values, is_frame_list, logical(1), nm = nm)))
}

# TRUE when `v` is a plain list with the names `nm`, and each element is a
# data.frame.
is_frame_list <- function(v, nm) {
  if (!is.list(v) || is.data.frame(v) || !is.null(oldClass(v))) {
    return(FALSE)
  }
  return(
    identical(names(v), nm) && all(vapply(v, is.data.frame, logical(1)))
  )
}

# The data.frames `values` row-bound, each with its extra dimensions first,
# in the class of the first data.frame.
bind_frames <- function(values, argsets, kind, dims) {
  if (length(dims) == 0) {
    return(values[[1]])
  }
  parts <- lapply(values, function(v) return(as.data.frame(v)))
  for (i in seq_along(parts)) {
    lead <- setdiff(dims, names(parts[[i]]))
    if (length(lead) == 0) {
      next
    }
    first <- as.data.frame(argsets[[i]][lead], stringsAsFactors = FALSE)
    first <- first[rep(1L, nrow(parts[[i]])), , drop = FALSE]
    parts[[i]] <- cbind(first, parts[[i]])
  }
  out <- tryCatch(do.call(rbind, unname(parts)), error = function(e) {
    stop(
      "pbn cannot row-bind the data.frames of the analysis kind \"",
      kind,
      "\": ",
      conditionMessage(e),
      ". Give each analysis of the kind the same columns.",
      call. = FALSE
    )
  })
  rownames(out) <- NULL
  if (data.table::is.data.table(values[[1]])) {
    data.table::setDT(out)
  } else if (!identical(class(out), class(values[[1]]))) {
    class(out) <- class(values[[1]])
  }
  return(out)
}

# Each failed rule of contract_rows() of each object, as
# "<object>: <rule>: <detail>".
contract_failures <- function(objects) {
  failures <- character(0)
  for (s in names(objects)) {
    o <- objects[[s]]
    all <- o$runs
    names(all) <- if (o$sims == 1) {
      s
    } else {
      file.path(s, sim_file(seq_len(o$sims)))
    }
    if (!is.null(o$stacked)) {
      all[[paste(s, "stacked")]] <- o$stacked
    }
    for (nm in names(all)) {
      found <- contract_rows(all[[nm]])
      failed <- found[found$status == "FAIL", , drop = FALSE]
      failures <- c(
        failures,
        paste0(nm, ": ", failed$rule, ": ", failed$detail, recycle0 = TRUE)
      )
    }
  }
  return(failures)
}

# Prints each failed rule `failures` with cat(), and stops when there is one.
stop_on_contract <- function(failures) {
  if (length(failures) == 0) {
    return(invisible(NULL))
  }
  cat("pbn: these results fail their checks:\n")
  cat(paste0("  ", failures, "\n"), sep = "")
  stop(
    length(failures),
    " failed checks of the results, printed above. pbn saved nothing.",
    call. = FALSE
  )
}

# Writes a check.csv with one failed assertion, "not checked yet", into the
# scenario folder `folder`, and creates the folder. read_results() then
# refuses the results there until the expect_ function has checked them. A
# reader thus never gets new results with the check.csv of an earlier run.
mark_not_checked <- function(folder) {
  create_folder(folder)
  write_csv_atomic(
    failed_assertion(
      "save_results() checks these results with expect_<scenario>()",
      "not checked yet"
    ),
    file.path(folder, "check.csv")
  )
  return(invisible(NULL))
}

# Writes the results of one scenario into its folder, see scenario_dir(),
# and stacks them when the scenario has more than 1 simulation.
write_scenario <- function(o, s) {
  folder <- scenario_dir(state, s)
  mark_not_checked(folder)
  # The values of the blocks of an earlier run belong to its results.
  delete_paths(file.path(folder, blocks_qs2_file))
  empty_sims_folder(folder, s, o$sims)
  if (o$sims == 1) {
    write_results_file(o$runs[[1]], file.path(folder, "results.qs2"))
    write_private(o$private[[1]], file.path(folder, gitexclude_file))
    return(invisible(NULL))
  }
  delete_paths(file.path(folder, "results.qs2"))
  create_folder(file.path(folder, sims_folder))
  for (sim in seq_len(o$sims)) {
    write_results_file(o$runs[[sim]], file.path(folder, sim_file(sim)))
    write_private(o$private[[sim]], file.path(folder, sim_private_file(sim)))
  }
  write_results_file(o$stacked, file.path(folder, "results.qs2"))
  private <- if (!is.null(o$private[[1]])) stack_element(o$private, "x", s)
  write_private(private, file.path(folder, gitexclude_file))
  return(invisible(NULL))
}

# Writes the results object `x` of build_object() or stack_results() to `path`
# with writeit::write_results(). The one writer of a results file.
write_results_file <- function(x, path) {
  m <- x[["manifest"]]
  own <- c("packages", "version", "source_md5", "data_files")
  return(writeit::write_results(
    x[names(x) != "manifest"],
    path,
    version = m[["version"]],
    source_md5 = m[["source_md5"]],
    data_files = m[["data_files"]],
    packages = m[["packages"]],
    manifest_extra = m[!names(m) %in% own]
  ))
}

# Empties the folder sims_gitexclude/ of the scenario `s` in `folder`, so
# that no file of an earlier run stays beside the new results: a simulation
# above `sims`, or every simulation when the scenario now has 1. For 1
# simulation, it deletes the folder. It prints one line when it deleted a
# file.
empty_sims_folder <- function(folder, s, sims) {
  sub <- file.path(folder, sims_folder)
  old <- list.files(sub, all.files = TRUE, no.. = TRUE, recursive = TRUE)
  delete_paths(sub, recursive = TRUE)
  if (length(old) == 0) {
    return(invisible(NULL))
  }
  cat(
    "pbn: ",
    if (sims == 1) "deleted " else "emptied ",
    sub,
    "/",
    if (sims == 1) {
      paste0(", because the scenario \"", s, "\" now has 1 simulation")
    } else {
      paste0(" before it wrote the scenario \"", s, "\"")
    },
    ": it held ",
    length(old),
    if (length(old) == 1) " file" else " files",
    " of an earlier run.\n",
    sep = ""
  )
  return(invisible(old))
}

# Prints each failed assertion of `checks` with cat(), and stops when there
# is one. R cuts an error message at 1000 bytes by default, and cat() does
# not, so the error gives the count, the scenarios and the files only.
stop_on_failed_checks <- function(checks, root) {
  failed <- checks[!checks$pass %in% TRUE, , drop = FALSE]
  if (nrow(failed) == 0) {
    return(invisible(NULL))
  }
  cat("pbn: these assertions failed:\n")
  cat(
    paste0(
      "  ",
      failed$scenario,
      ": ",
      failed$assertion,
      " (expected ",
      failed$expected,
      ", observed ",
      failed$observed,
      ")\n"
    ),
    sep = ""
  )
  utils::flush.console()
  scenarios <- unique(failed$scenario)
  stop(
    nrow(failed),
    " of ",
    nrow(checks),
    " assertions failed, in the ",
    if (length(scenarios) == 1) "scenario " else "scenarios ",
    paste0("`", scenarios, "`", collapse = ", "),
    ". pbn printed each failed assertion above. Each scenario has its ",
    "assertions in ",
    file.path(root, "<scenario>", "check.csv"),
    ".",
    call. = FALSE
  )
}

# The version of each package that is not a base package: the loaded and
# attached packages of this R session, and the packages of `workers`, a
# named vector of versions from the workers of run_plan(). A package in both
# has the version of this R session.
loaded_packages <- function(workers = NULL) {
  # qs2 writes the file, so it MUST be in the package list.
  loadNamespace("qs2")
  attached <- sub("^package:", "", grep("^package:", search(), value = TRUE))
  pkgs <- union(loadedNamespaces(), attached)
  base <- rownames(utils::installed.packages(
    lib.loc = .Library,
    priority = "base"
  ))
  pkgs <- setdiff(pkgs, base)
  versions <- vapply(
    pkgs,
    function(p) return(as.character(getNamespaceVersion(p))),
    character(1)
  )
  extra <- workers[!names(workers) %in% c(pkgs, base)]
  versions <- c(versions, extra)
  return(versions[order(names(versions))])
}
