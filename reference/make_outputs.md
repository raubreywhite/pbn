# Draw the figures and the tables of the blocks

`make_outputs()` draws the blocks of `"real"`, and of each fake scenario
with `output = TRUE` in `CFG$scenarios`, with
[`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html).
Without an argument, it draws again after a change in `manuscript/`,
without a run of the analysis.

## Usage

``` r
make_outputs(scenarios = NULL)
```

## Arguments

- scenarios:

  The scenarios of the run, from
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md), or
  `NULL`, the default.

## Value

Invisibly, a data.frame with the columns `scenario` and `file`, one row
for each file of the output. `file` is relative to the project folder.

## Details

For each of these scenarios, `make_outputs()` does these steps:

1.  It makes `results/<version>/<scenario>/blocks.qs2` again when the
    file is older than the code of the values in `manuscript/blocks.R`,
    with the results on the disk. See step 7 of
    [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md).

2.  It calls
    [`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html),
    which writes the figures, `tables.xlsx` and
    `data_behind_figures.xlsx` into
    `results/<version>/<scenario>/output/`. The name of each file of
    fake values starts with `fake_data_`, and each figure has the label
    "FAKE DATA". The element `fake` of the manifest decides, and never
    this R session. writeit writes a file only when its values or its
    code changed, and removes each file that no block names any more.

3.  It prints one line with the folder and the number of files.

For a scenario with more than 1 simulation, the blocks and so the output
show simulation 1. A project without `manuscript/blocks.R` has no
output.

`make_outputs()` does not change the output of a scenario whose `output`
is now `FALSE`. The rule `drawings_current` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) fails
it when it is old. Then delete its folder `output/` and the file
`output.drawn.tsv`.

With `scenarios`, call
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
first. After
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
in the same R session, `make_outputs()` adds a section to the run log
`results/<version>/run.md`. It holds the files, the seconds and the
number of warnings of each scenario. A warning still reaches the
console, and the log holds no text of it. When `make_outputs()` stops,
the result of the log says so, and the errors file of the log holds the
error. In another R session it does not change the run log.

**Without an argument**, `make_outputs()` needs no other call before it.
It takes the project folder and the version of the last
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
of this R session, and else the working directory and its newest
version. It sources the functions folder again with the call
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
of the run script, into a new environment, and takes the scenarios of
its `CFG`. It runs nothing else of the run script, and it does not
change the run log. It stops when a file of the functions folder changed
after the run, because the results are then old. In a one-file version,
it also draws `results/<version>/real/`, when
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
wrote its `blocks.qs2`.

`make_outputs()` skips a scenario with one printed line when its
`results.qs2` does not exist, or when its `check.csv` holds an assertion
that did not pass. Then it deletes the output folder of the scenario, so
no output of an earlier run stays beside absent or failed results. A
`"real"` without `check.csv` is not skipped, because `expect_real()` is
optional. It also skips `"real"` when its `manifest$failed_fake_checks`
names a fake scenario with a failed assertion.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
has the same rule.

When one scenario fails, `make_outputs()` stops with an error that names
the scenario. The output of the scenarios before it stays.

With `scenarios`, `make_outputs()` is the last step of a run. So it then
runs the rules of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md), and
prints each FAIL, at most five WARN of each rule and the count of each
status. A finding does not stop the run or change its exit status, and
an error of a rule gives one message. The rules took 1 to 30 seconds in
seven projects. The slowest is `word_pages`, which counts the pages of
each manuscript with LibreOffice: 6 to 11 seconds in a project with
drafts. `make_outputs()` does not do this without an argument, in a run
of [`verify()`](https://www.rwhite.no/pbn/reference/verify.md), which
runs the rules itself, and in the file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).

## Examples

``` r
# See vignette("manuscripts"), which draws a figure and a table.
```
