# Check an analysis on fake data

**FAKE DATA**

This article is for the person who checks that an analysis gives the
right numbers. It uses the project of [Get started with
pbn](https://www.rwhite.no/pbn/articles/pbn.md) after the first run.
`home` is the folder of that project, and `root` is the folder above it.
`confounded` holds the results of that scenario, from [“The
results”](https://www.rwhite.no/pbn/articles/manuscripts.html#the-results).

## The checks of the fake scenarios

Each fake scenario needs a function `expect_<scenario>(results)`. It
gets the results of the scenario, with one element for each analysis
kind, and returns the assertions on them. `expect_real()` is optional.
The section The checks explains the three below.

`AGENTS.md` has the rules for the fake scenarios. The reason for them is
that a real result has no known answer to compare with. Only fake data
can show that a formula is wrong, and only when an assertion can fail.

The functions go in `expect.R`, or in files `expect_*.R`, directly in
`v001_functions/`. pbn keeps these files apart: an assertion sees `CFG`
and the functions of the analysis, and the analysis sees nothing of
these files. So a number that is there only for a check cannot reach a
result by mistake: the analysis stops with an error. The top level of
such a file holds functions and constants only:

``` r
expect_known <- function(results) {
  t1 <- results$table1
  observed <- c(
    t1$mean[t1$var == "x" & t1$grp == "b"],
    exp(results$crude$estimate)
  )
  expected <- c(41.4, 6)
  data.frame(
    assertion = c("mean of x in group b", "crude odds ratio of b against a"),
    expected = expected,
    observed = observed,
    pass = abs(observed - expected) < 1e-6
  )
}

expect_null <- function(results) {
  pbn::expect_recovers(results$models, truth = 0, level = CFG$level, label = "adjusted model")
}

expect_confounded <- function(results) {
  rbind(
    pbn::expect_recovers(results$models, truth = 0.5, level = CFG$level, label = "adjusted model"),
    pbn::expect_biased(results$crude, truth = 0.5, label = "crude model")
  )
}
```

### Traps in simulated data

Each of these gives fake data that do not hold what their author
planted, or a design that looks better than it is:

- **An effect that is standardised away.** To standardise the outcome
  after you plant the effect divides the effect by the standard
  deviation too. Standardise first, and then add the effect.
- **A share with noise on the logit scale.** With symmetric noise around
  0, the mean of `plogis(qlogis(p) + noise)` is `p` only when `p` is
  0.5. The reason is that
  [`plogis()`](https://rdrr.io/r/stats/Logistic.html) is not linear.
  Find the intercept that gives the mean `p` with
  [`stats::uniroot()`](https://rdrr.io/r/stats/uniroot.html).
- **Equal group sizes.** When the outcome varies as much in each group,
  equal sizes give the smallest standard error for a number of persons.
  So they can flatter a design whose real groups differ in size. Take
  the sizes from what you expect in the real data.
- **Power from a formula with the mean standard error.** A model with a
  wrong standard error, such as one that ignores clusters, then gives a
  wrong power. The power is the share of simulations in which the
  planned test rejects. Do the same in `null`: a share there that is
  above the level of the test by more than, for example, four Monte
  Carlo standard errors means that the test rejects too often, and the
  power is then too high. The spread of the estimates over the
  simulations shows whether the standard error is right.

## The run log

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
writes the log of the run to `results/v001/run.md`, and
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
adds its files to it. Each run replaces the file. The log holds these
items:

- the result of the run, and the failures first
- the scenarios, the cache and the rows of the data, and the exclusion
  tables
- the assertions, the output files and the results files
- the timings
- the history, one line for each run of this version

It holds counts and assertions only, as `check.csv` does. It never holds
the text of an error, because an error message can hold a value of the
data. It gives each error a number, and
`results/v001/run_errors_gitexclude.md` holds the text, out of git.
[`?save_results`](https://www.rwhite.no/pbn/reference/save_results.md)
lists the errors. These are the first sections of the log of the first
run:

``` r
log <- readLines(file.path(home, "results/v001", "run.md"))
cat(log[seq_len(grep("^## Exclusions", log) - 1)], sep = "\n")
```

    #> # Run log of `project`, version v001
    #> 
    #> ## When
    #> 
    #> The run started 2026-12-26 14:22:23 +0000. This section and the sections Timings and History change in every run. The other sections change when the code, the data, the cache, the packages or the files on the disk change.
    #> 
    #> ## Run
    #> 
    #> - Result: All 9 assertions passed.
    #> - Scenarios of this run: real, known, null and confounded.
    #> - The scenario `real` ran on fake real data: the folders of this computer hold fake files in the formats of the real data.
    #> - R version 4.6.2 (2026-10-29).
    #> - Packages: pbn 2027.1.16, plnr 2026.11.19 and cohort 2026.12.23, and 60 other packages, listed in the manifest of each results file.
    #> - Workers: 2.
    #> 
    #> ## Scenarios
    #> 
    #> | Scenario   | Simulations | Analyses |
    #> |------------|------------:|---------:|
    #> | real       |           1 |        3 |
    #> | known      |           1 |        4 |
    #> | null       |         140 |      560 |
    #> | confounded |         140 |      560 |
    #> 
    #> ## Data
    #> 
    #> | Data     | Scenario              | Simulations | Cache        | Rows before exclusions | Rows after exclusions | Rows of the data |
    #> |----------|-----------------------|------------:|--------------|-----------------------:|----------------------:|-----------------:|
    #> | d        | real (fake real data) |           1 | computed 1   |                    400 |                   388 |              388 |
    #> | d        | known                 |           1 | computed 1   |                     22 |                    20 |               20 |
    #> | d        | null                  |         140 | computed 140 |                    400 |                   400 |              400 |
    #> | d        | confounded            |         140 | computed 140 |                    400 |                   400 |              400 |
    #> 
    #> The scenario `real` reads the folder `main` (1 file).
    #> 
    #> The cache line of simulation 1 of each scenario, as run_plan() printed it:
    #> 
    #> ```
    #> pbn: data d, real sim_0001: computed, because there is no cache file.
    #> pbn: data d, known sim_0001: computed, because there is no cache file.
    #> pbn: data d, null sim_0001: computed, because there is no cache file.
    #> pbn: data d, confounded sim_0001: computed, because there is no cache file.
    #> ```

The log is Markdown, so it reads well as plain text and on GitHub. Put
it in git. Only the sections When, Timings and History change in every
run, so `git diff` on the log shows the real changes of a run. The
sections Timings and History come last.

The timings are seconds on the clock. pbn measures each data step and
each analysis where it runs, also on a worker. A scenario runs from the
start of its first data step or analysis to the end of its last one.
With 2 workers the scenarios overlap, so their seconds do not add up to
those of
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md). Each
data step and analysis kind gets the median and the maximum seconds of
one call, and its share of all the seconds:

``` r
cat(log[seq(grep("^## Timings", log), grep("^## History", log) - 1)], sep = "\n")
#> ## Timings
#> 
#> The numbers of this section change in every run. Each one is seconds on the clock. pbn measures a data step and an analysis where it runs, also on a worker.
#> 
#> ### Main session
#> 
#> | Step                                               | Wall seconds |
#> |----------------------------------------------------|-------------:|
#> | run_plan()                                         |         7.78 |
#> | save_results(): build, write and stack the results |         1.97 |
#> | save_results(): the checks of the results          |         1.10 |
#> | save_results(): the expect_ functions              |         0.06 |
#> | save_results() in total                            |         3.22 |
#> | make_outputs(): real                               |         0.96 |
#> | make_outputs(): known                              |         0.23 |
#> 
#> ### Scenarios
#> 
#> A scenario runs from the start of its first data step or analysis to the end of its last one. With workers, the scenarios overlap, so these seconds do not add up to the seconds of run_plan().
#> 
#> | Scenario   | Wall seconds |
#> |------------|-------------:|
#> | real       |         0.40 |
#> | known      |         0.11 |
#> | null       |         3.66 |
#> | confounded |         3.76 |
#> 
#> ### Data steps
#> 
#> | Data | Scenario   | Step         | Calls | Median | Maximum | Share |
#> |------|------------|--------------|------:|-------:|--------:|------:|
#> | d    | real       | raw          |     1 |   0.01 |    0.01 |  0.2% |
#> | d    | real       | clean        |     1 |   0.19 |    0.19 |  2.5% |
#> | d    | real       | cohort       |     1 |   0.09 |    0.09 |  1.1% |
#> | d    | real       | after_cohort |     1 |   0.02 |    0.02 |  0.2% |
#> | d    | known      | raw          |     1 |   0.00 |    0.00 |  0.0% |
#> | d    | known      | clean        |     1 |   0.01 |    0.01 |  0.1% |
#> | d    | known      | cohort       |     1 |   0.00 |    0.00 |  0.0% |
#> | d    | known      | after_cohort |     1 |   0.00 |    0.00 |  0.1% |
#> | d    | null       | raw          |   140 |   0.00 |    0.01 |  0.6% |
#> | d    | null       | clean        |   140 |   0.01 |    0.18 |   13% |
#> | d    | null       | cohort       |   140 |   0.00 |    0.07 |  2.4% |
#> | d    | null       | after_cohort |   140 |   0.00 |    0.01 |  6.5% |
#> | d    | confounded | raw          |   140 |   0.00 |    0.00 |  0.6% |
#> | d    | confounded | clean        |   140 |   0.01 |    0.01 |   11% |
#> | d    | confounded | cohort       |   140 |   0.00 |    0.00 |  1.4% |
#> | d    | confounded | after_cohort |   140 |   0.00 |    0.01 |  6.3% |
#> 
#> ### Analysis kinds
#> 
#> | Scenario   | Kind      | Analyses | Median | Maximum | Share |
#> |------------|-----------|---------:|-------:|--------:|------:|
#> | real       | table1    |        1 |   0.01 |    0.01 |  0.1% |
#> | real       | models    |        1 |   0.03 |    0.03 |  0.4% |
#> | real       | predicted |        1 |   0.00 |    0.00 |  0.0% |
#> | known      | table1    |        1 |   0.00 |    0.00 |  0.1% |
#> | known      | models    |        1 |   0.00 |    0.00 |  0.1% |
#> | known      | crude     |        1 |   0.00 |    0.00 |  0.1% |
#> | known      | predicted |        1 |   0.00 |    0.00 |  0.0% |
#> | null       | table1    |      140 |   0.00 |    0.01 |  4.6% |
#> | null       | models    |      140 |   0.01 |    0.04 |   11% |
#> | null       | crude     |      140 |   0.00 |    0.01 |  9.1% |
#> | null       | predicted |      140 |   0.00 |    0.01 |  2.9% |
#> | confounded | table1    |      140 |   0.00 |    0.01 |  4.6% |
#> | confounded | models    |      140 |   0.00 |    0.01 | 10.0% |
#> | confounded | crude     |      140 |   0.00 |    0.01 |  8.3% |
#> | confounded | predicted |      140 |   0.00 |    0.00 |  2.6% |
#> 
#> Median and Maximum are the seconds of one call. Share is the part of the seconds of all data steps and analyses of the run.
```

The section History has one line for each run of this version, oldest
first, with its result and the wall seconds of its steps. At its start,
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) adds the
line “did not finish”, and the full log replaces it. A run that R stops
thus keeps that line. The history is in `run.md` only, so a deleted
`run.md` starts it again. The section A check that goes red below adds
lines to it.

## The checks

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
calls `expect_<scenario>()` on the results of each fake scenario, and
writes the assertions to `check.csv`. It stops when one did not pass.

`expect_known()` tests two outputs against numbers that a person
computed by hand. It does not test how the analysis behaves on data as
large or as untidy as the real data. To check an adjusted model by hand,
give `known` two strata of the covariate with the same odds ratio in
each: the model returns it.

`expect_null()` and `expect_confounded()` are recovery checks.
[`pbn::expect_recovers()`](https://www.rwhite.no/pbn/reference/expect_recovers.md)
checks the bias, the standard error and the coverage of the estimate
over the simulations. Each limit comes from the Monte Carlo standard
error of the measure.
[`pbn::expect_biased()`](https://www.rwhite.no/pbn/reference/expect_biased.md)
checks that the control is biased. These are the assertions of
`confounded`:

``` r
knitr::kable(utils::read.csv(file.path(home, "results/v001", "confounded", "check.csv")))
```

| assertion | expected | observed | pass |
|:---|:---|:---|:---|
| adjusted model: bias of estimate against 0.5 | \|bias\| \<= 0.0932 (3.89 MCSE); can detect \|bias\| of 0.113 | 0.031; 140 of 140 simulations | TRUE |
| adjusted model: model SE of estimate against its SD | \|relative error\| \<= 23.6% (3.89 MCSE); can detect ModSE/EmpSE of 0.772 or 1.37 | +1.1% (ModSE 0.286, EmpSE 0.283); 140 of 140 simulations | TRUE |
| adjusted model: coverage of 0.5 by the 90% interval | 0.801 to 0.999 (3.89 MCSE); can detect coverage of 0.771 | 0.914; 140 of 140 simulations | TRUE |
| crude model: bias of estimate against 0.5, a control | \|bias\| \> 0.0715 (3.89 MCSE); can detect \|bias\| of 0.087 | 1.05; 140 of 140 simulations | TRUE |

The limit of the bias is 3.89 Monte Carlo standard errors, a number that
pbn fixes before any run. The Monte Carlo standard error is the standard
deviation of the estimates, divided by the square root of the number of
simulations:

``` r
est <- confounded$models$estimate
mcse <- stats::sd(est) / sqrt(length(est))
c(bias = mean(est) - 0.5, mcse = mcse, limit = 3.89 * mcse)
#>       bias       mcse      limit 
#> 0.03102118 0.02395414 0.09318160
```

“can detect” is the smallest error that the check finds with a
probability of 80% at this number of simulations. A row passes when
`observed` is inside the limit in `expected`, and a large “can detect”
means that the row passes almost anything.

Give the checks the estimate on the scale where it is near normal: a log
odds ratio, with a truth on the log scale. Below 100 simulations, or 137
for the coverage at the level 0.9, each assertion fails with “too few
simulations to check”. `expect_recovers(coverage = FALSE)` makes no
coverage assertion, so 100 simulations are enough, and `x` needs no
`lower` and `upper`.
[`?expect_recovers`](https://www.rwhite.no/pbn/reference/expect_recovers.md)
gives the formulas, the rule for missing estimates and the probability
of a false alarm. The SE of the relative error of the model SE assumes a
normal estimate, and an `se` independent of the estimate.

The crude model does not recover the truth of `confounded`. These are
the assertions that a wrong analysis gets:

``` r
pbn::expect_recovers(confounded$crude, truth = 0.5, level = CFG$level, label = "crude model")[, c("assertion", "observed", "pass")]
#>                                          assertion
#> 1        crude model: bias of estimate against 0.5
#> 2 crude model: model SE of estimate against its SD
#> 3 crude model: coverage of 0.5 by the 90% interval
#>                                                   observed  pass
#> 1                             1.05; 140 of 140 simulations FALSE
#> 2 +6.0% (ModSE 0.231, EmpSE 0.218); 140 of 140 simulations  TRUE
#> 3                            0.000; 140 of 140 simulations FALSE
```

### An analysis kind without a check

A new analysis kind can have a wrong formula and no assertion on its
numbers. So
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
tests the assertions of each fake scenario after they pass. It changes
numbers of one kind at a time, in memory, and calls
`expect_<scenario>()` again. A kind is checked when an assertion then
fails in one scenario or more. An assertion on the number of rows or on
the names of the columns does not fail, so it is no check of an
estimate. When a column of a kind has decimals, such as an estimate,
only such columns change. An assertion on a year or a count alone is
then no check either. So `expect_known()` checks the mean of `x` in
`table1`, and no count. The manifest records the result for each kind
without `control = TRUE`:

``` r
pbn::read_results("v001", scenario = "known", home = home)$manifest$estimates_checked
#>        table1        models     predicted 
#>     "checked" "not_checked" "not_checked"
pbn::read_results("v001", scenario = "null", home = home)$manifest$estimates_checked
#>        table1        models     predicted 
#> "not_checked"     "checked" "not_checked"
```

The rule `estimates_checked` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) fails
a kind that no fake scenario checks. Here that is `predicted`. There are
two ways to correct it:

- Add an assertion on the numbers of the kind to an `expect_` function,
  and run the script again.
- Write in `pbn.yml` why the kind needs no check, as this project does
  for `predicted`. A person decides the reason, and no run is necessary.
  An empty reason stops
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md).

A good reason says what the kind holds, and why a wrong number there
does not reach the paper or fails somewhere else. A kind without a
number, such as a table of formatted text, needs a reason too. The rule
does not show that an expected value is right: a person confirms the
expected values.
[`?save_results`](https://www.rwhite.no/pbn/reference/save_results.md)
describes the test.

### A check that goes red

The runs below need the scenarios `real` and `known` only. Change the
line of
[`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
in `v001_run.R`, so that each run takes a few seconds:

``` r
run_file <- file.path(home, "v001_run.R")
script <- readLines(run_file)
script <- sub("pbn::scenarios(CFG)", 'pbn::scenarios(CFG, only = c("real", "known"))', script, fixed = TRUE)
writeLines(script, run_file)
grep("pbn::scenarios", script, value = TRUE)
#> [1] "scenarios <- pbn::scenarios(CFG, only = c(\"real\", \"known\"))"
```

`run_lines()` runs the script in a new R session, and shows the lines of
the data:

``` r
run_lines <- function(status = 0) {
  out <- callr::rscript(run_file, wd = home, show = FALSE, fail_on_status = FALSE)
  stopifnot(out$status == status)
  lines <- grep("^pbn: data", strsplit(out$stdout, "\r?\n")[[1]], value = TRUE)
  cat(lines, sep = "\n")
  invisible(lines)
}
```

An assertion that never failed shows nothing. So make one small error in
the analysis on purpose: swap the two branches of the `if` in
`fit_models()`. The crude model is then adjusted for `x`, and the
adjusted model is crude. Keep a copy of the file first.

``` r
file <- file.path(home, "v001_functions", "fit_models.R")
file.copy(file, file.path(root, "fit_models_copy.R"))
#> [1] TRUE
code <- readLines(file)
code <- sub('"group" else paste0("group + x_", k)', 'paste0("group + x_", k) else "group"', code, fixed = TRUE)
writeLines(code, file)
grep("rhs <-", readLines(file), value = TRUE)
#> [1] "    rhs <- if (argset$adjust == \"none\") paste0(\"group + x_\", k) else \"group\""
red <- run_lines(status = 1)
#> pbn: data d, real sim_0001: reused the cache of 2026-12-26 14:22.
#> pbn: data d, known sim_0001: reused the cache of 2026-12-26 14:22.
cat(readLines(file.path(home, "results/v001", "known", "check.csv")), sep = "\n")
#> "assertion","expected","observed","pass"
#> "mean of x in group b",41.4,41.4,TRUE
#> "crude odds ratio of b against a",6,7.0369269141867,FALSE
```

The real data runs through the same functions as the fake data. A fake
scenario with expected values thus tests the analysis that gives the
real results. On the real data, the swapped models give plausible odds
ratios and no error. Only the planted odds ratio shows the mistake. The
results files stay, so that you can find the fault, but
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
stops on them:

``` r
pbn::read_results("v001", scenario = "known", home = home)
#> Error:
#> ! /tmp/RtmprOoNyP/pbn_get_started/project/results/v001/known/check.csv holds an assertion that did not pass, so read_results() does not read /tmp/RtmprOoNyP/pbn_get_started/project/results/v001/known/results.qs2. Fix the analysis and run it again. To look at the results for debugging, read them with qs2::qs_read("/tmp/RtmprOoNyP/pbn_get_started/project/results/v001/known/results.qs2").
```

The same code gave the real results of this run, so
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
stops on them too.
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
records each fake scenario with a failed assertion in
`manifest$failed_fake_checks` of the real results:

``` r
pbn::read_results("v001", home = home)
#> Error:
#> ! manifest$failed_fake_checks of /tmp/RtmprOoNyP/pbn_get_started/project/results/v001/fake/results.qs2 names a fake scenario with a failed assertion: "known". Its assertions are in /tmp/RtmprOoNyP/pbn_get_started/project/results/v001/known/check.csv. Correct the analysis, and run the scenario "real" again with the fake scenarios. To look at the results for debugging, read them with qs2::qs_read("/tmp/RtmprOoNyP/pbn_get_started/project/results/v001/fake/results.qs2").
```

To call an assertion by hand at the console, take it with
`pbn::get_expect("known")`, after
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
[`?get_expect`](https://www.rwhite.no/pbn/reference/get_expect.md) shows
the call.

Put the copy back, and run the script again. Its assertions pass.

``` r
file.copy(file.path(root, "fit_models_copy.R"), file, overwrite = TRUE)
#> [1] TRUE
green <- run_lines()
#> pbn: data d, real sim_0001: reused the cache of 2026-12-26 14:22.
#> pbn: data d, known sim_0001: reused the cache of 2026-12-26 14:22.
```

### A cleaning step that drops a row

Make `data_clean()` drop the rows with a missing outcome. That is an
exclusion, and it belongs in `data_cohort()`, where it is already. Keep
a copy of the file first, and show the first failed analysis:

``` r
clean_file <- file.path(home, "v001_functions", "data_clean.R")
file.copy(clean_file, file.path(root, "data_clean_copy.R"))
#> [1] TRUE
code <- sub("^  d$", "  d[!is.na(outcome)]", readLines(clean_file))
writeLines(code, clean_file)
out <- callr::rscript(run_file, wd = home, show = FALSE, fail_on_status = FALSE)
lines <- strsplit(out$stdout, "\r?\n")[[1]]
cat(lines[grep(" failed:$", lines)[1] + 0:1], sep = "\n")
#> pbn: the analysis real__sim_0001__pbn_n_rows failed:
#> The data function 'd' failed: The step clean of the data "d" returned 388 rows, but the step raw returned 400 rows. The step clean MUST return a data.frame with the same number of rows. Put each exclusion in the step cohort, with $exclude_and_track(), so that pbn counts it.
```

Each analysis gets the failed data, so each one fails, and
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
does not run. In a longer run, the first failed analysis stops the run,
and the analyses after it do not run.
[`?run_plan`](https://www.rwhite.no/pbn/reference/run_plan.md) gives the
rules of the stop. Put the copy back:

``` r
file.copy(file.path(root, "data_clean_copy.R"), clean_file, overwrite = TRUE)
#> [1] TRUE
```

The checks between the steps compare the number of rows, not which rows.
A `data_clean()`, or a `data_cohort()` before `$new()`, that drops one
row and repeats another passes. pbn does not check the rows of the step
`after_cohort`.
