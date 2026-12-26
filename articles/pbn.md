# Get started with pbn

**FAKE DATA**

The manual of pbn is five articles. They build one small fake project
file by file, and run it. This is the first one.

| For this task | Read this article | Section |
|----|----|----|
| Start a project or a version | [Get started with pbn](https://www.rwhite.no/pbn/articles/pbn.md) | [“Creating a project”](#creating-a-project) |
| Start a project or a version | [Change, verify and freeze](https://www.rwhite.no/pbn/articles/change-verify-freeze.md) | [“Freezing a version”](https://www.rwhite.no/pbn/articles/change-verify-freeze.html#freezing-a-version), [“Starting a new version”](https://www.rwhite.no/pbn/articles/change-verify-freeze.html#starting-a-new-version) |
| Change the data or a fake scenario | [Get started with pbn](https://www.rwhite.no/pbn/articles/pbn.md) | [“The data steps”](#the-data-steps) |
| Change the data or a fake scenario | [Check an analysis on fake data](https://www.rwhite.no/pbn/articles/check-on-fake-data.md) | [“The checks of the fake scenarios”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-checks-of-the-fake-scenarios), [“Traps in simulated data”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#traps-in-simulated-data) |
| Change an analysis or an assertion | [Get started with pbn](https://www.rwhite.no/pbn/articles/pbn.md) | [“The analyses and the controls”](#the-analyses-and-the-controls) |
| Change an analysis or an assertion | [Check an analysis on fake data](https://www.rwhite.no/pbn/articles/check-on-fake-data.md) | [“The checks”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-checks) |
| Change a figure or a table | [Manuscripts in a pbn project](https://www.rwhite.no/pbn/articles/manuscripts.md) | [“The figures and the tables”](https://www.rwhite.no/pbn/articles/manuscripts.html#the-figures-and-the-tables), [“The output”](https://www.rwhite.no/pbn/articles/manuscripts.html#the-output) |
| Read what a run did | [Check an analysis on fake data](https://www.rwhite.no/pbn/articles/check-on-fake-data.md) | [“The run log”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-run-log) |
| Correct a finding of [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) | [Change, verify and freeze](https://www.rwhite.no/pbn/articles/change-verify-freeze.md) | [“Checking the project”](https://www.rwhite.no/pbn/articles/change-verify-freeze.html#checking-the-project) |
| Write or build a draft | [Manuscripts in a pbn project](https://www.rwhite.no/pbn/articles/manuscripts.md) | [“Manuscripts”](https://www.rwhite.no/pbn/articles/manuscripts.html#manuscripts) |
| Run the real data on a server | [Running on an air-gapped server](https://www.rwhite.no/pbn/articles/air-gapped-server.md) | [“Running on an air-gapped server”](https://www.rwhite.no/pbn/articles/air-gapped-server.html#running-on-an-air-gapped-server) |
| Choose the style of a descriptive table | [Table 1 styles](https://www.rwhite.no/pbn/articles/table1.md) | [“The installed styles”](https://www.rwhite.no/pbn/articles/table1.html#the-installed-styles) |
| Give the work to an AI agent | [pbn with AI agents](https://www.rwhite.no/pbn/articles/agents.md) | [“What the checks do not catch”](https://www.rwhite.no/pbn/articles/agents.html#what-the-checks-do-not-catch) |
| Choose between pbn, writeit, checkit and swereg | [The packages: checkit, writeit, pbn and swereg](https://www.rwhite.no/pbn/articles/stack.md) | [“Where to start”](https://www.rwhite.no/pbn/articles/stack.html#where-to-start) |

## What pbn is for

Most analysis projects have a layout of their own. A number in a
manuscript then often has no clear path back to the code and the data
that made it. Tests on fake data, where they exist, run apart from the
analysis. pbn gives each project one layout and one run script. The run
script is a `plnr` plan, and the real data is one scenario among fake
ones.

## The layout

Names are lower case, with a few exceptions such as `README.md` and the
initials in a manuscript file name. Each version of the analysis has a
prefix, here `v001_`. A project holds these items at the top level:

``` text
v001_run.R                 the run script of version v001
v001_functions/            the config and the functions of the analysis
results/v001/<scenario>/   the results, the blocks and the output of each scenario
results/v001/fake/         the scenario real of a one-file project on this computer
results/v001/run.md        the log of the last run
results/v001/scenarios.csv the scenarios of CFG$scenarios in the last run
v001_cache_gitexclude/     the cache of the data, which git ignores
v001_test/                 optional testthat files for the functions
v001_check_functions.R     optional checks of the functions
v001_one_file.R            optional run of the real data as one file for a server
v001.frozen.md5            optional md5 of the files of a frozen version
manuscript/blocks.R        the figures and the tables of the paper
manuscript/formatters.R    the formatters of the tables
manuscript/display.md      the display plan
manuscript/built/v001_m01/ the draft m01 of version v001
manuscript/manual/         the drafts that a person edited
guidelines/                the checklists of the reporting guidelines
pbn.yml                    the rules of pbn::check_all()
background/                documents from outside the project, with names that pbn does not check
adhoc/                     work outside the run script
archive/                   old versions and old work, which no rule reads
data_describe/             descriptions of the data
README.md                  what the project is and how to run it
CHANGELOG.md               the changes of each version
AGENTS.md                  the pointer to pbn::rules(), and what no rule checks
.gitignore                 the files that git leaves out
docs/                      the articles of pbn and of writeit, which pbn downloads
```

Commit `docs/` after an update of pbn or writeit, so coworkers get the
articles. pbn never replaces a file there with an older one.
`docs/pbn-<version>/` holds this manual, and `docs/writeit-<version>/`
the articles on manuscripts. pbn downloads them from the two websites
when the installed version is newer than the folder, and then removes
the older folder.

The rest of this article builds a small fake project in a temporary
folder, file by file, and runs it. The project compares a 0/1 outcome
between two groups, `a` and `b`, adjusted for a covariate `x`.

``` r
root <- file.path(tempdir(), "pbn_get_started")
home <- file.path(root, "project")
dir.create(file.path(home, "v001_functions"), recursive = TRUE)
dir.create(file.path(home, "manuscript"))
```

Each project MUST have the file `pbn.yml`. It names the set of house
rules that
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) and
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
use. This project adds one written reason, and the section [“An analysis
kind without a
check”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#an-analysis-kind-without-a-check)
explains it:

``` yaml
extends: pbn_2026_12_22
rules:
  estimates_checked:
    without_check:
      predicted: "It holds the fitted risk of each person, and the paper does not report it."
```

`CHANGELOG.md` has a section `## vNNN` for each version and
`## vNNN_mKK` for each draft, with what changed and why. The rule
`readme_and_changelog` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) fails
a project without `CHANGELOG.md`, without `README.md`, or without one of
these sections:

``` markdown
# Changelog

## v001

- Compared the outcome between the groups a and b, adjusted for x.
```

`AGENTS.md` points an agent to the rules of the project.
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
writes it from a template of pbn, and this project has the same file:

``` r
file.copy(system.file("templates", "AGENTS.md", package = "pbn"), home)
#> [1] TRUE
```

The real data of this fake project is a small csv file in the folder
`data`, next to the project folder. In a real project, this folder holds
the real data, and it is outside the repository. The file has 400 rows,
and the column names of a typical export.

``` r
data_dir <- file.path(root, "data")
dir.create(data_dir)
set.seed(4)
d <- data.frame(id = 1:400, group = rep(c("a", "b"), 200), x = round(rnorm(400, 50, 10)))
d$outcome <- rbinom(400, 1, ifelse(d$group == "b", 0.4, 0.25))
d$outcome[sample(400, 12)] <- NA
d$x[sample(400, 20)] <- NA
names(d) <- c("Person ID", "Group", "X", "Outcome")
data.table::fwrite(d, file.path(data_dir, "d.csv"))
```

## The run script

`v001_run.R` runs every scenario as one `plnr` plan. This is the whole
script. The sections below write the data steps, the config and the
analyses that it reads. [“The checks of the fake
scenarios”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-checks-of-the-fake-scenarios)
writes the assertions, and [“The figures and the
tables”](https://www.rwhite.no/pbn/articles/manuscripts.html#the-figures-and-the-tables)
the blocks:

``` r
pbn::initialize_project(
  version = "v001",
  home = ".",
  folders = c(main = "../data"),
  one_file_home = "N:/durable/project",
  one_file_folders = c(main = "N:/durable/data")
)
# pbn::to_one_file()
scenarios <- pbn::scenarios(CFG)

p <- plnr::Plan$new()
pbn::add_data(p, "d",
  raw = data_raw,
  clean = data_clean,
  cohort = data_cohort,
  after_cohort = data_impute,
  cache = TRUE
)
pbn::add_analyses(p, scenarios, name = "table1", fn = make_table1)
pbn::add_analyses(p, scenarios, name = "models", fn = fit_models, adjust = "x")
pbn::add_analyses(p, scenarios, name = "crude", fn = fit_models, adjust = "none", control = TRUE)
pbn::add_analyses(p, scenarios, name = "predicted", fn = predict_risk)
r <- pbn::run_plan(p, workers = 2)
pbn::save_results(r, p, scenarios, gitexclude = "predicted")
pbn::make_outputs(scenarios)
# pbn::check_one_file()
```

1.  [`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
    sources `v001_functions/`, and declares the folder `main` of the
    real data. It also declares the paths on a server without a network,
    see [“Running on an air-gapped
    server”](https://www.rwhite.no/pbn/articles/air-gapped-server.md).
2.  [`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
    checks `CFG$scenarios` and chooses the scenarios of the run.
3.  [`pbn::add_data()`](https://www.rwhite.no/pbn/reference/add_data.md)
    adds the four steps of the data, and
    [`pbn::add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
    adds each analysis kind.
4.  [`pbn::run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
    runs the plan on 2 workers.
5.  [`pbn::save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
    saves the results, and checks each fake scenario.
6.  [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
    draws the figures and the tables of `manuscript/blocks.R`. At the
    end of the run it prints the findings of
    [`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md),
    see [“Checking the
    project”](https://www.rwhite.no/pbn/articles/change-verify-freeze.html#checking-the-project).

To look at the data at the console, run the script up to
[`pbn::add_data()`](https://www.rwhite.no/pbn/reference/add_data.md).
Then get the data of one scenario and simulation, here simulation 1 of
`real`:

``` r
d <- pbn::get_data(p, "real")$d
```

The path of `main` is relative to the project folder, because the script
runs there. In a real project, run it with `Rscript v001_run.R` from the
project folder.

Three items have `gitexclude` in their names: the cache, a results file
with data for each person, and the results of each simulation. In a git
repository,
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) and
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
stop until git ignores them. So `.gitignore` MUST hold the line
`*gitexclude*`. The two lines before it leave out the results of each
fake scenario, and those of `fake/`. A clone then has the real results
only. Fake data in the folder `real/`, from `fake_real_data = TRUE`, are
the one case that `.gitignore` cannot leave out:

``` text
**/results/v[0-9][0-9][0-9]/*/
!**/results/v[0-9][0-9][0-9]/real/
*gitexclude*
```

## The config and the scenarios

`v001_functions/_cfg.R` holds the config of version v001.
`CFG$scenarios` names each scenario and its number of simulations. The
scenario `real` MUST be there, and it uses the real data. Each other
scenario is fake:

- `known` has 22 rows, with an odds ratio that a person computed by
  hand.
- `null` has 140 simulations where the outcome does not depend on the
  group.
- `confounded` has 140 simulations where `x` raises the chance of group
  `b` and of the outcome.

The column `output` chooses the fake scenarios whose figures and tables
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
draws. Each other column of `CFG$scenarios` is a setting of the
scenario, and
[`?scenarios`](https://www.rwhite.no/pbn/reference/scenarios.md) gives
the rules. `CFG$data` holds the config that the data code reads, and
`CFG$level` is the level of the confidence intervals.

``` r
CFG <- list(
  scenarios = data.frame(
    scenario = c("real", "known", "null", "confounded"),
    sims = c(1, 1, 140, 140),
    output = c(FALSE, TRUE, FALSE, FALSE)
  ),
  data = list(n_imp = 3),
  level = 0.9,
  vars = data.table::data.table(
    var = c("outcome", "x"),
    type = c("bin", "cont")
  )
)
```

The project reports 90% intervals. A check of the coverage of a 95%
interval needs 288 simulations, and this article must build in a short
time. The section [“The
checks”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-checks)
gives the rule.

## The data steps

The data has four steps, and each step has its own file in
`v001_functions/`.
[`pbn::add_data()`](https://www.rwhite.no/pbn/reference/add_data.md)
gets each step as an argument, and runs the steps in this order:

1.  `raw`: `data_raw(scenario, sim)` reads the real file, or makes fake
    data with the same columns.
2.  `clean`: `data_clean(d)` gives the columns clean names.
3.  `cohort`: `data_cohort(d)` applies the exclusions with `cohort`, and
    returns the cohort.
4.  `after_cohort`: `data_impute(cp)` imputes the missing values of `x`.
    The section [“Imputation is
    data”](https://www.rwhite.no/pbn/articles/change-verify-freeze.html#imputation-is-data)
    explains it.

pbn takes the steps apart to count the rows between them. Each exclusion
MUST go through `$exclude_and_track()` in `data_cohort()`, so that the
exclusion table counts it. So `data_clean()` MUST return as many rows as
`data_raw()` gave it, and the cohort MUST start with all of them.
Otherwise the data fails, and the error gives both numbers of rows. The
section [“A cleaning step that drops a
row”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#a-cleaning-step-that-drops-a-row)
shows the error.

`data_raw()` reads the real file `d.csv` of the folder `main`, with
`pbn::folder("main", "d.csv")`. Project code reaches a folder outside
the project only through
[`pbn::folder()`](https://www.rwhite.no/pbn/reference/folder.md). A
project MAY declare more folders, for example
`folders = c(main = "../data", lookup = "../codes")`. pbn records the
name, the size and the modification time of each file under each folder.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) also
computes the md5 of each file, once for a run with the scenario `real`.
So a data file of 60 GB adds the time of one read. The cache compares
the size and the time only. It does not see a file that changed in
place, and kept both. pbn sets the seed to `sim` once, before
`data_raw()`, so each simulation has its own data, and a second run
gives the same data.

``` r
data_raw <- function(scenario, sim) {
  if (scenario == "real") {
    return(data.table::fread(pbn::folder("main", "d.csv")))
  }
  if (scenario == "known") {
    return(data.table::data.table(
      `Person ID` = 1:22,
      Group = rep(c("a", "b"), each = 11),
      X = rep(c(31, 45, 38, 52, 40, 33, 47, 36, 50, 42, 44), 2),
      Outcome = c(rep(c(1, 0, NA), c(2, 8, 1)), rep(c(1, 0, NA), c(6, 4, 1)))
    ))
  }
  conf <- scenario == "confounded"
  x <- stats::rnorm(400, 50, 10)
  b <- stats::rbinom(400, 1, stats::plogis(conf * (x - 50) / 5))
  y <- stats::rbinom(400, 1, stats::plogis(-1 + conf * (0.5 * b + (x - 50) / 10)))
  data.table::data.table(
    `Person ID` = 1:400,
    Group = c("a", "b")[b + 1],
    X = replace(round(x), sample(400, 20), NA),
    Outcome = y
  )
}
```

`README.md` holds the arithmetic of `known` and the truth of
`confounded`, so a reader can check each expected value without R. The
code holds no such explanation. The rule `comment_share` warns on a file
where more than 25% of the lines that are not blank are comments.

``` markdown
# A fake project

This project compares a 0/1 outcome between two groups, a and b, adjusted for a covariate x. To run it, run `pbn::verify("v001")` in this folder.

## The fake scenarios

- `known`: group a has 11 rows, 2 with the outcome, 8 without and 1 missing. Group b has 11 rows, 6 with the outcome, 4 without and 1 missing. The mean of x in group b, without the row with the missing outcome, is 414 / 10 = 41.4. The odds ratio of b against a is (6 / 4) / (2 / 8) = 6.
- `null`: the outcome does not depend on the group or on x.
- `confounded`: x raises the chance of group b and of the outcome. The log odds ratio of b against a, adjusted for x, is 0.5.
```

``` r
data_clean <- function(d) {
  data.table::setnames(d, janitor::make_clean_names(names(d)))
  d[, outcome := as.integer(outcome)]
  d
}
```

``` r
data_cohort <- function(d) {
  cp <- cohort::CohortPipeline$new(d)
  cp$exclude_and_track("root", "missing outcome", "is.na(outcome)")
  cp
}
```

``` r
data_impute <- function(cp) {
  d <- pbn::cohort_data(cp)
  fit <- stats::lm(x ~ group + outcome, data = d)
  miss <- which(is.na(d$x))
  mu <- stats::predict(fit, d[miss])
  for (k in seq_len(CFG$data$n_imp)) {
    col <- paste0("x_", k)
    d[, (col) := x]
    data.table::set(d, miss, col, round(mu + stats::rnorm(length(miss), 0, stats::sigma(fit))))
  }
  d
}
```

The value of `data_cohort()` is a
[`cohort::CohortPipeline`](https://www.rwhite.no/cohort/reference/CohortPipeline.html).
`pbn::cohort_data(cp)` gives its data.table after the exclusions to the
next step. pbn puts the exclusion table of the cohort on the value of
`data_impute()`, so
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
still stores that table.
[`?add_data`](https://www.rwhite.no/pbn/reference/add_data.md) and
[`?cohort_data`](https://www.rwhite.no/pbn/reference/cohort_data.md)
give the rules.

Data that does not fit the four steps, for example data that joins two
cohorts, goes to
[`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md) as one
function: `fn = function(scenario, sim)`. pbn then checks no rows inside
it, and a step after the cohort in `fn` returns its value through
`pbn::keep_exclusions(x, cp)`.

## The analyses and the controls

An action function takes `data` and `argset`, as in any `plnr` plan.
`data$d` is the data of the scenario and simulation. `argset` holds
`scenario`, `sim`, the extra dimensions and the settings.

``` r
make_table1 <- function(data, argset) {
  pbn::table1(data$d, by = "group", vars = CFG$vars)
}

# The predicted risk of each person, from the model of the first imputation.
predict_risk <- function(data, argset) {
  fit <- stats::glm(outcome ~ group + x_1, family = "binomial", data = data$d)
  data.frame(person_id = data$d$person_id, risk = stats::fitted(fit))
}
```

`fit_models()` fits the model once for each imputation, and pools the
log odds ratio of group `b` with Rubin’s rules. The extra dimension
`adjust` chooses the model: `"x"` adjusts for `x`, and `"none"` is the
crude model.

``` r
fit_models <- function(data, argset) {
  if (plnr::is_run_directly()) {
    argset <- pbn::get_argset(p, "confounded", 3, "models")
    data <- pbn::get_data(p, "confounded", 3)
  }
  est <- numeric(0)
  w <- numeric(0)
  for (k in seq_len(CFG$data$n_imp)) {
    rhs <- if (argset$adjust == "none") "group" else paste0("group + x_", k)
    fit <- stats::glm(stats::as.formula(paste("outcome ~", rhs)), family = "binomial", data = data$d)
    est[k] <- stats::coef(fit)[["groupb"]]
    w[k] <- stats::vcov(fit)["groupb", "groupb"]
    pbn::progress(k, CFG$data$n_imp, "imputations")
  }
  # Rubin's rules: the variance within the imputations, plus (1 + 1/m) times
  # the variance between them.
  se <- sqrt(mean(w) + (1 + 1 / length(est)) * stats::var(est))
  z <- stats::qnorm(1 - (1 - CFG$level) / 2)
  data.frame(term = "group b", estimate = mean(est), se = se, lower = mean(est) - z * se, upper = mean(est) + z * se)
}
```

The kind `crude` has `control = TRUE`, so it runs for the fake scenarios
only and never appears in the real results. It is a control: in
`confounded` it MUST be wrong. A crude model without bias shows that the
confounder of the scenario is too weak for a check of the adjusted
model.

## Running the plan

Here [`source()`](https://rdrr.io/r/base/source.html) with
`chdir = TRUE` runs the script, so the plan stays in this R session.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) prints
one line for each scenario and simulation, and
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
prints the assertions. This chunk counts the lines of the data:

``` r
out <- utils::capture.output(source(file.path(home, "v001_run.R"), chdir = TRUE))
data_lines <- grep("^pbn: data", out, value = TRUE)
table(sub("^pbn: data d, [a-z]+ sim_[0-9]{4}: ", "", data_lines))
#> 
#> computed, because there is no cache file. 
#>                                       282
```

plnr ran the data steps once for each of the 282 scenarios and
simulations, and gave the data to every analysis of that simulation.
[`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
adds one analysis for each scenario, simulation and value of the extra
dimensions. pbn adds the analyses `<scenario>__sim_<kkkk>__pbn_n_rows`,
which count the rows of the data for the manifest.

``` r
length(p$analyses)
#> [1] 1409
head(names(p$analyses), 5)
#> [1] "real__sim_0001__pbn_n_rows"  "known__sim_0001__pbn_n_rows"
#> [3] "null__sim_0001__pbn_n_rows"  "null__sim_0002__pbn_n_rows" 
#> [5] "null__sim_0003__pbn_n_rows"
```

`workers = 2` runs the analyses on 2 new R sessions, in a PSOCK cluster,
through the packages future and doFuture. pbn gives each worker the
objects that `v001_functions/` defines and the attached packages, so the
functions find `CFG` and each other. The data and each analysis set
their own seed. So one analysis by hand in this R session gives the
value of the worker:

``` r
by_hand <- p$run_one("confounded__sim_0003__models__1")
#> pbn: data d, confounded sim_0003: reused the cache of 2026-12-26 14:23.
identical(by_hand, r[["confounded__sim_0003__models__1"]])
#> [1] TRUE
```

This holds for functions that depend only on their arguments, the
functions and `CFG` of `v001_functions/`, the attached packages and the
seed. pbn does not copy the R options to the workers.

Each worker runs with 1 thread. Without this, packages such as
data.table, fixest and a threaded BLAS start many threads in each
worker. The computer then runs far more threads than it has cores.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) starts
each worker with `OMP_NUM_THREADS`, `OPENBLAS_NUM_THREADS` and
`MKL_NUM_THREADS` at 1, and calls `data.table::setDTthreads(1)` there.
An analysis that needs more threads sets them in its own code, for
example `data.table::setDTthreads(4)` at the top of its function. With
`workers = 1`, pbn changes no thread setting.
[`?run_plan`](https://www.rwhite.no/pbn/reference/run_plan.md) gives the
caveat of a threaded BLAS.

With 2 or more workers, each worker has 1 thread. A threaded BLAS MAY
then give a matrix product that differs in its last digits from that of
`workers = 1`.

`workers` limits the R sessions of pbn only. An analysis that starts its
own processes in a worker multiplies them, for example with
[`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html). Two
workers that each start 4 processes run 8 processes at the same time.

An analysis MUST NOT change the shared data in place, for example with
`data$d[1, x := 0]`. Every analysis of one scenario and simulation gets
the same data object.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) fails
such an analysis and names the changed columns. Copy the data first with
[`data.table::copy()`](https://rdrr.io/pkg/data.table/man/copy.html).

An analysis MUST NOT change `CFG` or another object of
`v001_functions/`. A later analysis in the same R session would see the
change, so its result would depend on the analyses before it.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) fails
such an analysis, also for the index that a data.table subset such as
`CFG$vars[var == "x"]` adds in place.
[`?add_analyses`](https://www.rwhite.no/pbn/reference/add_analyses.md)
gives the rules.

## Progress

[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) shows
one line for each scenario: its finished analyses, the time since its
start, and a note. In an interactive terminal, it draws the lines again
in place, for example:

``` text
pbn: 4 scenarios, 2 workers, started 14:02, 1m 11s
  real          3/3   analyses       5s  done
  known         4/4   analyses       1s  done
  null        168/560 analyses   1m 05s  models (x, sim 43) imputations 2/3 66%
  confounded    0/560 analyses           waiting
```

The header gives the time since the start of the run. In RStudio, it
draws one line again in place. A run with `Rscript` into a log adds
lines instead, and each line starts with the time since the start of the
run:

``` text
pbn: [12m 05s] null 522/1200 analyses, 8m 53s, about 12m left
```

It adds none in the first 60 seconds of the run, so a short run adds
none. After that, it adds one line when a scenario finishes. A running
scenario gets at most one line every 60 seconds, and only with 10% more
done. The section Progress of
[`?run_plan`](https://www.rwhite.no/pbn/reference/run_plan.md) gives the
rules.

A line counts the failed analyses too, for example
`null 37/1200 analyses, 12 failed`. The time left comes from the
analyses without a failure. The first failed analysis stops the run,
because pbn saves nothing from a run with a failure. The display says so
at once, also in the first 60 seconds of a log:

``` text
pbn: [3s] an analysis of the scenario `real` failed, so the run stops early: no new analysis starts.
```

`fit_models()` calls
[`pbn::progress()`](https://www.rwhite.no/pbn/reference/progress.md) in
its loop over the imputations. While the analysis runs, the line of its
scenario shows its text, as for `null` above. The text holds the kind,
the values of the extra dimensions, the simulation, the step and the
percent. Outside
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md),
[`pbn::progress()`](https://www.rwhite.no/pbn/reference/progress.md)
only checks its arguments, so the function also runs by hand.

[`pbn::progress()`](https://www.rwhite.no/pbn/reference/progress.md)
does nothing in a forked child process, for example inside
[`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html). Call
it in the loop of the analysis, between chunks of the work:

``` r
for (chunk in split(seq_len(2000), ceiling(seq_len(2000) / 100))) {
  est <- c(est, unlist(parallel::mclapply(chunk, one_replicate, mc.cores = 4)))
  pbn::progress(length(est), 2000, "bootstrap")
}
```

## Creating a project

[`pbn::create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
writes a new project at version v001 into a folder that exists. It
writes no file that is already there. Its run script runs each fake
scenario and not `real`. So
[`verify()`](https://www.rwhite.no/pbn/reference/verify.md) gives a PASS
before code reads the real data, and the verdict says that it covers the
fake scenarios only:

``` r
new_home <- file.path(root, "new_project")
dir.create(new_home)
pbn::create_project(home = new_home, folders = c(main = "../data"))
#> create_project(): wrote 17 files in /tmp/RtmpriMcn2/pbn_get_started/new_project. The project is at version v001. Run pbn::verify("v001") in that folder.
list.files(new_home, recursive = TRUE, all.files = TRUE)
#>  [1] ".gitignore"                          
#>  [2] "AGENTS.md"                           
#>  [3] "CHANGELOG.md"                        
#>  [4] "manuscript/blocks.R"                 
#>  [5] "manuscript/display.md"               
#>  [6] "manuscript/formatters.R"             
#>  [7] "pbn.yml"                             
#>  [8] "README.md"                           
#>  [9] "v001_functions/_cfg.R"               
#> [10] "v001_functions/data_clean.R"         
#> [11] "v001_functions/data_cohort.R"        
#> [12] "v001_functions/data_raw.R"           
#> [13] "v001_functions/expect_confounded.R"  
#> [14] "v001_functions/expect_known.R"       
#> [15] "v001_functions/expect_null.R"        
#> [16] "v001_functions/fit_risk_difference.R"
#> [17] "v001_run.R"
out <- utils::capture.output(res <- pbn::verify("v001", home = new_home))
utils::tail(out, 1)
#> [1] "Verdict: PASS on the fake scenarios only. The scenario `real` did not run."
```

Run `git init` right after
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md):
without a repository, the rules `pbn_yml_committed`,
`changelog_with_code` and `gitexclude_not_tracked` pass and check
nothing.

Replace the example `fit_risk_difference.R` and the three files
`expect_known.R`, `expect_null.R` and `expect_confounded.R` with your
own analysis and checks. Name the analysis in `v001_run.R` and
`manuscript/blocks.R`.

`data_raw()` stops for the scenario `real`, with the message to replace
the [`stop()`](https://rdrr.io/r/base/stop.html) with code that reads
the real data. When that code is there, remove the argument `only` of
[`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
in `v001_run.R`.
[`?create_project`](https://www.rwhite.no/pbn/reference/create_project.md)
lists each file.
