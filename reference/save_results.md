# Save the results of a run

`save_results()` writes one results object for each scenario and
simulation of a run, and stacks the simulations. It checks the fake
scenarios with their `expect_` functions, and writes no results file
when an object fails
[`writeit::check_results()`](https://www.rwhite.no/writeit/reference/check_results.html).

## Usage

``` r
save_results(r, p, scenarios, gitexclude = NULL)
```

## Arguments

- r:

  The value of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) for
  the plan `p`.

- p:

  The plan, with data from
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md) and
  analyses from
  [`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md).

- scenarios:

  The scenarios of the run, from
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md).
  They MUST be the scenarios of the analyses of `p`.

- gitexclude:

  `NULL`, or the names of the analysis kinds whose results hold data for
  each person. See the section Two files.

## Value

Invisibly, a data.frame of every assertion, with the columns `scenario`,
`assertion`, `expected`, `observed` and `pass`.

## Details

Call
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
first. For each scenario and simulation, `save_results()` builds one
results object, a named list.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
gives its element `manifest` first. When a data function returned a
[`cohort::CohortPipeline`](https://www.rwhite.no/cohort/reference/CohortPipeline.html),
the next element is `exclusions`, the exclusion tables of the cohorts
row-bound in the order of
[`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md). The
column `data` names the data of each row. The section A cohort as the
data of [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md)
gives the columns. A plan without a cohort has no element `exclusions`.
Then comes one element for each analysis kind of
[`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md),
under the kind name and in the order of the calls. The scenario `"real"`
has no element of a kind with `control = TRUE`. The element of a kind
holds the values of its analyses for that scenario and simulation, in
the order of the plan:

- When each value is a data.frame, the element is the values row-bound.
  Each extra dimension of the kind comes first as a column, unless the
  data.frame has a column of that name already. A data.table stays a
  data.table. A kind without extra dimensions has the data.frame of its
  one analysis.

- When each value is a list of data.frames with the same names, each
  name once, the element is a named list with these names. Each of its
  data.frames is the data.frames of that name row-bound, with the rule
  of a data.frame above. An example is `results$sem$estimates` and
  `results$sem$fit`.

- Otherwise, a kind without extra dimensions has the value of its one
  analysis.

- Otherwise, the element is a named list with one entry for each
  analysis. Each name is `<name>__<i>`, the analysis name without the
  scenario and the simulation. So the names are the same in each
  simulation.
  [`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
  gives the order of `<i>`.

[`writeit::write_results()`](https://www.rwhite.no/writeit/reference/write_results.html)
writes each results file with its `manifest`. Its help page gives the
elements `writer`, `r_version`, `packages`, `run_date`, `version`,
`source_md5` and `data_files`. `save_results()` adds these rules:

- `packages` also holds the packages loaded on a worker of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) at the
  end of the run. An example is the package of a model. With 2 or more
  workers, this R session also loads doFuture and the packages that it
  imports, such as future, so the list then holds these too.

- `source_md5` has the md5 of each file in `<version>_functions/` at any
  depth, also a file that is not an `.R` file. The names are the paths
  relative to `home`.
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  computes the md5 before it sources the files. No file of `manuscript/`
  is in it, so a change of a block or a figure keeps the results
  current.

- `data_files` is there for the scenario `"real"` only. It is the
  fingerprint of the files under the folders of `folders` of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  when [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  started. It is a data.frame with the columns `file`, `size`, `mtime`
  and `md5`. Each `file` is `<folder name>/<path in the folder>`, for
  example `main/sub/d.csv`, and never the path of the folder. The
  section The fingerprint of the data of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  gives the rules. So the manifest names the data that the run read,
  also after a change of a file since
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  The same files in another place, with the same modification times,
  give the same manifest. `save_results()` stops for `"real"` when a
  folder did not exist when
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  ran.

`save_results()` gives these elements as `manifest_extra`:

- `pbn_version`, `scenario`, `sim` and `sims`.

- `fake`, `TRUE` for each fake scenario and for real results from fake
  real data, see `fake_real_data` of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
  and `FALSE` otherwise. The stamp of the blocks takes it.

- `output`, `TRUE` when
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  draws the scenario: `real`, and each scenario with `output` `TRUE` in
  `CFG$scenarios`.

- `run_script_md5`, the md5 of `<version>_run.R` without the paths of
  the server, see
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  It is not a part of `source_md5`, because writeit compares the md5 of
  the bytes. `save_results()` stops when `<version>_run.R` did not
  exist.

- `settings`, the named list of the setting columns of the scenario. It
  is an empty list when there are none.

- For the scenario `"real"` only, `failed_fake_checks`, a character
  vector. It holds each fake scenario of the same call of
  `save_results()` with a failed assertion, in the order of `scenarios`.
  It is empty when each one passed, or when `scenarios` has no fake
  scenario.
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  stops on real results where it is not empty.

- For a fake scenario only, `fake_md5`, one md5 of the code of the data
  functions of
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md),
  without their source references. The code is each `fn`, each step of
  the steps form, and each function of the functions folder that `fn` or
  a step calls. A function counts also when another such function calls
  it. These are the functions of the cache key of
  `add_data(cache = TRUE)`.

- For a fake scenario only, `estimates_checked`, in `results.qs2`. It is
  a named character vector with one element for each analysis kind
  without `control = TRUE`. See the section The test of the assertions.

- `n_rows_data`, a named integer vector with the number of rows of each
  data element. A list of data.frames with one number of rows, for
  example a list of imputed data sets, has the rows of one of them. Each
  other element that is not a data.frame has `NA`.

- `n_rows_lists`, a named list with one entry for each data element that
  is a list of data.frames with 2 or more numbers of rows. The entry is
  an integer vector with the rows of each data.frame, in the order of
  the list. Such an element has `NA` in `n_rows_data`. The list is empty
  when no data element is such a list. The rule `no_row_per_person`
  checks each of these numbers. The analysis
  `<scenario>__sim_<kkkk>__pbn_n_rows` of
  [`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
  counts them where the data is, also on a worker. The rule
  `no_row_per_person` reads it.

- `n_rows_before_exclusions`, a named integer vector with the number of
  rows given to the cohort of each data element, or `NA` for data
  without a cohort. `no_row_per_person` reads it too.

- `n_rows_after_exclusions`, the same for the rows after the exclusions:
  `n_after` of the last step of the exclusion table. It has a number
  also when `n_rows_data` is `NA`, for example for a `mids` object.

- `analyses`, a data.frame with the columns `analysis`, `control` and
  `file`: the analysis kinds in the object, and the file of each,
  `"results.qs2"` or `"results_gitexclude.qs2"`.

- `data_cache`, a data.frame with one row for each data element of
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md) and
  the columns `data`, `cache`, `from_cache` and `cache_key`. `cache` is
  the argument of
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md).
  `from_cache` is `TRUE` when
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) read
  the data from the cache. `cache_key` is the md5 of the cache key, or
  `NA` without a cache.

`save_results()` does these steps in this order. It stops at the first
step that fails:

1.  It checks its arguments. It stops when `r` has no stamp of
    [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) for
    `p`. It stops when the settings of `scenarios` are not the settings
    in the argsets of `p`. It stops when a fake scenario has no function
    `expect_<scenario>(results)` in an assertion file of
    [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
    or when an analysis of `r` failed. In a git repository, it stops
    when git does not ignore each file that it would write into a folder
    `sims_gitexclude/`. The error names the first 3 of the files that
    git does not ignore. It writes no results file then, and it writes
    the run log with its error.

2.  It builds every results object, and the stacked object of each
    scenario with more than 1 simulation. It checks each with
    [`writeit::check_results()`](https://www.rwhite.no/writeit/reference/check_results.html).
    It also checks the manifest and the exclusion table with rules of
    pbn. On a failure, it prints each failed rule with
    [`cat()`](https://rdrr.io/r/base/cat.html), writes no results file
    and stops.

3.  When `scenarios` holds `"real"`, it first replaces the `check.csv`
    of `"real"` with one failed assertion, `not checked yet`. So
    [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
    refuses the real results of an earlier run, also when
    `save_results()` stops before it writes `"real"`. It does steps 3
    and 4 for the fake scenarios first, and then for `"real"`. So the
    manifest of the real results records each fake scenario of the same
    run with a failed assertion. The element `failed_fake_checks` holds
    them. For each scenario, it replaces `check.csv` with one failed
    assertion, `not checked yet`, so that
    [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
    refuses the new results until step 4 checks them. It leaves the
    folder `output/` of an earlier run as it is.
    [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
    then writes only the files whose values or code changed, so a run
    with the same values leaves a draft current. Without
    [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
    the rule `drawings_current` of
    [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
    fails each old file. The section Output of the run log then says
    that this run made no output, until
    [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
    runs. Then it writes the files of the section The files. The files
    of the scenarios that are not in `scenarios` stay as they are.

4.  For each scenario with a function `expect_<scenario>()`, it calls
    that function on the results of the scenario. `expect_real()` is
    optional. The function MUST return a data.frame with at least one
    row and the columns `assertion`, `expected`, `observed` and `pass`.
    `save_results()` writes it to
    `results/<version>/<scenario>/check.csv` and prints it. For `"real"`
    without `expect_real()`, it deletes `check.csv`. An error, zero rows
    or another shape is one failed assertion. A change of an object of
    the functions folder in place, for example `CFG`, adds one failed
    assertion that names the first element that changed. The section on
    these objects in
    [`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
    gives the rules. This rule is the same for `expect_real()` and for
    the fake scenarios. `save_results()` writes `check.csv` to a
    temporary file in the same folder and renames it, so a reader never
    sees a part of it.

5.  It writes the run log `results/<version>/run.md`, also after a stop
    in step 2, 3 or 4. The section The run log gives its content.

6.  After every scenario, it stops when a value of `pass` is not `TRUE`.
    It prints each failed assertion in full with
    [`cat()`](https://rdrr.io/r/base/cat.html), because R cuts an error
    message at 1000 bytes by default. The error gives the number of
    failed assertions, their scenarios and the path of `check.csv`. The
    files stay, so that you can find the fault, and
    [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
    stops on them until the assertions pass.

7.  It writes `results/<version>/<scenario>/blocks.qs2` of each scenario
    of `scenarios` with
    [`writeit::make_blocks()`](https://www.rwhite.no/writeit/reference/make_blocks.html).
    It stops when the project has no `manuscript/blocks.R`. The results
    files of step 3 then stay. The results file of simulation 1 serves
    to make, to check and to draw the blocks. That file is `results.qs2`
    for a scenario with 1 simulation, and `sims_gitexclude/sim_0001.qs2`
    for more. A block does not get the kinds of `gitexclude`. When a
    block fails on one scenario, it stops with the name of the block and
    of the scenario. No scenario of the call then keeps a `blocks.qs2`.
    So a block MUST work on the results of each fake scenario too. The
    run log of step 5 does not record this step.

## The test of the assertions

After each assertion of a fake scenario passed, `save_results()` tests
whether they check each analysis kind. For one kind at a time, it
changes numbers of the kind to 1.5 times the number, plus 1. When a
column of the kind holds a number that is not whole, only such columns
change. So a check of a year or of the number of a group is no check of
an estimate. Otherwise each column of numbers changes. A matrix with
names of its columns counts as a table. Another matrix, and an array
with more dimensions, count as one column. It then calls
`expect_<scenario>()` again on these results:

- `checked`: an assertion failed or stopped, so a wrong number of this
  kind fails.

- `not_checked`: each assertion still passed. A check of the number of
  rows or of the names of the columns gives this too. So does a wide
  limit, such as `estimate > 0`. A function that fails when pbn calls it
  again on the same results checks no kind.

- `no_number`: the kind holds no number to change, for example only text
  or dates. The rule `estimates_checked` treats it as not checked.

- `not_run`: an assertion failed before the test, so there was no test.

The test does not show that an expected value is right. It leaves the
columns `sim` and those of the extra dimensions as they are. In a kind
with whole numbers only, a year changes with the counts, so a check of
the year counts as a check.

When another column has decimals, an estimate that is a whole number in
each row stays too. An example is `estimate = 2` beside `se = 0.4`. An
assertion on that estimate alone is then `not_checked` in this scenario.
Plant a value with decimals, or add an assertion on the other column.

The changed results stay in memory. The test changes no result, no
`check.csv` and no object of the functions folder, and the run date
stays. It adds one call of the function for each kind, and one last call
on the results of the run. These calls have limits:

- An `expect_` function SHOULD NOT write a file, because each call
  writes it again. A log that it appends to then holds changed numbers.

- The output, the messages and the warnings of R do not show. The output
  of another program that the function starts, for example with
  [`system2()`](https://rdrr.io/r/base/system2.html), can show a changed
  number.

- `.Random.seed` is the same after the test. With
  `RNGkind(normal.kind = "Box-Muller")`, R also keeps a second normal
  value, and the test can use it. A later `expect_` function or block
  that draws a normal value can then get another one. No result changes.

The rule `estimates_checked` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) fails
a kind that no fake scenario checks.

## The run log

[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) replaces
the run log at its start with a short log that says that the run has not
finished. A run that ends before the next log, for example when R stops,
leaves that log.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) also
writes the full log when it stops on failed analyses, and
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
adds its files to it in the same R session. Each run replaces the file,
and carries its section `History` forward. The log is GitHub-flavoured
Markdown in ASCII, with these sections in this order:

- `When`: the date and the time of the start of the run.

- `Run`: the result in one sentence and the scenarios of the run. Then
  the run date of each other scenario on the disk, from its manifest.
  Then the versions of R, pbn, plnr and cohort, the number of the other
  packages, and the number of workers. The manifest of each results file
  lists the other packages.

- `Failures`, only after a failure: the failed analyses with their
  errors, the number of analyses that did not run after the stop of the
  run, the failed assertions, and the failed rules of
  [`writeit::check_results()`](https://www.rwhite.no/writeit/reference/check_results.html).

- `Scenarios`: the simulations and the analyses of each scenario.

- `Data`: the cache and the rows of each data element.

- `Exclusions`: the exclusion table of simulation 1 of each scenario. A
  cohort without an exclusion step gets one sentence instead.

- `Assertions`: the count for each scenario, and its assertions. For
  more than 30 assertions, the failed ones only.

- `Output` and `Files`: the files of
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  and the number of warnings for each scenario, without their text. Then
  the results files, with their sizes.

- `Timings`: seconds on the clock. The wall seconds of each step of the
  main session, and of each scenario. Then the calls of each data step
  and analysis kind of each scenario, with the median and the maximum
  seconds of one call. The share gives its part of the seconds of all
  data steps and analyses.

- `History`: one line for each run of this version, oldest first. Each
  line gives the start and the result in a few words. It also gives the
  scenarios, the workers, the wall seconds of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md),
  `save_results()` and
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
  and the version of pbn.

The log holds counts, exclusion tables and the rows of `check.csv`. It
never holds the text of an error, because an error message can hold a
value of the data. These errors get a number in the log:

- the error of each failed analysis or data step, one number for each
  message,

- the error of an `expect_` function that stopped,

- the detail of each failed rule of
  [`writeit::check_results()`](https://www.rwhite.no/writeit/reference/check_results.html),
  which can quote a name of the project,

- the error of `save_results()` itself, also in the checks of its
  arguments,

- the error of
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).

The file `results/<version>/run_errors_gitexclude.md` holds the full
text of each error under its number. In a git repository, pbn writes it
only when git ignores it, as the line `*gitexclude*` of `.gitignore`
does. Otherwise the log says that the file is missing. Each run deletes
the old file, and pbn writes it only when the run has an error.

A project string outside a table, for example a file name of
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
is on one line as a code span. A string in a table cell is on one line
too. So a line end in a string cannot start a heading or a list item.

Only the sections `When`, `Timings` and `History` change in every run.
Two runs of the same code on one day, with the same data and cache, give
the same other lines. So put `run.md` in git, and `git diff` shows the
real changes of a run.

pbn measures each time with
[`proc.time()`](https://rdrr.io/r/base/proc.time.html) in the R session
that does the work, also on a worker. A data step gets the time of its
function. Data from the cache gets the time of the read. An analysis
gets the time of its action function. Each one also records the time of
the clock of the computer at its end. A scenario runs from the start of
its first data step or analysis to the end of its last one. All workers
run on this computer, so their clocks are one clock. With workers, the
scenarios overlap, so their seconds do not add up to those of
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md). No
timing goes to the value of
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md), a
results file, `check.csv` or a cache key.

The history is in `run.md` only. The log at the start of
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) adds the
line "did not finish" for the run. The full log replaces that line, so
each run has one line. A run that R stops keeps its line "did not
finish". pbn reads the history from the `run.md` on the disk. When it
cannot read a line, for example after a hand edit, it leaves the line
out and prints one line. The run goes on. A deleted `run.md` starts the
history again.

## The files

With the `.gitignore` of
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md),
git tracks the folder `real/`, and no result of a fake scenario. It
never tracks the results of each simulation. These are the files of
`results/<version>/<scenario>/`. In a one-file project, the folder of
`"real"` is `results/<version>/fake/`, see the section The folder fake/
of
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md):

    blocks.qs2                 the values of the blocks, on simulation 1
    check.csv                  the assertions of expect_<scenario>()
    results.qs2                the results, stacked for more than 1 simulation
    results_gitexclude.qs2     the kinds of `gitexclude`, stacked the same way
    sims_gitexclude/           only for more than 1 simulation
      sim_<kkkk>.qs2           the results of simulation <kkkk>
      sim_<kkkk>_gitexclude.qs2  the kinds of `gitexclude` of simulation <kkkk>

A scenario with 1 simulation has no folder `sims_gitexclude/`. Its
`results.qs2` is the results object of its one simulation. For more
simulations, `results.qs2` holds the simulations stacked, with the rules
of the section Stacking. The name of `sims_gitexclude/` holds
`gitexclude`, so the line `*gitexclude*` of `.gitignore` keeps it out of
git. A clone of the repository thus has no results of one simulation.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
with `sim` reads them.

Before it writes a scenario, `save_results()` deletes each file in its
`sims_gitexclude/`, and prints one line when there was one. So no
simulation of an earlier run stays, for example after `sims` became
smaller. For a scenario that now has 1 simulation, it deletes the
folder.

Before it writes a scenario, `save_results()` also deletes its
`blocks.qs2`. So a call that stops before step 7 leaves no values of the
blocks of an earlier run beside the new results.

`save_results()` stops when a file or a folder that it deletes is still
there afterwards, for example because another program holds it open on
Windows. The error names the file.

## Stacking

The stacked results hold every element of the results of simulation 1,
in the same order. These rules apply at each depth:

- A data.frame gets a first column `sim`, and the rows of the
  simulations in order. It keeps the class of simulation 1, so a
  data.table stays a data.table.

- A list is stacked element by element, and pbn matches the elements by
  name. So each element of a list MUST have its own name.

- Each other element becomes a list with one entry for each simulation,
  named `sim_0001`, `sim_0002` and so on. This includes an atomic
  vector, a matrix, a factor, a date and `NULL`.

Stacking stops when two simulations differ in the structure at one path,
and the error names the path and the two simulations. It also stops on a
data.frame with a column `sim`, because pbn adds that column.

The `manifest` is that of simulation 1. In it, `sim` and `n_rows_data`
are `NA`, `sims` is the number of simulations, and `stacked` is `TRUE`.
The columns `from_cache` and `cache_key` of `data_cache` are `NA`. The
counts `n_rows_before_exclusions` and `n_rows_after_exclusions` are `NA`
too, and `n_rows_lists` is an empty list. The element `n_rows_by_sim`
holds the counts of each simulation. It is a data.frame with one row for
each simulation and data element. Its columns are `sim`, `data`,
`n_rows_data`, `n_rows_before_exclusions` and `n_rows_after_exclusions`.
Each data.frame of an entry of `n_rows_lists` adds a row with the `data`
`<element>[[i]]` and its rows in `n_rows_data`. The rule
`no_row_per_person` reads it.

## Two files

`save_results()` writes the results of the kinds in `gitexclude` to
`results_gitexclude.qs2`, beside `results.qs2`, and to
`sim_<kkkk>_gitexclude.qs2`, beside each `sim_<kkkk>.qs2`. The section
The files shows them. `results.qs2` and `sim_<kkkk>.qs2` hold
`manifest`, `exclusions` and every other kind. Use `gitexclude` for a
kind with fitted models, imputations or one row for each person. The
project's `.gitignore` MUST hold the line `*gitexclude*`, so that git
never tracks that file.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
reads both files.

These rules apply:

- `save_results()` stops before it writes anything when a name in
  `gitexclude` is not an analysis kind of `p`.

- In a git repository, it also stops when git does not ignore
  `results_gitexclude.qs2`.

- The checks of the contract read `results.qs2` and `sim_<kkkk>.qs2`,
  and not the files of `gitexclude`.

- The simulations of the two files are stacked apart, with the rules of
  the section Stacking.

- Without kinds in `gitexclude`, `save_results()` deletes an old
  `results_gitexclude.qs2` of the scenario, and prints one line. The old
  `sim_<kkkk>_gitexclude.qs2` files go with the rest of
  `sims_gitexclude/`, see the section The files.

## See also

[`vignette("manuscripts")`](https://www.rwhite.no/pbn/articles/manuscripts.md),
section "The results", and
[`vignette("check-on-fake-data")`](https://www.rwhite.no/pbn/articles/check-on-fake-data.md),
sections "The run log" and "The checks".

Other results:
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)

## Examples

``` r
home <- file.path(tempdir(), "pbn_save_example")
dir.create(file.path(home, "v001_functions"), recursive = TRUE)
dir.create(file.path(home, "data"))
writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
writeLines("# The run script.", file.path(home, "v001_run.R"))
writeLines(
  c(
    "CFG <- list(scenarios = data.frame(scenario = c('real', 'null'), sims = 1))"
  ),
  file.path(home, "v001_functions", "_cfg.R")
)
writeLines(
  c(
    "expect_null <- function(results) {",
    "  data.frame(assertion = 'one row', expected = 1,",
    "    observed = nrow(results$means), pass = nrow(results$means) == 1)",
    "}"
  ),
  file.path(home, "v001_functions", "expect_null.R")
)
dir.create(file.path(home, "manuscript"))
writeLines(
  c(
    "blocks <- list(",
    "  means = writeit::block(",
    "    function(results) return(results$means[1, c('mean', 'sd')]),",
    "    format = 'mean_sd'",
    "  )",
    ")"
  ),
  file.path(home, "manuscript", "blocks.R")
)
env <- new.env()
pbn::initialize_project("v001", home, c(main = file.path(home, "data")), env = env)

scenarios <- pbn::scenarios(env$CFG)
p <- plnr::Plan$new()
pbn::add_data(p, "d", fn = function(scenario, sim) {
  return(data.frame(x = stats::rnorm(5)))
})
pbn::add_analyses(p, scenarios, name = "means", fn = function(data, argset) {
  return(data.frame(mean = mean(data$d$x), sd = stats::sd(data$d$x)))
})
r <- pbn::run_plan(p)
pbn::save_results(r, p, scenarios)
#> Assertions of the scenario "null":
#>  assertion expected observed pass
#>    one row        1        1 TRUE
#> pbn: wrote the run log results/v001/run.md.
names(pbn::read_results("v001", home = home))
#> [1] "manifest" "means"   

unlink(home, recursive = TRUE)
```
