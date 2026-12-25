# Get started with pbn

**FAKE DATA**

This article is the manual of pbn. It builds one small fake project file
by file, and runs it.

| For this task | Read this section |
|----|----|
| Start a project or a version | “Creating a project”, “Starting a new version” |
| Change the data or a fake scenario | “The data steps”, “Traps in simulated data” |
| Change an analysis or an assertion | “The analyses and the controls”, “The checks” |
| Change a figure or a table | “The figures and the tables”, “The output” |
| Correct a finding of [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) | “Checking the project” |
| Write or build a draft | “Manuscripts” |
| Run the real data on a server | “Running on an air-gapped server” |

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
docs/                      this manual and the article of writeit, which pbn copies
```

Commit `docs/` after an update of pbn or writeit, so coworkers get the
manuals. pbn never replaces a file there with an older one.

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
use. This project adds one written reason, and the section An analysis
kind without a check explains it:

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
script, and the sections below write each file that it reads:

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
    see “Running on an air-gapped server”.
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
    see “Checking the project”.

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
time. The section The checks gives the rule.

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
    The section Imputation is data explains it.

pbn takes the steps apart to count the rows between them. Each exclusion
MUST go through `$exclude_and_track()` in `data_cohort()`, so that the
exclusion table counts it. So `data_clean()` MUST return as many rows as
`data_raw()` gave it, and the cohort MUST start with all of them.
Otherwise the data fails, and the error gives both numbers of rows. The
section A cleaning step that drops a row shows the error.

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

## The figures and the tables

`manuscript/blocks.R` declares each figure and each table of the paper,
and each number of its text. It assigns one list `blocks`. Each element
is a
[`writeit::block()`](https://www.rwhite.no/writeit/reference/block.html),
from the package [writeit](https://www.rwhite.no/writeit/). Its first
argument is a function of the results that returns a data.frame of raw
numbers:

``` r
draw_outcome <- function(x) {
  return(
    ggplot2::ggplot(x, ggplot2::aes(x = group, y = pct)) +
      ggplot2::geom_col(width = 0.6, fill = "grey40") +
      ggplot2::expand_limits(y = 0) +
      ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.01))) +
      ggplot2::labs(x = "Group", y = "With the outcome (%)") +
      ggplot2::theme_classic(base_size = 13)
  )
}

blocks <- list(
  outcome = writeit::block(
    function(results) {
      t1 <- results$table1
      t1 <- t1[t1$var == "outcome" & t1$grp != "All", ]
      return(data.frame(group = t1$grp, pct = t1$pct))
    },
    figure = writeit::figure("fig_1_outcome", draw_outcome, width = 5, height = 4, formats = "png")
  ),
  characteristics = writeit::block(
    function(results) {
      t1 <- results$table1
      return(data.frame(
        variable = t1$var, group = t1$grp, n = t1$n,
        events = t1$events, pct = t1$pct, mean = t1$mean, sd = t1$sd
      ))
    },
    format = "table1_cells",
    table = writeit::table_sheet("tab_1_characteristics")
  ),
  exclusions = writeit::block(
    function(results) {
      e <- results$exclusions
      return(data.frame(n = e$n_after[nrow(e)], total = e$n_before[1]))
    },
    format = "n_pct"
  ),
  odds_ratio = writeit::block(
    function(results) {
      m <- results$models
      return(data.frame(est = exp(m$estimate), lo = exp(m$lower), hi = exp(m$upper)))
    },
    format = "or_90"
  )
)
```

`format` names the function that turns the numbers into text. writeit
has house formatters such as `n_pct`. A project formatter goes in
`manuscript/formatters.R`. This project needs two, because the house
formatter `ci` prints a 95% interval and `CFG$level` is 0.9:

``` r
table1_cells <- function(x) {
  value <- ifelse(
    is.na(x$events),
    sprintf("%.1f (%.1f)", x$mean, x$sd),
    sprintf("%.0f (%.1f%%)", x$events, x$pct)
  )
  return(data.frame(variable = x$variable, group = x$group, n = sprintf("%.0f", x$n), value = value))
}

or_90 <- function(x) {
  return(sprintf(
    "Odds ratio of group b against a, adjusted for x: %.2f (90%% CI %.2f to %.2f)",
    x$est, x$lo, x$hi
  ))
}
```

These rules apply to `blocks.R`:

- A definition that only the drawings use MUST have a name that starts
  with `draw_`. A change of it makes the figures old and no number.
- A block function MUST name the package of each function that it calls.
  It MAY call the functions and the constants of `v001_functions/`, such
  as `CFG`.
- A block reads one results file, `results.qs2`, and never the kinds of
  `gitexclude`. A block of a scenario with more than 1 simulation reads
  simulation 1.
- A block MUST work on the results of each fake scenario too, because
  each run makes the blocks of each scenario.

[`?writeit::block`](https://www.rwhite.no/writeit/reference/block.html)
and
[`?writeit::blocks_stamp`](https://www.rwhite.no/writeit/reference/blocks_stamp.html)
give the whole shape of the file.

## Running the plan

Here [`source()`](https://rdrr.io/r/base/source.html) with
`chdir = TRUE` runs the script, so the plan stays in this R session.
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) prints
one line for each scenario and simulation, and
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
prints the assertions. This chunk counts the lines of the data:

``` r
out <- utils::capture.output(source(file.path(home, "v001_run.R"), chdir = TRUE))
#> pbn: wrote docs/pbn.md (pbn 2027.1.15) and docs/writing-a-manuscript.md (writeit 2027.1.7).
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
#> pbn: data d, confounded sim_0003: reused the cache of 2026-12-25 02:25.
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

## The results

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
wrote one results object for each scenario and simulation. Each scenario
has one `results.qs2`, and `blocks.qs2` with the raw values of the
blocks. A fake scenario also has `check.csv`, the table of its
assertions. For more than 1 simulation, `results.qs2` holds the
simulations stacked. The results of each simulation are in
`sims_gitexclude/`. git tracks `real/`, `run.md` and `scenarios.csv`,
and no result of a fake scenario. `run.md` shows the assertions of the
last run in a clone too. Here `sim_<kkkk>` stands for the 140
simulations:

``` r
files <- list.files(file.path(home, "results/v001"), recursive = TRUE)
unique(sub("sim_[0-9]{4}", "sim_<kkkk>", files))
#>  [1] "confounded/blocks.qs2"                               
#>  [2] "confounded/check.csv"                                
#>  [3] "confounded/results_gitexclude.qs2"                   
#>  [4] "confounded/results.qs2"                              
#>  [5] "confounded/sims_gitexclude/sim_<kkkk>_gitexclude.qs2"
#>  [6] "confounded/sims_gitexclude/sim_<kkkk>.qs2"           
#>  [7] "fake/blocks.qs2"                                     
#>  [8] "fake/output.drawn.tsv"                               
#>  [9] "fake/output/fake_data_data_behind_figures.xlsx"      
#> [10] "fake/output/fake_data_fig_1_outcome.png"             
#> [11] "fake/output/fake_data_tables.xlsx"                   
#> [12] "fake/results_gitexclude.qs2"                         
#> [13] "fake/results.qs2"                                    
#> [14] "known/blocks.qs2"                                    
#> [15] "known/check.csv"                                     
#> [16] "known/output.drawn.tsv"                              
#> [17] "known/output/fake_data_data_behind_figures.xlsx"     
#> [18] "known/output/fake_data_fig_1_outcome.png"            
#> [19] "known/output/fake_data_tables.xlsx"                  
#> [20] "known/results_gitexclude.qs2"                        
#> [21] "known/results.qs2"                                   
#> [22] "null/blocks.qs2"                                     
#> [23] "null/check.csv"                                      
#> [24] "null/results_gitexclude.qs2"                         
#> [25] "null/results.qs2"                                    
#> [26] "null/sims_gitexclude/sim_<kkkk>_gitexclude.qs2"      
#> [27] "null/sims_gitexclude/sim_<kkkk>.qs2"                 
#> [28] "run.md"                                              
#> [29] "scenarios.csv"
```

This project is a one-file project: `v001_run.R` gives `one_file_home`,
see “Running on an air-gapped server”. So the scenario `real` of this
computer is in `results/v001/fake/`, and its manifest has `fake = TRUE`.
`results/v001/real/` holds only the real results that come back from the
server. Only
[`pbn::import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
writes there, see “Running on an air-gapped server”. In a project that
is not one-file, `real` is in `results/v001/real/`.
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
and
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
find the folder themselves.

`fake/` stands in for the real results. It is not one of the fake
scenarios, which have planted effects and an `expect_` function, so
[`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
refuses the name `fake`.

A results object is a named list. The first element is `manifest`, and
the second is `exclusions`, the exclusion table of the cohort. Then
comes one element for each analysis kind. The data.frames of one kind
are row-bound, with the extra dimension `adjust` as the first column.
[`?save_results`](https://www.rwhite.no/pbn/reference/save_results.md)
gives the rules.

``` r
res <- pbn::read_results("v001", home = home)
names(res)
#> [1] "manifest"   "exclusions" "table1"     "models"     "predicted"
res$exclusions
#>   data            step n_before n_excluded n_after
#> 1    d missing outcome      400         12     388
res$models
#>   adjust    term estimate        se     lower     upper
#> 1      x group b 0.560694 0.2267864 0.1876635 0.9337245
```

[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
reads the real results by default. With `scenario`, it reads the results
of a fake scenario, and with `sim` one simulation from
`sims_gitexclude/`. A clone of the repository has no such file, so
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
with `sim` then stops and says how to make the file. The stacked results
of `confounded` have a first column `sim`:

``` r
confounded <- pbn::read_results("v001", scenario = "confounded", home = home)
head(confounded$models, 3)
#>   sim adjust    term  estimate        se      lower     upper
#> 1   1      x group b 0.6138863 0.2640282  0.1795986 1.0481741
#> 2   2      x group b 0.1540285 0.2794747 -0.3056665 0.6137234
#> 3   3      x group b 0.6156965 0.2775615  0.1591484 1.0722446
```

[`writeit::write_results()`](https://www.rwhite.no/writeit/reference/write_results.html)
writes each results file with its manifest, which records where the
results come from. It holds the date, the scenario and the simulation.
It also holds the versions of R and of the packages of this R session
and of the workers. `fake` is `TRUE` for each fake scenario, and for
real results from fake real data. `source_md5` holds the md5 of each
file in `v001_functions/`. No file of `manuscript/` is there, so a
change of a figure keeps the results current. `run_script_md5` holds the
md5 of `v001_run.R` without the paths of the server and the two
commented lines. So a run script that gains them keeps its results
current.
[`?initialize_project`](https://www.rwhite.no/pbn/reference/initialize_project.md)
gives the rule. For the real data, `data_files` holds the name, the
size, the modification time and the md5 of each data file. The name is
`<folder>/<path in the folder>`, for example `main/d.csv`. It never
holds the path of a folder. So the same files in another place give the
same results, when the copy keeps the modification times. A copy with
new times looks like changed data, and the cache computes the data
again. For a fake scenario, `fake_md5` holds the md5 of the code of the
data steps and of each function of `v001_functions/` that they call.
`n_rows_data` holds the number of rows of the data after the exclusions.

``` r
str(res$manifest[c("scenario", "sim", "sims", "data_files", "n_rows_data", "n_rows_before_exclusions", "analyses")])
#> List of 7
#>  $ scenario                : chr "real"
#>  $ sim                     : int 1
#>  $ sims                    : int 1
#>  $ data_files              :'data.frame':    1 obs. of  4 variables:
#>   ..$ file : chr "main/d.csv"
#>   ..$ size : num 4266
#>   ..$ mtime: num 1.8e+09
#>   ..$ md5  : chr "179004ea822c9ea08e7772775a477930"
#>  $ n_rows_data             : Named int 388
#>   ..- attr(*, "names")= chr "d"
#>  $ n_rows_before_exclusions: Named int 400
#>   ..- attr(*, "names")= chr "d"
#>  $ analyses                :'data.frame':    3 obs. of  3 variables:
#>   ..$ analysis: chr [1:3] "table1" "models" "predicted"
#>   ..$ control : logi [1:3] FALSE FALSE FALSE
#>   ..$ file    : chr [1:3] "results.qs2" "results.qs2" "results_gitexclude.qs2"
```

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
checks each results object with
[`writeit::check_results()`](https://www.rwhite.no/writeit/reference/check_results.html)
and with the rules of pbn on the manifest before it writes anything. It
stops on a fitted model or a function in the results. It also stops on a
table with one row for each row of the data, before or after the
exclusions. That check compares sizes only, so check the small groups by
hand.

### Results with data for each person

The real results file goes to git, so it MUST NOT hold one row for each
person. Some results do: fitted models, the imputations, or the
predicted risk of `predict_risk()`.
`save_results(gitexclude = "predicted")` writes that kind to
`results_gitexclude.qs2`, beside `results.qs2`, and to
`sim_<kkkk>_gitexclude.qs2` for each simulation. The line `*gitexclude*`
of `.gitignore` keeps that file out of git.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
reads both files and returns one list:

``` r
list.files(file.path(home, "results/v001", "fake"))
#> [1] "blocks.qs2"             "output"                 "output.drawn.tsv"      
#> [4] "results_gitexclude.qs2" "results.qs2"
nrow(res$predicted)
#> [1] 388
```

A coauthor who clones the repository has no `results_gitexclude.qs2`.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
then returns the other elements, with one warning:

``` r
private <- file.path(home, "results/v001", "fake", "results_gitexclude.qs2")
file.rename(private, file.path(root, "kept.qs2"))
#> [1] TRUE
names(pbn::read_results("v001", home = home))
#> Warning: The manifest names the analysis kinds predicted in
#> /tmp/RtmptMHf96/pbn_get_started/project/results/v001/fake/results_gitexclude.qs2,
#> and that file is missing, for example in a clone of the repository.
#> read_results() returns the other elements.
#> [1] "manifest"   "exclusions" "table1"     "models"
file.rename(file.path(root, "kept.qs2"), private)
#> [1] TRUE
```

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
and [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) do
not check what the kinds in `gitexclude` hold, so `predicted` passes the
check of the rows of the data. The rule `gitexclude_not_tracked` fails
when git tracks a path with `gitexclude` in its name.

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
lists the errors. These are the first sections of the log of the run
above:

``` r
log <- readLines(file.path(home, "results/v001", "run.md"))
cat(log[seq_len(grep("^## Exclusions", log) - 1)], sep = "\n")
```

    #> # Run log of `project`, version v001
    #> 
    #> ## When
    #> 
    #> The run started 2026-12-25 02:25:30 +0000. This section and the sections Timings and History change in every run. The other sections change when the code, the data, the cache, the packages or the files on the disk change.
    #> 
    #> ## Run
    #> 
    #> - Result: All 9 assertions passed.
    #> - Scenarios of this run: real, known, null and confounded.
    #> - The scenario `real` ran on fake real data: the folders of this computer hold fake files in the formats of the real data.
    #> - R version 4.6.2 (2026-10-29).
    #> - Packages: pbn 2027.1.15, plnr 2026.11.19 and cohort 2026.12.23, and 60 other packages, listed in the manifest of each results file.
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
#> | run_plan()                                         |         7.53 |
#> | save_results(): build, write and stack the results |         1.96 |
#> | save_results(): the checks of the results          |         0.99 |
#> | save_results(): the expect_ functions              |         0.07 |
#> | save_results() in total                            |         3.11 |
#> | make_outputs(): real                               |         0.90 |
#> | make_outputs(): known                              |         0.22 |
#> 
#> ### Scenarios
#> 
#> A scenario runs from the start of its first data step or analysis to the end of its last one. With workers, the scenarios overlap, so these seconds do not add up to the seconds of run_plan().
#> 
#> | Scenario   | Wall seconds |
#> |------------|-------------:|
#> | real       |         0.47 |
#> | known      |         0.10 |
#> | null       |         3.52 |
#> | confounded |         3.65 |
#> 
#> ### Data steps
#> 
#> | Data | Scenario   | Step         | Calls | Median | Maximum | Share |
#> |------|------------|--------------|------:|-------:|--------:|------:|
#> | d    | real       | raw          |     1 |   0.01 |    0.01 |  0.2% |
#> | d    | real       | clean        |     1 |   0.32 |    0.32 |  4.1% |
#> | d    | real       | cohort       |     1 |   0.06 |    0.06 |  0.8% |
#> | d    | real       | after_cohort |     1 |   0.01 |    0.01 |  0.2% |
#> | d    | known      | raw          |     1 |   0.00 |    0.00 |  0.0% |
#> | d    | known      | clean        |     1 |   0.01 |    0.01 |  0.1% |
#> | d    | known      | cohort       |     1 |   0.00 |    0.00 |  0.0% |
#> | d    | known      | after_cohort |     1 |   0.00 |    0.00 |  0.0% |
#> | d    | null       | raw          |   140 |   0.00 |    0.01 |  0.9% |
#> | d    | null       | clean        |   140 |   0.01 |    0.25 |   13% |
#> | d    | null       | cohort       |   140 |   0.00 |    0.06 |  2.2% |
#> | d    | null       | after_cohort |   140 |   0.00 |    0.03 |  6.5% |
#> | d    | confounded | raw          |   140 |   0.00 |    0.01 |  0.7% |
#> | d    | confounded | clean        |   140 |   0.01 |    0.01 |   10% |
#> | d    | confounded | cohort       |   140 |   0.00 |    0.00 |  1.3% |
#> | d    | confounded | after_cohort |   140 |   0.00 |    0.01 |  6.2% |
#> 
#> ### Analysis kinds
#> 
#> | Scenario   | Kind      | Analyses | Median | Maximum | Share |
#> |------------|-----------|---------:|-------:|--------:|------:|
#> | real       | table1    |        1 |   0.00 |    0.00 |  0.1% |
#> | real       | models    |        1 |   0.02 |    0.02 |  0.3% |
#> | real       | predicted |        1 |   0.00 |    0.00 |  0.0% |
#> | known      | table1    |        1 |   0.00 |    0.00 |  0.1% |
#> | known      | models    |        1 |   0.00 |    0.00 |  0.1% |
#> | known      | crude     |        1 |   0.00 |    0.00 |  0.1% |
#> | known      | predicted |        1 |   0.00 |    0.00 |  0.0% |
#> | null       | table1    |      140 |   0.00 |    0.01 |  4.5% |
#> | null       | models    |      140 |   0.01 |    0.02 |   10% |
#> | null       | crude     |      140 |   0.00 |    0.01 |  9.5% |
#> | null       | predicted |      140 |   0.00 |    0.00 |  3.0% |
#> | confounded | table1    |      140 |   0.00 |    0.01 |  4.4% |
#> | confounded | models    |      140 |   0.00 |    0.01 |  9.7% |
#> | confounded | crude     |      140 |   0.00 |    0.01 |  9.3% |
#> | confounded | predicted |      140 |   0.00 |    0.00 |  2.8% |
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
of a false alarm.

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
#> pbn: data d, real sim_0001: reused the cache of 2026-12-25 02:25.
#> pbn: data d, known sim_0001: reused the cache of 2026-12-25 02:25.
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
#> ! /tmp/RtmptMHf96/pbn_get_started/project/results/v001/known/check.csv holds an assertion that did not pass, so read_results() does not read /tmp/RtmptMHf96/pbn_get_started/project/results/v001/known/results.qs2. Fix the analysis and run it again. To look at the results for debugging, read them with qs2::qs_read("/tmp/RtmptMHf96/pbn_get_started/project/results/v001/known/results.qs2").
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
#> ! manifest$failed_fake_checks of /tmp/RtmptMHf96/pbn_get_started/project/results/v001/fake/results.qs2 names a fake scenario with a failed assertion: "known". Its assertions are in /tmp/RtmptMHf96/pbn_get_started/project/results/v001/known/check.csv. Correct the analysis, and run the scenario "real" again with the fake scenarios. To look at the results for debugging, read them with qs2::qs_read("/tmp/RtmptMHf96/pbn_get_started/project/results/v001/fake/results.qs2").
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
#> pbn: data d, real sim_0001: reused the cache of 2026-12-25 02:25.
#> pbn: data d, known sim_0001: reused the cache of 2026-12-25 02:25.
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

## Imputation is data

A multiple imputation can take hours, and every analysis reads its
result. So it belongs in the data, as the step `after_cohort`. With
`cache = TRUE` in
[`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md),
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) saves
the data on disk for each scenario and simulation, in
`v001_cache_gitexclude/`. The next run reads it again while the cache
key is the same. A change of an analysis then runs the analyses only.

`data_impute()` is the step after the cohort, so the imputation model
uses the people of the cohort only. It draws `CFG$data$n_imp` values for
each missing `x`, from a linear model of `x` on `group` and the outcome,
with a normal error. It writes the draws to the columns `x_1`, `x_2` and
`x_3`, and keeps one row for each person. This is stochastic regression
imputation. It does not draw the parameters of the model, so it is not a
proper multiple imputation.

The two runs of the section A check that goes red read the cache. Change
an analysis: `fit_models()` also reports the number of imputations. The
data comes from the cache again:

``` r
code <- readLines(file)
code <- sub("upper = mean(est) + z * se)", "upper = mean(est) + z * se, n_imp = length(est))", code, fixed = TRUE)
writeLines(code, file)
third <- run_lines()
#> pbn: data d, real sim_0001: reused the cache of 2026-12-25 02:25.
#> pbn: data d, known sim_0001: reused the cache of 2026-12-25 02:25.
pbn::read_results("v001", home = home)$models
#>   adjust    term estimate        se     lower     upper n_imp
#> 1      x group b 0.560694 0.2267864 0.1876635 0.9337245     3
```

Change the data code: `data_impute()` keeps one decimal of each draw.
pbn computes the data again, and names the changed file and the changed
step:

``` r
code <- readLines(file.path(home, "v001_functions", "data_impute.R"))
code <- sub("round(mu + ", "round(digits = 1, mu + ", code, fixed = TRUE)
writeLines(code, file.path(home, "v001_functions", "data_impute.R"))
fourth <- run_lines()
#> pbn: data d, real sim_0001: computed, because v001_functions/data_impute.R, the function given as `after_cohort` changed.
#> pbn: data d, known sim_0001: computed, because v001_functions/data_impute.R, the function given as `after_cohort` changed.
```

The section History of the run log now has one line for each run of this
article. The runs with `only = c("real", "known")` name their scenarios:

``` r
log <- readLines(file.path(home, "results/v001", "run.md"))
cat(log[seq(grep("^## History", log) + 4, length(log))], sep = "\n")
#> | Started             | Result                                   | Scenarios   |   Workers | run_plan() | save_results() | make_outputs() | pbn       |
#> |---------------------|------------------------------------------|-------------|----------:|-----------:|---------------:|---------------:|-----------|
#> | 2026-12-25 02:25:30 | All 9 assertions passed, fake real data  | 4           |         2 |       7.53 |           3.11 |           1.12 | 2027.1.15 |
#> | 2026-12-25 02:25:45 | 1 of 2 assertions failed, fake real data | real, known |         2 |       0.86 |           0.04 |                | 2027.1.15 |
#> | 2026-12-25 02:25:47 | All 2 assertions passed, fake real data  | real, known |         2 |       0.88 |           0.05 |           0.02 | 2027.1.15 |
#> | 2026-12-25 02:25:50 | 9 of 9 analyses failed, fake real data   | real, known |         2 |       1.01 |                |                | 2027.1.15 |
#> | 2026-12-25 02:25:52 | All 2 assertions passed, fake real data  | real, known |         2 |       0.88 |           0.05 |           1.18 | 2027.1.15 |
#> | 2026-12-25 02:25:56 | All 2 assertions passed, fake real data  | real, known |         2 |       1.05 |           0.05 |           1.16 | 2027.1.15 |
```

The cache key holds the md5 of each `data_*.R` file of
`v001_functions/`, `CFG$data`, and each other element of `CFG` that the
data code reads, such as `CFG$ncc`. A use of `CFG` in another form, such
as `cfg = CFG`, puts every element of `CFG` in the key. It also holds
the code of each step, and of each function of `v001_functions/` that a
step calls, also through other functions. So a helper in `utils.R`
counts. A function that only an analysis calls does not change the key.
The key also holds the fingerprint of the raw data, the settings, the
versions of R and pbn, and
[`RNGkind()`](https://rdrr.io/r/base/Random.html). Beside the key, pbn
records the version of each package loaded when the data was computed. A
new version of one of them computes the data again.
[`?add_data`](https://www.rwhite.no/pbn/reference/add_data.md) gives the
full rule. To compute every value again, delete
`v001_cache_gitexclude/`.

## Stepping through one analysis by hand

The names of the analyses are `<scenario>__sim_<kkkk>__<name>__<i>`.
`<i>` counts the values of the extra dimensions.
`pbn::get_argset(p, "confounded", 3, "models", 1)` gives the argset of
`confounded__sim_0003__models__1`, and
`pbn::get_data(p, "confounded", 3)` gives its data. The last argument of
[`get_argset()`](https://www.rwhite.no/pbn/reference/get_data.md),
`<i>`, is 1 by default. Put back the line of
[`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
in `v001_run.R`, so that the plan has every scenario:

``` r
script <- sub('pbn::scenarios(CFG, only = c("real", "known"))', "pbn::scenarios(CFG)", readLines(run_file), fixed = TRUE)
writeLines(script, run_file)
```

To step through one analysis of `fit_models()` by hand, run the script
up to
[`pbn::run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md).
Then run the body of the function line by line. At the top level of the
console,
[`plnr::is_run_directly()`](https://www.rwhite.no/plnr/reference/is_run_directly.html)
is `TRUE`, so the first lines load that analysis:

``` r
upto <- script[seq_len(grep("run_plan", script) - 1)]
withr::with_dir(home, eval(parse(text = upto)))
argset <- pbn::get_argset(p, "confounded", 3, "models")
data <- pbn::get_data(p, "confounded", 3)
#> pbn: data d, confounded sim_0003: computed, because v001_functions/data_impute.R, the function given as `after_cohort` changed.
argset$adjust
#> [1] "x"
nrow(data$d)
#> [1] 400
```

[`pbn::get_data()`](https://www.rwhite.no/pbn/reference/get_data.md)
uses the cache, as `p$get_data()` does. The data code changed after the
first run, so it computed the data again, and it gave the reason. When
the plan runs `fit_models()`,
[`plnr::is_run_directly()`](https://www.rwhite.no/plnr/reference/is_run_directly.html)
is `FALSE`, and the first lines do nothing. The plan calls
`set.seed(argset$seed)` before each analysis. Run that line too before
you step through a function that draws random numbers.
[`?add_analyses`](https://www.rwhite.no/pbn/reference/add_analyses.md)
says how pbn derives the seed from the kind, its counter and the
simulation.

## The output

`pbn::make_outputs(scenarios)` draws the blocks of `real` and of each
fake scenario with `output = TRUE`, with
[`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html).
The files go to `results/v001/<scenario>/output/`:

- `fig_1_outcome.png`, the figure of the block `outcome`.
- `data_behind_figures.xlsx`, with the raw numbers of each figure as one
  sheet.
- `tables.xlsx`, with the formatted value of each
  [`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html)
  as one sheet.

The name of each file of fake values starts with `fake_data_`, and each
such figure has the label “FAKE DATA”. This project is one-file, so on
this computer `real` is fake real data, and its files have the prefix
too:

``` r
files <- list.files(file.path(home, "results/v001"), recursive = TRUE)
grep("output/", files, value = TRUE)
#> [1] "fake/output/fake_data_data_behind_figures.xlsx" 
#> [2] "fake/output/fake_data_fig_1_outcome.png"        
#> [3] "fake/output/fake_data_tables.xlsx"              
#> [4] "known/output/fake_data_data_behind_figures.xlsx"
#> [5] "known/output/fake_data_fig_1_outcome.png"       
#> [6] "known/output/fake_data_tables.xlsx"
```

This is the figure of `known`:

![](pbn_files/figure-html/fake_data_fig_1_outcome.png)

After a change in `manuscript/`, call
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
without an argument in the project folder. It sources `v001_functions/`
again and draws again, without a run of the analysis. Here the bars get
another colour:

``` r
blocks_file <- file.path(home, "manuscript", "blocks.R")
results_file <- file.path(home, "results/v001", "fake", "results.qs2")
before <- tools::md5sum(c(results_file, png))
writeLines(sub("grey40", "steelblue", readLines(blocks_file), fixed = TRUE), blocks_file)
drawn <- withr::with_dir(home, pbn::make_outputs())
#> pbn: the output of the scenario "real" is in results/v001/fake/output/: 3 files.
#> pbn: the output of the scenario "known" is in results/v001/known/output/: 3 files.
tools::md5sum(c(results_file, png)) == before
#>                         /tmp/RtmptMHf96/pbn_get_started/project/results/v001/fake/results.qs2 
#>                                                                                          TRUE 
#> /tmp/RtmptMHf96/pbn_get_started/project/results/v001/known/output/fake_data_fig_1_outcome.png 
#>                                                                                         FALSE
```

The results file is the same, and the figure is new.
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
also makes the raw values again when the code of a block changed. It
stops when a file of `v001_functions/` changed after the run, because
the results are then old.

To change the number of a figure or a table, run no analysis:

1.  Change the number in `manuscript/blocks.R`, in
    [`writeit::figure()`](https://www.rwhite.no/writeit/reference/figure.html)
    or
    [`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html).
    Keep the name after the number, such as `effect` in `tab_1_effect`.
2.  Run
    [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
3.  Correct the numbers in the `.qmd` files of the draft, also in the
    captions, and render the draft again.

The name shows which table it is. So after two tables swap their
numbers, a call of `word_table()` with an old name stops, and does not
show the other table.

The rule `fake_displays` fails a version whose blocks declare a figure
or a table when no scenario with fake data has output. Give one fake
scenario `output = TRUE`. The output in `fake/` of a one-file project
counts too.

The rule `fake_data_names` fails a file of fake values without the
prefix, and a file with the prefix in another folder. The locked rule
`no_nonum_outputs` fails each output name and each sheet name that
starts with `nonum_`.

## Checking the project

The sections above changed the code after the last run, so run it again
first:

``` r
out <- callr::rscript(run_file, wd = home, show = FALSE, fail_on_status = FALSE)
out$status
#> [1] 0
```

[`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
checks a project folder against the rules of `pbn.yml`. The set
`pbn_2026_12_22` holds the rules of pbn, of writeit and of checkit, and
[`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints
each one.
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) prints
one line for each rule that passes, one line for each finding, and a
count. Each WARN and FAIL line ends with the fix. The rule
`cyclomatic_complexity` fails a function that scores above 15 in
`cyclocomp`, as the lint gate of the house packages does. The rule
`no_local_assign` fails [`local()`](https://rdrr.io/r/base/eval.html),
[`assign()`](https://rdrr.io/r/base/assign.html), `<<-` and similar
constructs. Each object then gets its value on the line that names it.
The rules `no_plot_title`, `no_plot_subtitle` and `no_plot_caption` fail
a figure with a title, a subtitle or a caption, such as
`ggplot2::labs(title = "Risk")`, because the legend of a figure belongs
in the manuscript.

``` r
pbn::check_all(home)
#> Rules: pbn_2026_12_22, 1 override, 0 allowed paths (pbn.yml)
#> PASS  run_script_initialises  the newest vNNN_run.R calls pbn::initialize_project() with its own version
#> PASS  version_items_complete  every vNNN_run.R has a vNNN_functions/, and the reverse
#> PASS  unknown_path  the house layout names every path at the top level, in results/ and in manuscript/
#> PASS  no_cross_version_reads  no string in the run script or the functions folder of the newest version names another version or adhoc/
#> PASS  no_local_copy_of_pbn_function  no file of the newest vNNN_functions/ defines a pbn export
#> PASS  agents_points_to_rules  AGENTS.md tells an agent to run pbn::rules() before it writes code, and pbn::check_all() before it reports
#> PASS  pbn_yml_committed  the project is not a git repository, so nothing to compare
#> PASS  readme_and_changelog  README.md and CHANGELOG.md exist, and CHANGELOG.md has a section ## vNNN for every version, a section ## vNNN_mKK for every draft, and the name of every manuscript/manual/vNNN_mKK_<INITIALS>.docx in one of the two
#> PASS  results_pbn  in every results/vNNN/<scenario>/ of the newest version, the results files pass the checks of pbn, and come from the run script, the files of the functions folder and the data files that are there now
#> PASS  data_file_times  each data file of the real results of the newest version has the time that it had in the run, or the results hold its md5
#> PASS  scenario_checks  every results/vNNN/<scenario>/check.csv of the newest version passes
#> PASS  estimates_checked  for each analysis kind without control = TRUE, an assertion of a fake scenario fails when the numbers of the kind change, or pbn.yml has a written reason
#> PASS  fake_displays  when manuscript/blocks.R declares a figure or a table, the newest version has the output of one scenario or more with fake data
#> PASS  fake_data_names  every output file of a scenario with fake data, and no file elsewhere, has a name that starts with fake_data_
#> PASS  real_results_are_fake  no real results of the newest version come from fake real data
#> PASS  real_folder_from_server  in a one-file version, results/vNNN/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#> PASS  built_reads_source  the newest draft does not name read_results(). In a one-file version with an imported results/vNNN/real/blocks.qs2, it reads that file and no other .qs2 file
#> PASS  no_nonum_outputs  no output name of the newest version, and no sheet name of an .xlsx output, starts with nonum_
#> PASS  results_contract  every results.qs2 and sim_NNNN.qs2 in results/vNNN/<scenario>/ of the newest version passes writeit::check_results()
#> PASS  results_current  every results/vNNN/<scenario>/results.qs2 of the newest version comes from the functions folder on the disk now
#> PASS  blocks_list  manuscript/blocks.R assigns blocks, a list of blocks, and no other code uses a name of that file
#> PASS  check_blocks  every results/vNNN/<scenario>/blocks.qs2 of the newest version comes from the results and the blocks of manuscript/blocks.R as they are now
#> SKIP  built_layout  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  built_outputs_current  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_current  there is no draft
#> PASS  drawings_current  every figure and table in results/vNNN/<scenario>/output/ of the newest version is one of a block, and is not older than its values and its code
#> SKIP  image_paths  there is no draft
#> SKIP  word_pages  there is no draft
#> SKIP  word_pages_font  there is no draft
#> SKIP  real_values_used  there is no draft
#> SKIP  draft_is_real  there is no draft
#> SKIP  built_reads_own_version  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_names  there is no draft, because there is no folder in manuscript/built/ and no .docx file in manuscript/manual/
#> PASS  display_numbering  every output name has a number or is a nonum_ file that is no workbook, every sheet name has a number, and there is no manuscript to match
#> PASS  display_names  names has no set, so no order is checked
#> SKIP  guidelines_valid  there is no checklist file guidelines/*.yml
#> SKIP  guidelines_covered  there is no checklist file guidelines/*.yml
#> SKIP  methods_no_results  there is no draft and no manuscript file, so there is no text to check
#> SKIP  limitations_heading  there is no draft and no manuscript file, so there is no text to check
#> PASS  document_sections  no document has a list of sections
#> PASS  no_plot_title  no .R file gives a figure a title
#> PASS  no_plot_subtitle  no .R file gives a figure a subtitle
#> PASS  no_plot_caption  no .R file gives a figure a caption
#> SKIP  no_em_dash  there is no .md file of the newest draft, so there is no text to check
#> SKIP  no_list_lines  there is no .md file of the newest draft, so there is no text to check
#> SKIP  no_internal_names  there is no .md file of the newest draft, so there is no text to check
#> SKIP  cross_references_found  there is no .md file of the newest draft, so there is no cross-reference to check
#> SKIP  pointers_kept  there is no .md file of the newest draft, so there is no pointer to check
#> SKIP  display_text_length  there is no .md file of the newest draft, so there is no display to check
#> PASS  rule_set_pinned  each package of the rule set is installed at its minimum version or newer
#> PASS  lower_case_names  no capital letter in a name
#> PASS  frozen_versions_unchanged  every version but the newest has a vNNN.frozen.md5, and no file of a frozen version or draft changed
#> PASS  changelog_with_code  the project is not a git repository, so nothing to compare
#> PASS  gitexclude_not_tracked  the project is not a git repository, so nothing to check
#> PASS  loc_per_file  no .R file has more than 1000 code lines, other than manuscript/blocks.R
#> PASS  cyclomatic_complexity  no function of an .R file has a cyclomatic complexity above 15
#> PASS  comment_share  no .R file has more than 25% comment lines
#> PASS  no_environment_variables  no .R file calls Sys.getenv or Sys.setenv
#> PASS  no_local_assign  no .R file calls local, assign, delayedAssign, assignInNamespace or assignInMyNamespace, or uses <<- or ->>
#> PASS  no_escape_hatches  no .R file calls suppressWarnings(), suppressMessages(), try(), tryCatch() or withCallingHandlers()
#> PASS  no_absolute_paths  no .R file has an absolute path or a file.path() from a string
#> 41 PASS, 0 WARN, 0 FAIL, 20 SKIP, 0 OFF
```

In a non-interactive R session,
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) quits
R with status 1 when a rule fails. Add a file with a capital letter in
its name, and run
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) in a
new R session, as `Rscript -e 'pbn::check_all()'` does:

``` r
check_file <- file.path(root, "check.R")
writeLines("pbn::check_all()", check_file)
dir.create(file.path(home, "adhoc"))
writeLines("notes", file.path(home, "adhoc", "Notes.txt"))
out <- callr::rscript(check_file, wd = home, show = FALSE, fail_on_status = FALSE)
out$status
#> [1] 1
cat(grep("FAIL", strsplit(out$stdout, "\r?\n")[[1]], value = TRUE), sep = "\n")
#> FAIL  lower_case_names  adhoc/Notes.txt: the name has a capital letter. Fix: rename it in lower case.
#> 40 PASS, 0 WARN, 1 FAIL, 20 SKIP, 0 OFF
unlink(file.path(home, "adhoc"), recursive = TRUE)
```

`pbn.yml` MAY change the set. Under `rules`, it changes the level or a
parameter of a rule. Under `allow`, it lists the paths that a rule
allows. This file raises the limit of `cyclomatic_complexity` to 25,
turns `unknown_path` off, and allows one name with a capital letter:

``` yaml
extends: pbn_2026_12_22
rules:
  cyclomatic_complexity: {limit: 25}
  unknown_path: off
  estimates_checked:
    without_check:
      predicted: "It holds the fitted risk of each person, and the paper does not report it."
allow:
  lower_case_names: [adhoc/Notes.txt]
```

``` r
dir.create(file.path(home, "adhoc"))
writeLines("notes", file.path(home, "adhoc", "Notes.txt"))
pbn::check_all(home)
#> Rules: pbn_2026_12_22, 3 overrides, 1 allowed path (pbn.yml)
#> PASS  run_script_initialises  the newest vNNN_run.R calls pbn::initialize_project() with its own version
#> PASS  version_items_complete  every vNNN_run.R has a vNNN_functions/, and the reverse
#> OFF  unknown_path  off in pbn.yml
#> PASS  no_cross_version_reads  no string in the run script or the functions folder of the newest version names another version or adhoc/
#> PASS  no_local_copy_of_pbn_function  no file of the newest vNNN_functions/ defines a pbn export
#> PASS  agents_points_to_rules  AGENTS.md tells an agent to run pbn::rules() before it writes code, and pbn::check_all() before it reports
#> PASS  pbn_yml_committed  the project is not a git repository, so nothing to compare
#> PASS  readme_and_changelog  README.md and CHANGELOG.md exist, and CHANGELOG.md has a section ## vNNN for every version, a section ## vNNN_mKK for every draft, and the name of every manuscript/manual/vNNN_mKK_<INITIALS>.docx in one of the two
#> PASS  results_pbn  in every results/vNNN/<scenario>/ of the newest version, the results files pass the checks of pbn, and come from the run script, the files of the functions folder and the data files that are there now
#> PASS  data_file_times  each data file of the real results of the newest version has the time that it had in the run, or the results hold its md5
#> PASS  scenario_checks  every results/vNNN/<scenario>/check.csv of the newest version passes
#> PASS  estimates_checked  for each analysis kind without control = TRUE, an assertion of a fake scenario fails when the numbers of the kind change, or pbn.yml has a written reason
#> PASS  fake_displays  when manuscript/blocks.R declares a figure or a table, the newest version has the output of one scenario or more with fake data
#> PASS  fake_data_names  every output file of a scenario with fake data, and no file elsewhere, has a name that starts with fake_data_
#> PASS  real_results_are_fake  no real results of the newest version come from fake real data
#> PASS  real_folder_from_server  in a one-file version, results/vNNN/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#> PASS  built_reads_source  the newest draft does not name read_results(). In a one-file version with an imported results/vNNN/real/blocks.qs2, it reads that file and no other .qs2 file
#> PASS  no_nonum_outputs  no output name of the newest version, and no sheet name of an .xlsx output, starts with nonum_
#> PASS  results_contract  every results.qs2 and sim_NNNN.qs2 in results/vNNN/<scenario>/ of the newest version passes writeit::check_results()
#> PASS  results_current  every results/vNNN/<scenario>/results.qs2 of the newest version comes from the functions folder on the disk now
#> PASS  blocks_list  manuscript/blocks.R assigns blocks, a list of blocks, and no other code uses a name of that file
#> PASS  check_blocks  every results/vNNN/<scenario>/blocks.qs2 of the newest version comes from the results and the blocks of manuscript/blocks.R as they are now
#> SKIP  built_layout  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  built_outputs_current  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_current  there is no draft
#> PASS  drawings_current  every figure and table in results/vNNN/<scenario>/output/ of the newest version is one of a block, and is not older than its values and its code
#> SKIP  image_paths  there is no draft
#> SKIP  word_pages  there is no draft
#> SKIP  word_pages_font  there is no draft
#> SKIP  real_values_used  there is no draft
#> SKIP  draft_is_real  there is no draft
#> SKIP  built_reads_own_version  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_names  there is no draft, because there is no folder in manuscript/built/ and no .docx file in manuscript/manual/
#> PASS  display_numbering  every output name has a number or is a nonum_ file that is no workbook, every sheet name has a number, and there is no manuscript to match
#> PASS  display_names  names has no set, so no order is checked
#> SKIP  guidelines_valid  there is no checklist file guidelines/*.yml
#> SKIP  guidelines_covered  there is no checklist file guidelines/*.yml
#> SKIP  methods_no_results  there is no draft and no manuscript file, so there is no text to check
#> SKIP  limitations_heading  there is no draft and no manuscript file, so there is no text to check
#> PASS  document_sections  no document has a list of sections
#> PASS  no_plot_title  no .R file gives a figure a title
#> PASS  no_plot_subtitle  no .R file gives a figure a subtitle
#> PASS  no_plot_caption  no .R file gives a figure a caption
#> SKIP  no_em_dash  there is no .md file of the newest draft, so there is no text to check
#> SKIP  no_list_lines  there is no .md file of the newest draft, so there is no text to check
#> SKIP  no_internal_names  there is no .md file of the newest draft, so there is no text to check
#> SKIP  cross_references_found  there is no .md file of the newest draft, so there is no cross-reference to check
#> SKIP  pointers_kept  there is no .md file of the newest draft, so there is no pointer to check
#> SKIP  display_text_length  there is no .md file of the newest draft, so there is no display to check
#> PASS  rule_set_pinned  each package of the rule set is installed at its minimum version or newer
#> WARN  lower_case_names  adhoc/Notes.txt: the name has a capital letter (allowed). Fix: rename it in lower case.
#> PASS  frozen_versions_unchanged  every version but the newest has a vNNN.frozen.md5, and no file of a frozen version or draft changed
#> PASS  changelog_with_code  the project is not a git repository, so nothing to compare
#> PASS  gitexclude_not_tracked  the project is not a git repository, so nothing to check
#> PASS  loc_per_file  no .R file has more than 1000 code lines, other than manuscript/blocks.R
#> PASS  cyclomatic_complexity  no function of an .R file has a cyclomatic complexity above 25
#> PASS  comment_share  no .R file has more than 25% comment lines
#> PASS  no_environment_variables  no .R file calls Sys.getenv or Sys.setenv
#> PASS  no_local_assign  no .R file calls local, assign, delayedAssign, assignInNamespace or assignInMyNamespace, or uses <<- or ->>
#> PASS  no_escape_hatches  no .R file calls suppressWarnings(), suppressMessages(), try(), tryCatch() or withCallingHandlers()
#> PASS  no_absolute_paths  no .R file has an absolute path or a file.path() from a string
#> 39 PASS, 1 WARN, 0 FAIL, 20 SKIP, 1 OFF
```

The allowed file is now a WARN, and `unknown_path` is OFF. An entry
covers its path and each path under it, with or without a final `/`. So
`lower_case_names: [adhoc]` allows each finding in `adhoc/` at any
depth, and no finding in `adhoc2/`.
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
applies `loc_per_file` in the same way to each `.R` file at the top of
`v001_functions/`. It stops on a FAIL, so an allowed long file does not
stop it.
[`?check_all`](https://www.rwhite.no/pbn/reference/check_all.md) lists
the levels, the parameters, and the locked rules that `pbn.yml` cannot
change.

`pbn.yml` and its set hold every rule of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md). In
the tests of pbn, each rule has a fixture that makes it fail and a
fixture that makes it pass. `AGENTS.md` holds none of them. It holds the
line that points to
[`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md), and what
no rule can check in full, such as what a person decides.

Old versions, and old work that nothing runs, go in the folder
`archive/`. No rule reads it, except that `gitexclude_not_tracked` still
fails a tracked file with `gitexclude` in its name there.

The rule `results_current` fails each `results.qs2` of the newest
version whose manifest names other code than the files on the disk now.
Here a comment goes into `analyses.R` after the run:

``` r
fit_file <- file.path(home, "v001_functions", "analyses.R")
fit_bytes <- readBin(fit_file, "raw", file.size(fit_file))
cat("# A new comment\n", file = fit_file, append = TRUE)
out <- callr::rscript(check_file, wd = home, show = FALSE, fail_on_status = FALSE)
stale <- grep("^FAIL", strsplit(out$stdout, "\r?\n")[[1]], value = TRUE)
cat(stale, sep = "\n")
#> FAIL  results_current  results/v001/confounded/results.qs2: these files differ from their md5 in the manifest: v001_functions/analyses.R. Fix: run vNNN_run.R again.
#> FAIL  results_current  results/v001/fake/results.qs2: these files differ from their md5 in the manifest: v001_functions/analyses.R. Fix: run vNNN_run.R again.
#> FAIL  results_current  results/v001/known/results.qs2: these files differ from their md5 in the manifest: v001_functions/analyses.R. Fix: run vNNN_run.R again.
#> FAIL  results_current  results/v001/null/results.qs2: these files differ from their md5 in the manifest: v001_functions/analyses.R. Fix: run vNNN_run.R again.
```

The fix is to run `v001_run.R` again. The rule reads the manifest only,
and never `results_gitexclude.qs2`. `results_pbn` fails the real results
in the same way when the content of a data file changed. It computes an
md5 only for a file with another time and the same size.

## Verifying a version

`pbn::verify("v001")` runs `v001_run.R` in a new R session, as
`Rscript v001_run.R` does from the project folder. Then it checks the
project as
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) does.
It prints the output of the run, and then a short verdict. These are the
last lines:

``` r
out <- utils::capture.output(res <- pbn::verify("v001", home = home))
cat(utils::tail(out, 7), sep = "\n")
#> verify(v001): v001_run.R ended with status 0.
#> check.csv files of this run: 3.
#> Scenarios checked: confounded, known, null.
#> Scenarios missing: none.
#> Failed assertions: 0.
#> check_all(): 0 FAIL, 0 WARN.
#> Verdict: PASS on fake data only. The scenario `real` ran on fake real data.
```

The verdict reads only the `check.csv` files of this run, and lists each
failed assertion in them. It also lists each FAIL and WARN finding. The
verdict is FAIL in each of these cases:

- the run ends with a status other than 0.
- the run wrote no `check.csv`.
- a scenario is missing: the run wrote no `check.csv` for it, or R
  cannot read the file, or the file has no column `pass` or no row. Each
  fake scenario of `CFG$scenarios` with an `expect_<scenario>()` MUST
  have one, also when the run script leaves it out with `only`. When the
  run includes `real`, an `expect_real()` needs one too.
- the run stopped before
  [`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md),
  which records the scenarios of `CFG$scenarios` in
  `results/v001/scenarios.csv` for
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md).
- an assertion failed.
- a rule fails.

Each case but the last holds also when `pbn.yml` turns `scenario_checks`
off. A fake scenario without an `expect_<scenario>()` does not change
the verdict, and
[`verify()`](https://www.rwhite.no/pbn/reference/verify.md) names it on
its own line.

A PASS of a run without the scenario `real` covers the fake data only,
and so does a run on fake real data. The verdict line says so. In a
non-interactive R session,
[`verify()`](https://www.rwhite.no/pbn/reference/verify.md) quits R with
status 1 after a FAIL. Its value holds the exit status, the failed
assertions, the result of each scenario and the findings.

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
#> create_project(): wrote 17 files in /tmp/RtmptMHf96/pbn_get_started/new_project. The project is at version v001. Run pbn::verify("v001") in that folder.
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

## Freezing a version

Freeze a version when its results go into a manuscript.
`pbn::freeze_version("v001")` calls
[`checkit::freeze()`](https://www.rwhite.no/checkit/reference/freeze.html),
which writes `v001.frozen.md5`, with the md5 of `v001_run.R` and of each
file under `v001_functions/`:

``` r
pbn::freeze_version("v001", home = home)
cat(readLines(file.path(home, "v001.frozen.md5"))[1:3], sep = "\n")
#> 58b5572c834365fe2b79bb90201b69b9  v001_functions/_cfg.R
#> 5326dbb9f8aae1cf418c61686b57d737  v001_functions/analyses.R
#> 05702c83dc7972393f11275792fcd099  v001_functions/data_clean.R
```

The rule `frozen_versions_unchanged` then fails when one of these files
changes, comes or goes. It also fails each version older than the newest
without its `vNNN.frozen.md5`. So when `v002_run.R` exists, `v001` MUST
be frozen. Change a file of the frozen version:

``` r
cfg_file <- file.path(home, "v001_functions", "_cfg.R")
file.copy(cfg_file, file.path(root, "cfg_copy.R"))
#> [1] TRUE
cat("# a late change\n", file = cfg_file, append = TRUE)
out <- callr::rscript(check_file, wd = home, show = FALSE, fail_on_status = FALSE)
cat(grep("^FAIL  frozen", strsplit(out$stdout, "\r?\n")[[1]], value = TRUE), sep = "\n")
#> FAIL  frozen_versions_unchanged  v001_functions/_cfg.R: changed after pbn::freeze_version() or writeit::freeze_built() wrote v001.frozen.md5. Fix: put the files back as they were and make the change in a new version or a new draft, or run pbn::freeze_version() again to record a change of a version as intended.
file.copy(file.path(root, "cfg_copy.R"), cfg_file, overwrite = TRUE)
#> [1] TRUE
```

Make a change to a frozen version in a new version, such as `v002`. Run
[`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
again only to record a change as intended. It then prints each file
whose md5 it changes.

## Starting a new version

`pbn::new_version("v001")` freezes v001, and copies `v001_run.R` and
`v001_functions/` to v002. It changes the version in the call
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
of `v002_run.R`, and adds the section `## v002` to `CHANGELOG.md`. Here
it starts v002 of the project of the section Creating a project:

``` r
pbn::new_version("v001", home = new_home)
#> new_version(): v001 is now frozen in v001.frozen.md5. Wrote v002_run.R and v002_functions/. Added the section ## v002 to CHANGELOG.md.
readLines(file.path(new_home, "v002_run.R"))[1]
#> [1] "pbn::initialize_project(version = \"v002\", home = \".\", folders = c(main = \"../data\"))"
cat(readLines(file.path(new_home, "CHANGELOG.md")), sep = "\n")
#> # Changelog
#> 
#> ## v002
#> 
#> - Started from v001 with `pbn::new_version()`.
#> 
#> ## v001
#> 
#> - Created the project with `pbn::create_project()`.
utils::tail(utils::capture.output(found <- pbn::check_all(new_home)), 1)
#> [1] "33 PASS, 0 WARN, 0 FAIL, 28 SKIP, 0 OFF"
```

[`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md)
writes no file that is already there, and it stops when a file of the
frozen version changed after
[`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md).

A path of `v001_functions/` under `allow:` in `pbn.yml` gets a copy for
`v002_functions/`, so the copied file stays allowed.
[`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md)
prints each entry that it adds. It changes no other line of `pbn.yml`,
so each comment stays. When it cannot edit the list, it stops and gives
the entries to add by hand.

## Manuscripts

pbn gives the results and the blocks, and
[writeit](https://www.rwhite.no/writeit/) builds the paper from them.
The article [Writing a
manuscript](https://www.rwhite.no/writeit/articles/writing-a-manuscript.html)
tells how. In a pbn project, `pbn.yml`,
[`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
and
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
take the place of `writeit.yml`,
[`writeit::check_all()`](https://www.rwhite.no/writeit/reference/check_all.html)
and
[`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html)
in that article. In its `manuscript.qmd`, the first chunk holds the two
paths once. Change `../../../../results/v001/blocks.qs2` there to
`../../../../results/v001/real/blocks.qs2`, and use the block names of
the project’s own `manuscript/blocks.R`. Here `v001` is the version of
the analysis, and `blocks_file` stays as it is.

A draft is the folder `manuscript/built/vNNN_mKK/`: the version of the
analysis, and the number of the draft. Its `.qmd` files go in
`resources/`. The main file is `manuscript.qmd`: it gets double line
spacing and line numbers in Word, and no other file does. The `.qmd`
files take each number from the blocks, for example in inline R code.
[`writeit::txt()`](https://www.rwhite.no/writeit/reference/txt.html)
formats one cell of a block:

``` r
writeit::txt(
  "exclusions",
  path = file.path(home, "results/v001", "fake", "blocks.qs2"),
  blocks_file = file.path(home, "manuscript", "blocks.R")
)
#> [1] "388 (97.0%)"
```

When the formatter of your own block returns more than one column,
`txt()` also needs the name of the column, such as `col = "value"`.

[`writeit::word_table()`](https://www.rwhite.no/writeit/reference/word_table.html)
writes each table of the draft, in an R chunk of its own. It takes the
name of a
[`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html),
and each column of the formatted value MUST be text. In Word it gives a
finished table, and here a Markdown table of the same cells:

``` r
writeit::word_table(
  "tab_1_characteristics",
  caption = "**Table 1.** The outcome and x in each group.",
  group = "variable",
  path = file.path(home, "results/v001", "fake", "blocks.qs2"),
  blocks_file = file.path(home, "manuscript", "blocks.R")
)
```

**Table 1.** The outcome and x in each group.

| variable | group |   n |       value |
|:---------|:------|----:|------------:|
| outcome  | All   | 388 | 113 (29.1%) |
| outcome  | a     | 196 |  46 (23.5%) |
| outcome  | b     | 192 |  67 (34.9%) |
| x        | All   | 368 |  49.7 (9.8) |
| x        | a     | 188 |  50.0 (9.9) |
| x        | b     | 180 |  49.4 (9.7) |

The chunks here read `fake/` of this article. In the draft, write
`path = values_file, blocks_file = blocks_file`, the names of its first
chunk.

`render_built()` stops on a table from
[`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html) and on a
table that you type in Markdown.

A document that reads fake values starts with the line **FAKE DATA**.
This vignette starts with it, because the chunks above read fake values.

[`writeit::render_built()`](https://www.rwhite.no/writeit/reference/render_built.html)
copies the output into the draft, and renders each `.qmd` file:

``` r
writeit::render_built(
  "manuscript/built/v001_m01",
  blocks_file = "manuscript/blocks.R",
  blocks_values = "results/v001/real/blocks.qs2",
  output = "results/v001/real/output"
)
```

[`writeit::make_checklists()`](https://www.rwhite.no/writeit/reference/make_checklists.html)
takes the same folder, `blocks_file` and `blocks_values` as
`render_built()`, so also the `real/` path.

After
[`pbn::import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
the draft and `make_checklists()` also take `blocks_only = TRUE`, see
“The draft on imported blocks”.

A coauthor returns the edited draft as
`manuscript/manual/v001_m01_<INITIALS>.docx`, with the initials in upper
case. A second file of the same edit, such as the supporting
information, adds one word: `v001_m01_<INITIALS>_si.docx`. These rules
read the two folders, and
[`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints
the others:

- `draft_names` fails a Word file in `manuscript/manual/` with another
  name.
- `draft_current` fails the newest draft when the values, the code of
  the blocks or a file of the draft changed after its render.
- `real_values_used` fails a draft with fake values when the real values
  of its version are there.
- `display_numbering` fails a figure or a table of the output that the
  manuscript does not name, and the reverse.
- `display_names` fails a table whose headers or rows are out of the
  order that `pbn.yml` lists, such as
  `display_names: {names: {groups: [Unexposed, Exposed]}}` under
  `rules`. Without a list it finds nothing.
- `pointers_kept` compares the newest draft with the draft before. It
  fails a pointer such as “Table S2” that now names another table in the
  same sentence.
- `word_pages` and `word_pages_font` read the pages of each Word file of
  the newest draft in LibreOffice. They find a number of a table that is
  split over lines, a word outside the margins, a blank page, and two
  displays that follow each other on one page. Without LibreOffice and
  poppler-utils on the `PATH`, both rules give SKIP.
- `readme_and_changelog` fails a draft without its section `## vNNN_mKK`
  in `CHANGELOG.md`, and a file in `manuscript/manual/` that neither
  `README.md` nor `CHANGELOG.md` names.

### The sections and the word limits of a draft

The `pbn.yml` of a new project lists the sections of the manuscript and
of the statistical analysis plan (SAP). This is the file that
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
wrote above:

``` r
cat(readLines(file.path(new_home, "pbn.yml")), sep = "\n")
#> extends: pbn_2026_12_22
#> 
#> rules:
#>   # pbn::check_all() checks that each document of the newest draft has these sections, in
#>   # this order, each with text and at most `max` words. Headings do not count. The limits are
#>   # a start: change them for the journal. A line without `max` has no limit. `total: 5000`
#>   # beside the first `sections` of a document limits the sum of its sections.
#>   document_sections:
#>     documents:
#>       manuscript:
#>         sections:
#>           Abstract: {max: 250}
#>           Introduction: {max: 500}
#>           Methods:
#>             max: 1000
#>             sections:
#>               Study population:
#>               Statistical analysis:
#>           Results: {max: 1000}
#>           Discussion:
#>             max: 1200
#>             sections:
#>               Strengths and limitations:
#>       sap:
#>         sections:
#>           Background and objectives:
#>           Data sources:
#>           Study population:
#>           Exposure:
#>           Outcomes:
#>           Covariates:
#>           Statistical analysis:
#>             sections:
#>               Missing data:
#>               Subgroups:
#>               Sensitivity analyses:
```

The keys `manuscript` and `sap` are the names of `manuscript.qmd` and
`sap.qmd` without the extension. The rule `document_sections` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) reads
the newest draft. It fails a listed section that is missing, is there
twice, has no text, is out of order or has more words than `max`.

- To change a limit, change the number after `max`. A section without
  `max` has no limit.
- To add a section, write its heading on a line of its own, at its place
  in the order. End the line with a colon.
- To remove a section, delete its line and the lines below it that
  belong to it. A section that the list does not name is allowed, and
  its words count for the section above it.

[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) prints
one line with the number of words of each listed section, and its limit.
The words of a heading do not count. This is the line of a short made-up
draft:

    #> PASS  document_sections  manuscript: Abstract 4 of 250, Introduction 4 of 500, Methods 13 of 1000, Methods > Study population 6, Methods > Statistical analysis 7, Results 4 of 1000, Discussion 8 of 1200, Discussion > Strengths and limitations 5; no sap in the draft

Each FAIL line names a section and its fault. The first one of a
document also gives the counts.
[`?writeit::writeit_rules`](https://www.rwhite.no/writeit/reference/writeit_rules.html)
says which words count.

## Running on an air-gapped server

Some real data stays on a server without a network, and the numbers
leave it only as screenshots. pbn runs the scenario `real` there from
one file that you paste into R.

### The one file

The arguments `one_file_home` and `one_file_folders` of
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
in `v001_run.R` declare the paths on the server. `# pbn::to_one_file()`
and `# pbn::check_one_file()` are comments, so a normal run of
`v001_run.R` does not write or check the file. To write the file, run
the first call of the script and then
[`pbn::to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
at the console. It takes no argument, and it writes `v001_one_file.R` in
the project folder. It needs no results, so you MAY write and read the
file before the first full run:

``` r
withr::with_dir(home, pbn::to_one_file())
#> pbn: wrote v001_one_file.R in the project folder /tmp/RtmptMHf96/pbn_get_started/project: 394 lines, 16106 bytes, the longest line 155 characters.
```

The file starts with a header and the call of
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
with the paths of the server:

``` r
one <- readLines(file.path(home, "v001_one_file.R"))
cat(one[seq_len(grep("^pbn::initialize_project\\(", one) + 9)], sep = "\n")
#> # v001_one_file.R: the run of the real data of the project project, version v001,
#> # as one file for a computer without the project folder.
#> #
#> # pbn 2027.1.15 generated it on 2026-12-25 from the project folder project.
#> # Do not edit: change the project and generate again with pbn::to_one_file().
#> #
#> # The md5 of each file in this file, as pbn computes it for the manifest:
#> #   v001_run.R                    4bf6fecdb513dbefdadc425137f80423
#> #   v001_functions/_cfg.R         58b5572c834365fe2b79bb90201b69b9
#> #   v001_functions/analyses.R     5326dbb9f8aae1cf418c61686b57d737
#> #   v001_functions/data_clean.R   05702c83dc7972393f11275792fcd099
#> #   v001_functions/data_cohort.R  43f29990f101d5b44ac3ca2a747bdd51
#> #   v001_functions/data_impute.R  cf52bd2ea5cb08bf488bcd317fc93668
#> #   v001_functions/data_raw.R     a0bcded80d0a493790c98cf81a1e9ce3
#> #   v001_functions/expect.R       61d9ce05a9bc6213239cde2e5afcec80
#> #   v001_functions/fit_models.R   77e6eb88f5e839b88dbe0673d5306688
#> #   manuscript/blocks.R           38bb604832eb42b2ad5e8fe608141b1b
#> #   manuscript/formatters.R       9c1e8d63513c37123f1b0c6cf56e3db1
#> #
#> # Paste the whole file into R on the server, and run it from the top to
#> # the end. pbn writes the results to N:/durable/project/results/v001/.
#> #
#> # Workers: pbn::run_plan() below runs with workers = 2.
#> # To change the number of workers, change that argument.
#> 
#> setwd("N:/durable/project")
#> 
#> pbn::initialize_project(
#>   version = "v001",
#>   home = "N:/durable/project",
#>   folders = c(
#>     main = "N:/durable/data"
#>   ),
#>   generated = list(
#>     project = "project",
#>     source_md5 = c(
#>       "v001_functions/_cfg.R" = "58b5572c834365fe2b79bb90201b69b9",
```

In the file, the paths of the server are `home` and `folders`, and the
call has no `one_file_home` and no `one_file_folders`. The argument
`generated` holds the code of each `.R` file of `v001_functions/`: the
analysis, and then the assertion files. So the server needs no functions
folder and no `pbn.yml`. This code has no `expect_known()`,
`expect_null()` and `expect_confounded()`, because the file runs the
scenario `real` only.

`generated` also holds a copy of each file of `v001_functions/`, of
`manuscript/blocks.R` and of `manuscript/formatters.R`, with its md5.
The file writes the copies byte by byte into a temporary folder on the
server. It stops there at once when an md5 differs. So the server makes
the blocks from the same files as this computer.

The file ends with the run script, where `pbn::scenarios(CFG)` became
`pbn::scenarios(CFG, only = "real")`, and with the folder of the
results:

``` r
cat(utils::tail(one, 16), sep = "\n")
#>   raw = data_raw,
#>   clean = data_clean,
#>   cohort = data_cohort,
#>   after_cohort = data_impute,
#>   cache = TRUE
#> )
#> pbn::add_analyses(p, scenarios, name = "table1", fn = make_table1)
#> pbn::add_analyses(p, scenarios, name = "models", fn = fit_models, adjust = "x")
#> pbn::add_analyses(p, scenarios, name = "crude", fn = fit_models, adjust = "none", control = TRUE)
#> pbn::add_analyses(p, scenarios, name = "predicted", fn = predict_risk)
#> r <- pbn::run_plan(p, workers = 2)
#> pbn::save_results(r, p, scenarios, gitexclude = "predicted")
#> pbn::make_outputs(scenarios)
#> 
#> # ---- The end of the run ----
#> # The real results are in N:/durable/project/results/v001/real/.
```

The file is ASCII with LF line ends, because it goes through a
clipboard. A label MAY hold a character that is not ASCII, such as the
sign greater than or equal. pbn writes it in the file as its escape,
here `"\u2265"`, and the code of the file is
[`identical()`](https://rdrr.io/r/base/identical.html) to the code of
the project. A name that is not ASCII stops
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).
So does the path of the project folder or of the data on this computer
in one of the files, also in a comment. Put the file in git: it is what
ran on the server.
[`?to_one_file`](https://www.rwhite.no/pbn/reference/to_one_file.md)
gives the rules.

### The local proof

[`pbn::check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
first compares `v001_one_file.R` in the project with what
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
writes now, with the paths of the server of the last
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
When a line differs, it stops and says to run
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
again. So a change of `one_file_home` in `v001_run.R` also makes the
file older than the code. Then it runs the file of the project in a new
R session on this computer. The paths of the server become temporary
paths. The project folder there is an empty folder, and the folder
`main` is a copy that keeps the modification times. It compares the real
results of that run with those of the project, and the names, the raw
values and the stamps of the blocks. It prints PASS with the largest
difference, or stops with the first fault:

``` r
said <- utils::capture.output(pass <- withr::with_dir(home, pbn::check_one_file()))
```

    #> PASS: the file of pbn::to_one_file() gives the real results of the project, apart from manifest$run_date, manifest$packages, manifest$writer$version, manifest$pbn_version, manifest$data_cache$from_cache, manifest$data_cache$cache_key, manifest$fake and manifest$failed_fake_checks. It gives the names, the raw values and the stamps of 4 blocks too. The results and the raw values are identical.

Run it before you go to the server. It cannot find a difference of the
server itself, such as another version of R or of a package there. When
the code changed after the last run, it says that the results are older
than the code, and runs nothing. Without real results, it stops after
the comparison of the file.

On a computer without the real data, the folders MAY hold fake files in
the formats of the real data. The code that reads the real data then
runs there. pbn labels the real results as fake real data in the run
log, the output and the blocks. A one-file project gets these labels
from `one_file_home`, and its call MUST NOT give
`fake_real_data = TRUE`. A project that is not one-file says so in the
run script of that computer:

``` r
pbn::initialize_project(version = "v001", home = ".", folders = c(main = "../data"), fake_real_data = TRUE)
```

The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
never holds `fake_real_data`, and
[`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
leaves `fake` out of the comparison.
[`?initialize_project`](https://www.rwhite.no/pbn/reference/initialize_project.md)
gives the rules.

[`pbn::real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md)
returns `TRUE` on this computer and `FALSE` on the server, so `_cfg.R`
MAY use it to choose a setting. The argument
`packages_missing_ok = "qs"` of the call in `v001_run.R` lets a package
that only the server has be missing here. The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
never holds `packages_missing_ok`, so the server needs each package.

### On the server

Copy `v001_one_file.R` into R on the server, and run it from the top to
the end. It writes `results/v001/real/results.qs2` and `blocks.qs2`
there, and draws the figures and the tables into
`results/v001/real/output/`.

Then print the blocks in the same R session, as the next sections show.
In a new R session, run the file up to the end of its call of
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
first. That call writes the copies of the files again.

### The numbers on the screen

[`pbn::show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
prints the index of the blocks of the real results, and
`pbn::show_block(k)` one page of block `k`. A page has 35 rows. Start
the project in this R session with the first call of `v001_run.R`, as
you do at the console in the project folder:

``` r
withr::with_dir(home, pbn::initialize_project(
  version = "v001",
  home = ".",
  folders = c(main = "../data"),
  one_file_home = "N:/durable/project",
  one_file_folders = c(main = "N:/durable/data")
))
pbn::show_blocks()
#> pbn: 4 blocks of v001, from the real results of 2026-12-25:
#> FAKE REAL DATA
#>   1  outcome          2 rows, 1 page
#>   2  characteristics  6 rows, 1 page
#>   3  exclusions       1 row, 1 page
#>   4  odds_ratio       1 row, 1 page
#> Type pbn::show_block(k) for block k, and pbn::show_block(k, page = 2) for its page 2.
pbn::show_block("characteristics")
#> [2] characteristics
#> FAKE REAL DATA
#> page 1 of 1, rows 1 to 6 of 6
#> v001, run 2026-12-25
#> 
#>  variable group   n       value
#>   outcome   All 388 113 (29.1%)
#>   outcome     a 196  46 (23.5%)
#>   outcome     b 192  67 (34.9%)
#>         x   All 368  49.7 (9.8)
#>         x     a 188  50.0 (9.9)
#>         x     b 180  49.4 (9.7)
```

Each page has the line `v001, run <run date>`, so a screenshot shows its
version and its run date.
[`pbn::show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
stops where
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
stops, and when the values are older than the results or the code of the
blocks.

### The numbers as text

[`pbn::export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
prints the raw value of each block as the R code of
[`dput()`](https://rdrr.io/r/base/dput.html), in pages of at most 35
lines. A number has up to 17 significant digits. Each page starts with a
header line. It gives the version, the run date, the export, the block,
the page and an md5 of the text of the page. The export is an md5 of the
text of all pages. So the pages of two exports do not mix, also on one
day. This computer has fake real data, so each header line also ends
with the token `fake`:

``` r
pages <- utils::capture.output(pbn::export_blocks())
cat(utils::head(pages, 6), sep = "\n")
#> pbn-blocks v001 run 2026-12-25 export 7cdd03eb block 1/4 page 1/1 md5 231867b2 fake
#> list(outcome = structure(list(group = c("a", "b"), pct = c(23.469387755102041,
#> 34.895833333333336)), class = "data.frame", row.names = c(NA,
#> -2L)))
#> 
#> pbn-blocks v001 run 2026-12-25 export 7cdd03eb block 2/4 page 1/1 md5 1329ae00 fake
```

On this computer, write the text of the screenshots into
`results/v001/real/export_blocks.txt`.
[`pbn::import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
checks the md5 of each page, and writes `results/v001/real/blocks.qs2`:

``` r
writeLines(pages, file.path(home, "results/v001", "real", "export_blocks.txt"))
pbn::import_blocks("v001", home = home)
#> pbn: wrote /tmp/RtmptMHf96/pbn_get_started/project/results/v001/real/blocks.qs2 from 4 pages of 4 blocks, marked fake, and session_info.txt.
#> pbn: next, run pbn::make_outputs() in the project folder to draw the figures and the tables of the blocks.
```

It also writes `results/v001/real/session_info.txt`, from the pages of
the session information that
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
prints after the blocks. They hold the versions of R and of each loaded
package of the run, and the platform of the computer. They hold the md5
of each file of the code. They also hold a digest of all exported
values, and the stamp of writeit, which binds the values to their
results and their code.
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
compares the digest and writes the stamp into `blocks.qs2`. It stops on
a file without these pages.

[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
stops on a page with one wrong character, and the error names the block
and the page. It also stops on a missing page, and on a page of another
export. Import only the pages of
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
because
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
runs the file as R code.

#### Many pages: `hex = TRUE`

When a person or OCR reads the pages from the screen, type
`pbn::export_blocks(hex = TRUE)` on the server. It compresses the same
pages with xz and prints them as lines of hex, about one eighth of the
lines. The first line is a header line with the count of lines and the
md5 of all the hex. Each line of hex starts with its line number and a
checksum:

``` r
hex <- utils::capture.output(pbn::export_blocks(hex = TRUE))
cat(substr(utils::head(hex, 3), 1, 60), sep = "\n")
#> pbn-hex v001 run 2026-12-25 bytes 2064 lines 60 md5 1fc2329d
#> 0001 11735 fd377a585a0000016922de36020021011c00000010cf58cce
#> 0002 18152 cfd8ba0e3f2b5c2b7239960caded720546ff0fa1b5baa8a70
```

1.  Take a screenshot of each screen of the lines, or read them with
    OCR.
2.  Save the text as `results/v001/real/export_blocks.txt`, the same
    file as for the pages.
3.  Run `pbn::import_blocks("v001")`. It finds the header line of the
    hex.

[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
maps the characters that OCR reads for a digit to that digit, such as O
to 0 and B to 8. It stops on a line with a wrong checksum or a missing
line, and the error names all of them. Read only those lines again from
the screen. A line read again MAY replace the bad line or go at the end
of the file. Then
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
checks the md5 of all the hex, decompresses the pages, and checks each
page as above:

``` r
writeLines(hex, file.path(home, "results/v001", "real", "export_blocks.txt"))
pbn::import_blocks("v001", home = home)
#> pbn: wrote /tmp/RtmptMHf96/pbn_get_started/project/results/v001/real/blocks.qs2 from 4 pages of 4 blocks, marked fake, and session_info.txt.
#> pbn: next, run pbn::make_outputs() in the project folder to draw the figures and the tables of the blocks.
```

This computer ran the export, so the import gives the values of `fake/`
back. The comparison has a small tolerance, because R on a Mac with an
Apple processor can read a number with another last bit:

``` r
imported <- qs2::qs_read(file.path(home, "results/v001", "real", "blocks.qs2"))
exported <- qs2::qs_read(file.path(home, "results/v001", "fake", "blocks.qs2"))
all.equal(imported, exported, tolerance = 1e-14)
#> [1] TRUE
```

The stamp is the same, and it says that the values are fake:

``` r
identical(attr(imported, "writeit_blocks"), attr(exported, "writeit_blocks"))
#> [1] TRUE
attr(imported, "writeit_blocks")$fake
#> [1] TRUE
```

After an import,
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
also draws `results/v001/real/output/`, from the imported values. So a
new style of a figure needs no new run on the server.

In a one-file version, a draft reads `results/v001/real/blocks.qs2`.
After an import, the rule `built_reads_source` reads the text of the
files in `resources/` of the newest draft. It fails a draft that does
not name that file, that names another `.qs2` file, or that holds the
text `read_results`. It also fails a draft on imported fake values.

#### The draft on imported blocks

After an import, `results/v001/real/` holds `blocks.qs2` and no
`results.qs2`.
[`writeit::txt()`](https://www.rwhite.no/writeit/reference/txt.html),
[`writeit::word_table()`](https://www.rwhite.no/writeit/reference/word_table.html)
and
[`writeit::read_blocks()`](https://www.rwhite.no/writeit/reference/read_blocks.html)
then stop without `blocks_only = TRUE`.
[`writeit::make_checklists()`](https://www.rwhite.no/writeit/reference/make_checklists.html)
stops too, but only when it reads the value of a block whose `items`
name a checklist item.
[`writeit::render_built()`](https://www.rwhite.no/writeit/reference/render_built.html)
has no such argument and needs none.

Write the switch once, in the first chunk of each `.qmd` file:

``` r
#| include: false
values_file <- "../../../../results/v001/real/blocks.qs2"
blocks_file <- "../../../blocks.R"
blocks_only <- TRUE
number <- function(name, ...) {
  return(writeit::txt(name, ..., path = values_file, blocks_file = blocks_file, blocks_only = blocks_only))
}
paper_table <- function(name, ...) {
  return(writeit::word_table(name, ..., path = values_file, blocks_file = blocks_file, blocks_only = blocks_only))
}
```

The text then takes a number with `number("exclusions")`, and a chunk of
its own writes a table with
`paper_table("tab_1_characteristics", caption = "**Table 1.** The groups.")`.
Make the checklists after `render_built()`:

``` r
writeit::make_checklists(
  "manuscript/built/v001_m01",
  blocks_file = "manuscript/blocks.R",
  blocks_values = "results/v001/real/blocks.qs2",
  blocks_only = TRUE
)
```

Before the import, the same draft MAY read `fake/`. `blocks_only = TRUE`
works there too, and writeit still compares a `results.qs2` that is
there. After the import, run
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
and change these lines:

- In the first chunk of each `.qmd` file, `results/v001/fake/blocks.qs2`
  becomes `results/v001/real/blocks.qs2`.
- In the path of each figure, `../fake_data_fig_1_outcome.png` becomes
  `../fig_1_outcome.png`.
- In the calls of `render_built()` and `make_checklists()`,
  `results/v001/fake/` becomes `results/v001/real/`.

#### Big blocks

Each number of a block makes the pages longer. A grid of 2,400 rows with
one estimate in each row gave 58 pages of text, or 237 lines of hex.
[`pbn::show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
and
[`pbn::export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
print a line that starts with `Warning:` for each block with more than
`max_numbers` numbers, 1000 by default.
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
prints it before the first page, where
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
ignores it. Make such a block smaller in one of two ways:

- Return a coarser grid from the block function, for example 60 points
  of a curve in the place of 300.
- Give the block `digits`, for example
  `writeit::block(fn, format = "ci", digits = 4)`. writeit then rounds
  each double column of the raw value to 4 significant digits before it
  saves, prints, exports or draws it. Rounded numbers compress well, so
  `hex = TRUE` then prints fewer lines.

pbn does not check the numbers of a block for disclosure. A small count,
such as one person with an attribute, MAY leave the server. A
combination of attributes that identifies a person MUST NOT. The person
who exports the blocks judges the combinations.

A figure of the data of each person, such as a density, needs a block
that returns counts. `writeit::bin_counts(x, breaks)` gives the count
and the density of each bin.

## What pbn does not do yet

- A run always runs every selected scenario and simulation. pbn keeps no
  results of an earlier run to resume from.
- No tool shows the tracked changes between two Word manuscripts.
- [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) formats a
  table only through a style, as the article [Table 1
  styles](https://www.rwhite.no/pbn/articles/table1.md) shows. It gives
  no p-value for a continuous variable.
- When [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  stops on a failed analysis, the results files of an earlier run stay
  as they are.
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  reads them.
- pbn does not check a data element that is a function or an
  environment, for example an R6 object, for a change in place. In an
  element that is not a data.frame, the check leaves out each function
  and each environment, such as that of a formula.
- pbn finds an analysis that changes an object of `v001_functions/`,
  such as `CFG`. It does not find a change of a function inside the
  object, a change inside an environment of the object, or a change by a
  data function.
- With 2 or more workers, each worker has 1 thread. A threaded BLAS MAY
  then give a matrix product that differs in its last digits from that
  of `workers = 1`.
- `workers` limits the R sessions of pbn only. An analysis that starts
  its own processes in a worker multiplies them, for example with
  [`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html).
  Two workers that each start 4 processes run 8 processes at the same
  time.
- The checks between the steps compare the number of rows, not which
  rows. A `data_clean()`, or a `data_cohort()` before `$new()`, that
  drops one row and repeats another passes. pbn does not check the rows
  of the step `after_cohort`.
- The check of the rows of the data compares sizes only. A copy of the
  data with one row less passes.
- The cache stores the whole value of one data element for each scenario
  and simulation. A change of the code of one imputation computes every
  imputation again.
- The cache key holds the code of each function of `v001_functions/`
  that the data code names, also in a string such as
  `do.call("f", args)`. A function whose name the code builds when it
  runs, for example `get(paste0("f", 1))`, is not in the key. Nor is an
  object that is neither a function nor an element of `CFG`, for example
  a lookup vector in `utils.R`. A change of either then leaves the old
  data in use.
- `fake_md5` holds the code of the same functions as the cache key, and
  of no other object. A change of `CFG` or of a lookup vector in
  `utils.R` does not change `fake_md5`. `source_md5` holds the md5 of
  their files.
- No argument computes the cached data again. Delete
  `v001_cache_gitexclude/` to do that.
- A use of the cache stops when a `data_*.R` file changed after
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  Run
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  again.
- Do not run one scenario of one version in two R sessions at the same
  time. The two runs can mix the files of their results.
- [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  checks only that `results_gitexclude.qs2` holds the kinds that the
  manifest names. It does not check what is in them.
- The SE of the relative error of the model SE assumes a normal
  estimate, and an `se` independent of the estimate.
- pbn does not stop an analysis that runs. With workers, the stop of the
  run waits for the analyses that run at the time of the first failure.
