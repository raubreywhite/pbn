# Run a version and check the project

`verify()` runs `<version>_run.R` in a new R session, and then checks
the project with the rules of
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md).
It prints a short verdict: the exit status of the run, each scenario
checked and each one missing, each failed assertion of `check.csv`, and
each FAIL and WARN finding.

## Usage

``` r
verify(version, home = ".")
```

## Arguments

- version:

  The version, `"v"` and two digits, for example `"v01"`.

- home:

  The project folder. The run script runs with it as the working
  directory, as `Rscript v01_run.R` does when you start it there.

## Value

Invisibly, a list with four elements. `status` is the exit status of the
run. `assertions` is a data.frame of the failed assertions, with the
columns `file`, `assertion`, `expected` and `observed`. `scenarios` is a
data.frame with the columns `scenario`, `result` and `detail`. `result`
is `"checked"`, `"missing"` or `"no function"`, and `detail` says why a
scenario is not checked. `findings` holds the findings, as
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
returns them.

## Details

The new R session is that of
[`callr::rscript()`](https://callr.r-lib.org/reference/rscript.html),
with the library paths of this session. The output of the run shows as
it comes.

`verify()` reads only the `check.csv` files of this run. These are the
files `<version>_results/<scenario>/check.csv` that changed at or after
the start of the run. Before the run starts, `verify()` waits for the
next whole second, up to 1 second, and that second is the start. So a
`check.csv` of an earlier run is older than the start, also on a file
system that keeps the time of a change in whole seconds. The failed
assertions are the rows of these files with a value of `pass` that is
not `TRUE`.

[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
records the scenarios of `CFG$scenarios` in
`<version>_results/scenarios.csv` during the run, and `verify()` reads
the record of this run. These scenarios MUST have a check in this run:

- each scenario of `CFG$scenarios` other than `real` that has a function
  `expect_<scenario>()`. This holds also when the run script leaves it
  out with the argument `only` of
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md).

- `real`, when the run wrote its results and there is an
  `expect_real()`.

A scenario is missing when the run wrote no `check.csv` for it. It is
also missing when R cannot read the file, or when the file has no column
`pass` or no row. A fake scenario without `expect_<scenario>()` does not
change the verdict, and `verify()` names it on a line of its own.

The verdict is FAIL when one of these is true:

- the run ends with a status other than 0.

- the run wrote no `check.csv`. Then it checked no fake scenario, for
  example because it stopped before
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md).

- a scenario is missing.

- there is no record of this run that `verify()` can read, for example
  because the run stopped before
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md).

- a `check.csv` of the run has a failed assertion.

- a rule of
  [`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
  fails.

Each reason other than the last holds at each level of the rule
`scenario_checks` in `pbn.yml`, also `off`.

Else the verdict is PASS. The last line names each reason of a FAIL. A
PASS of a run that did not write `<version>_results/real/results.qs2`,
or `<version>_results/fake/results.qs2` in a one-file project, has the
last line
`` Verdict: PASS on the fake scenarios only. The scenario `real` did not run. ``
When the manifest of these results has `fake_real_data = TRUE`, as in
each one-file project on its own computer, the last line is
`` Verdict: PASS on fake data only. The scenario `real` ran on fake real data. ``
When R cannot read `fake_real_data` there, the last line says so. Each
of these three is still a PASS, and none of them counts as a run on real
data. In a non-interactive R session, `verify()` quits R with status 1
after a verdict FAIL, as
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
does.

## See also

Other checks:
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md),
[`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)

## Examples

``` r
if (FALSE) { # interactive()
pbn::verify("v01")
}
```
