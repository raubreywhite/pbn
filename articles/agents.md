# pbn with AI agents

An AI agent can write most of the code of an analysis project. It is
harder to know whether that code is correct. Lauren Tan’s talk [All Code
Is Slop (Except Mine)](https://www.youtube.com/watch?v=ZZ19zhYnDKY) at
[AI Engineer Code 2026](https://ai.engineer/code/2026/talks/lauren-tan)
gives four rules for that trust:

1.  A choice that needs judgement to make well leads to bad code. Remove
    the choice, or forbid the option that goes wrong.
2.  Make each correction of an agent a deterministic check, not another
    line of instructions.
3.  Spend the effort on verification. Review what the code produced, not
    only the code.
4.  Write prose for the agent last, for the judgement that no check can
    make.

pbn applies these rules to a statistical analysis project, in four
layers. This article shows each layer, and three mistakes of an agent
that pbn stops.

![](data:image/svg+xml;base64,PHN2ZyB2aWV3Ym94PSIwIDAgNjQwIDMwMCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InB5ci10aXRsZSIgc3R5bGU9IndpZHRoOiAxMDAlOyBtYXgtd2lkdGg6IDY0MHB4OyBoZWlnaHQ6IGF1dG87IGRpc3BsYXk6IGJsb2NrOyBtYXJnaW46IDAgYXV0bzsgZm9udC1mYW1pbHk6IGluaGVyaXQ7Ij48dGl0bGUgaWQ9InB5ci10aXRsZSI+CkZvdXIgbGF5ZXJzLiBUaGUgd2lkZXN0LCBhdCB0aGUgdG9wLCBpcyB0aGUgbGF5b3V0IGFuZCB0aGUgQVBJIG9mIHBibi4KQmVsb3cgaXQgYXJlIHRoZSBjaGVja3MsIHRoZW4gdmVyaWZpY2F0aW9uIG9uIGZha2UgZGF0YS4gVGhlIG5hcnJvd2VzdCwKYXQgdGhlIGJvdHRvbSwgaXMgcHJvc2UgZm9yIHRoZSBhZ2VudC4KPC90aXRsZT4KPGcgc3Ryb2tlPSJjdXJyZW50Q29sb3IiIHN0cm9rZS13aWR0aD0iMSIgZmlsbC1vcGFjaXR5PSIwLjE4Ij48cG9seWdvbiBwb2ludHM9IjEwLDEwIDYzMCwxMCA1OTAsNzUgNTAsNzUiIGZpbGw9IiMyMTY2YWMiPjwvcG9seWdvbj48cG9seWdvbiBwb2ludHM9IjUwLDgwIDU5MCw4MCA1NTAsMTQ1IDkwLDE0NSIgZmlsbD0iIzIxNjZhYyIgZmlsbC1vcGFjaXR5PSIwLjEzIj48L3BvbHlnb24+PHBvbHlnb24gcG9pbnRzPSI5MCwxNTAgNTUwLDE1MCA1MTAsMjE1IDEzMCwyMTUiIGZpbGw9IiM0ZDkyMjEiPjwvcG9seWdvbj48cG9seWdvbiBwb2ludHM9IjEzMCwyMjAgNTEwLDIyMCA0NzAsMjg1IDE3MCwyODUiIGZpbGw9IiM5OTk5OTkiPjwvcG9seWdvbj48L2c+PGcgZmlsbD0iY3VycmVudENvbG9yIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBmb250LXNpemU9IjE1Ij48dGV4dCB4PSIzMjAiIHk9IjM4IiBmb250LXdlaWdodD0iYm9sZCI+MS7CoExheW91dMKgYW5kwqBBUEk6wqBvbmXCoHdhecKgdG/CoGRvwqBlYWNowqB0aGluZzwvdGV4dD48dGV4dCB4PSIzMjAiIHk9IjYwIiBmb250LXNpemU9IjEzIj5vbmXCoHJ1bsKgc2NyaXB0LMKgZm91csKgZGF0YcKgc3RlcHMswqBwYm46OmZvbGRlcigpLMKgbm/CoGFzc2lnbigpPC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMTA4IiBmb250LXdlaWdodD0iYm9sZCI+Mi7CoENoZWNrczrCoGHCoGNvcnJlY3Rpb27CoHRoYXTCoGNvZGXCoGNhbsKgY2hlY2vCoGJlY29tZXPCoGHCoGNoZWNrPC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMTMwIiBmb250LXNpemU9IjEzIj5jaGVja19hbGwoKSzCoHRoZcKgY2hlY2tzwqBiZXR3ZWVuwqB0aGXCoGRhdGHCoHN0ZXBzPC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMTc4IiBmb250LXdlaWdodD0iYm9sZCI+My7CoFZlcmlmaWNhdGlvbsKgb27CoGZha2XCoGRhdGE8L3RleHQ+PHRleHQgeD0iMzIwIiB5PSIyMDAiIGZvbnQtc2l6ZT0iMTMiPnNjZW5hcmlvc8Kgd2l0aMKgZXhwZWN0ZWTCoHZhbHVlcyzCoGNoZWNrLmNzdizCoHJ1bi5tZDwvdGV4dD48dGV4dCB4PSIzMjAiIHk9IjI0OCIgZm9udC13ZWlnaHQ9ImJvbGQiPjQuwqBQcm9zZTwvdGV4dD48dGV4dCB4PSIzMjAiIHk9IjI3MCIgZm9udC1zaXplPSIxMyI+QUdFTlRTLm1kLMKgZG9jcy88L3RleHQ+PC9nPjwvc3ZnPg==)

The layers of pbn, after Tan. pbn puts most of its code into layers 1
and 2. Code enforces them. A project can turn a rule down to warn or off
only in pbn.yml, where a person sees it.

## The project

The project of this article is a smaller version of the one in [Get
started](https://www.rwhite.no/pbn/articles/pbn.md). It compares a 0/1
outcome between two groups, `a` and `b`, adjusted for a covariate `x`.
It has three scenarios:

- `real` reads the data file. Here it is a simulated csv file of 400
  rows, 12 of them with a missing outcome. In it, `x` is not related to
  the group.
- `known` has 20 rows, with a crude odds ratio of 6 that a person
  computed by hand.
- `confounded` has 140 simulations where `x` raises the chance of group
  `b` and of the outcome. The true log odds ratio, adjusted for `x`, is
  0.5.

The source of this article writes every file of the project. These are
two of the files that the agent changes below:

``` r
data_clean <- function(d) {
  data.table::setnames(d, tolower(names(d)))
  d
}
```

``` r
fit_models <- function(data, argset) {
  rhs <- if (argset$adjust == "x") "group + x" else "group"
  fit <- stats::glm(stats::as.formula(paste("outcome ~", rhs)), family = "binomial", data = data$d)
  z <- stats::qnorm(1 - (1 - CFG$level) / 2)
  est <- stats::coef(fit)[["groupb"]]
  se <- sqrt(stats::vcov(fit)["groupb", "groupb"])
  data.frame(term = "group b", estimate = est, se = se, lower = est - z * se, upper = est + z * se)
}
```

`run()` runs `v001_run.R` as `Rscript v001_run.R` does. It returns the
exit status and the lines of output:

``` r
run <- function() {
  out <- callr::rscript(file.path(home, "v001_run.R"), wd = home, show = FALSE, fail_on_status = FALSE)
  list(status = out$status, lines = strsplit(paste(out$stdout, out$stderr), "\r?\n")[[1]])
}
green <- run()
green$status
#> [1] 0
correct <- pbn::read_results("v001", home = home)$models
```

## Layer 1: one way to do each thing

An agent copies the patterns it finds. Where a project allows two ways
to do a thing, the agent picks either, and the next agent copies that
choice. pbn removes the choice:

| An agent would otherwise choose | What pbn sets |
|----|----|
| where a file goes | one layout, and [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) warns about a path that the layout does not name |
| where an exclusion happens | the step `cohort` only, through `$exclude_and_track()`, so that the exclusion table counts it |
| how code reaches the data | [`pbn::folder()`](https://www.rwhite.no/pbn/reference/folder.md) only. No absolute path and no environment variable. |
| where an analysis keeps state | nowhere. No [`assign()`](https://rdrr.io/r/base/assign.html) or `<<-`, and an analysis that changes `CFG` fails. |
| how a figure or a table is made | a block of `manuscript/blocks.R`, which [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md) draws |
| how fake output looks | the name prefix `fake_data_`, and the label “FAKE DATA” on each figure |
| what a run reports | one run log, `run.md`, in one format |

pbn makes each of these decisions once, so a review does not need to
look for them.

A check between the data steps enforces the place of an exclusion. Its
error message names the fix, so the agent does not work around the
check. Here the agent drops the rows with a missing outcome in
`data_clean()`. That is the wrong step, where the exclusion table does
not count them:

``` r
clean_file <- file.path(home, "v001_functions", "data_clean.R")
clean_code <- readLines(clean_file)
writeLines(sub("^  d$", "  d[!is.na(outcome)]", clean_code), clean_file)
dropped <- run()
cat(dropped$lines[grep(" failed:$", dropped$lines)[1] + 0:1], sep = "\n")
#> pbn: the analysis real__sim_0001__pbn_n_rows failed:
#> The data function 'd' failed: The step clean of the data "d" returned 388 rows, but the step raw returned 400 rows. The step clean MUST return a data.frame with the same number of rows. Put each exclusion in the step cohort, with $exclude_and_track(), so that pbn counts it.
writeLines(clean_code, clean_file)
```

## Layer 2: each correction becomes a check

![](data:image/svg+xml;base64,PHN2ZyB2aWV3Ym94PSIwIDAgNjQwIDI5MCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9Imxvb3AtdGl0bGUiIHN0eWxlPSJ3aWR0aDogMTAwJTsgbWF4LXdpZHRoOiA2NDBweDsgaGVpZ2h0OiBhdXRvOyBkaXNwbGF5OiBibG9jazsgbWFyZ2luOiAwIGF1dG87IGZvbnQtZmFtaWx5OiBpbmhlcml0OyI+PHRpdGxlIGlkPSJsb29wLXRpdGxlIj4KQSBwZXJzb24gY29ycmVjdHMgYSBtaXN0YWtlIG9mIGFuIGFnZW50LiBJZiBjb2RlIGNhbiBjaGVjayBpdCwgdGhlCmNvcnJlY3Rpb24gYmVjb21lcyBhIGNoZWNrLCBhbmQgdGhlIG5leHQgYWdlbnQgZ2V0cyBhbiBlcnJvciB0aGF0IG5hbWVzCnRoZSBmaXguIElmIG5vdCwgaXQgYmVjb21lcyBvbmUgbGluZSBpbiBBR0VOVFMubWQuCjwvdGl0bGU+CjxkZWZzPjxtYXJrZXIgaWQ9ImFyciIgdmlld2JveD0iMCAwIDEwIDEwIiByZWZ4PSI5IiByZWZ5PSI1IiBtYXJrZXJ3aWR0aD0iNyIgbWFya2VyaGVpZ2h0PSI3IiBvcmllbnQ9ImF1dG8tc3RhcnQtcmV2ZXJzZSI+PHBhdGggZD0iTTAsMCBMMTAsNSBMMCwxMCB6IiBmaWxsPSJjdXJyZW50Q29sb3IiIC8+PC9tYXJrZXI+PC9kZWZzPjxnIHN0cm9rZT0iY3VycmVudENvbG9yIiBzdHJva2Utd2lkdGg9IjEiIGZpbGwtb3BhY2l0eT0iMC4xNSI+PHJlY3QgeD0iMTAiIHk9IjE1IiB3aWR0aD0iMTcwIiBoZWlnaHQ9IjU2IiByeD0iNiIgZmlsbD0iIzk5OTk5OSIgLz48cmVjdCB4PSIyMzUiIHk9IjE1IiB3aWR0aD0iMTcwIiBoZWlnaHQ9IjU2IiByeD0iNiIgZmlsbD0iIzk5OTk5OSIgLz48cmVjdCB4PSIyMzUiIHk9IjExNSIgd2lkdGg9IjE3MCIgaGVpZ2h0PSI2NCIgcng9IjYiIGZpbGw9IiMyMTY2YWMiIC8+PHJlY3QgeD0iNDYwIiB5PSIxMTUiIHdpZHRoPSIxNzAiIGhlaWdodD0iNjQiIHJ4PSI2IiBmaWxsPSIjNGQ5MjIxIiAvPjxyZWN0IHg9IjEwIiB5PSIxMTUiIHdpZHRoPSIxNzAiIGhlaWdodD0iNjQiIHJ4PSI2IiBmaWxsPSIjOTk5OTk5IiBmaWxsLW9wYWNpdHk9IjAuMDYiIHN0cm9rZS1kYXNoYXJyYXk9IjQgMyIgLz48cmVjdCB4PSI0NjAiIHk9IjIyMCIgd2lkdGg9IjE3MCIgaGVpZ2h0PSI2NCIgcng9IjYiIGZpbGw9IiM0ZDkyMjEiIGZpbGwtb3BhY2l0eT0iMC4wOCIgLz48L2c+PGcgc3Ryb2tlPSJjdXJyZW50Q29sb3IiIHN0cm9rZS13aWR0aD0iMS41IiBmaWxsPSJub25lIiBtYXJrZXItZW5kPSJ1cmwoI2FycikiPjxsaW5lIHgxPSIxODAiIHkxPSI0MyIgeDI9IjIzMyIgeTI9IjQzIj48L2xpbmU+PGxpbmUgeDE9IjMyMCIgeTE9IjcxIiB4Mj0iMzIwIiB5Mj0iMTEzIj48L2xpbmU+PGxpbmUgeDE9IjQwNSIgeTE9IjE0NyIgeDI9IjQ1OCIgeTI9IjE0NyI+PC9saW5lPjxsaW5lIHgxPSIyMzUiIHkxPSIxNDciIHgyPSIxODIiIHkyPSIxNDciIHN0cm9rZS1kYXNoYXJyYXk9IjQgMyI+PC9saW5lPjxsaW5lIHgxPSI1NDUiIHkxPSIxNzkiIHgyPSI1NDUiIHkyPSIyMTgiPjwvbGluZT48L2c+PGcgZmlsbD0iY3VycmVudENvbG9yIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBmb250LXNpemU9IjEzIj48dGV4dCB4PSI5NSIgeT0iMzkiPlRoZcKgYWdlbnTCoG1ha2VzPC90ZXh0Pjx0ZXh0IHg9Ijk1IiB5PSI1NyI+YcKgbWlzdGFrZTwvdGV4dD48dGV4dCB4PSIzMjAiIHk9IjM5Ij5BwqBwZXJzb248L3RleHQ+PHRleHQgeD0iMzIwIiB5PSI1NyI+Y29ycmVjdHPCoGl0PC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMTQzIiBmb250LXdlaWdodD0iYm9sZCI+Q2FuwqBjb2RlPC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMTYxIiBmb250LXdlaWdodD0iYm9sZCI+Y2hlY2vCoGl0PzwvdGV4dD48dGV4dCB4PSI1NDUiIHk9IjEzNiI+QcKgcnVsZcKgaW7CoHBibiw8L3RleHQ+PHRleHQgeD0iNTQ1IiB5PSIxNTMiPmHCoHN0ZXDCoGNoZWNrwqBvcjwvdGV4dD48dGV4dCB4PSI1NDUiIHk9IjE3MCI+YW7CoGV4cGVjdF/CoGZ1bmN0aW9uPC90ZXh0Pjx0ZXh0IHg9Ijk1IiB5PSIxNDMiPk9uZcKgbGluZcKgaW48L3RleHQ+PHRleHQgeD0iOTUiIHk9IjE2MSI+QUdFTlRTLm1kPC90ZXh0Pjx0ZXh0IHg9IjU0NSIgeT0iMjQxIj5UaGXCoG5leHTCoGFnZW50PC90ZXh0Pjx0ZXh0IHg9IjU0NSIgeT0iMjU4Ij5nZXRzwqBhbsKgZXJyb3LCoHRoYXQ8L3RleHQ+PHRleHQgeD0iNTQ1IiB5PSIyNzUiPm5hbWVzwqB0aGXCoGZpeDwvdGV4dD48dGV4dCB4PSI0MzEiIHk9IjEzOSIgZm9udC1zaXplPSIxMiI+eWVzPC90ZXh0Pjx0ZXh0IHg9IjIwOCIgeT0iMTM5IiBmb250LXNpemU9IjEyIj5ubzwvdGV4dD48L2c+PC9zdmc+)

Each correction goes into code where it can. A check holds for every
later agent. An agent can ignore a line of instructions.

pbn contains the checks for the corrections that apply to every project.
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) checks
the project folder against the rules that `pbn.yml` names. They are the
rules of pbn, of writeit and of checkit, see [The
packages](https://www.rwhite.no/pbn/articles/stack.md). Here an agent
makes two changes. It writes the path of the data as an absolute path.
It also adds its own version of
[`pbn::folder()`](https://www.rwhite.no/pbn/reference/folder.md) that
reads an environment variable:

``` r
raw_file <- file.path(home, "v001_functions", "data_raw.R")
raw_code <- readLines(raw_file)
writeLines(sub('pbn::folder("main", "d.csv")', '"/home/ana/project/data/d.csv"', raw_code, fixed = TRUE), raw_file)
writeLines(c(
  "folder <- function(name, file) {",
  '  file.path(Sys.getenv("DATA_DIR"), file)',
  "}"
), file.path(home, "v001_functions", "data_folder.R"))
checked <- callr::rscript(check_file, wd = home, show = FALSE, fail_on_status = FALSE)
checked$status
#> [1] 1
cat(grep("^FAIL|PASS, ", strsplit(checked$stdout, "\r?\n")[[1]], value = TRUE), sep = "\n")
#> FAIL  no_local_copy_of_pbn_function  v001_functions/data_folder.R: defines folder, a pbn export. Fix: rename the function, or use the pbn export and correct any fault in pbn.
#> FAIL  results_pbn  results/v001/confounded/results.qs2: it comes from other code than the files on the disk now: v001_functions/data_folder.R is new. Fix: run vNNN_run.R again, or delete the scenario folder when CFG$scenarios has no such scenario.
#> FAIL  results_pbn  results/v001/known/results.qs2: it comes from other code than the files on the disk now: v001_functions/data_folder.R is new. Fix: run vNNN_run.R again, or delete the scenario folder when CFG$scenarios has no such scenario.
#> FAIL  results_pbn  results/v001/real/results.qs2: it comes from other code than the files on the disk now: v001_functions/data_folder.R is new. Fix: run vNNN_run.R again, or delete the scenario folder when CFG$scenarios has no such scenario.
#> FAIL  results_current  results/v001/confounded/results.qs2: these files differ from their md5 in the manifest: v001_functions/data_raw.R. Fix: run vNNN_run.R again.
#> FAIL  results_current  results/v001/known/results.qs2: these files differ from their md5 in the manifest: v001_functions/data_raw.R. Fix: run vNNN_run.R again.
#> FAIL  results_current  results/v001/real/results.qs2: these files differ from their md5 in the manifest: v001_functions/data_raw.R. Fix: run vNNN_run.R again.
#> FAIL  no_environment_variables  v001_functions/data_folder.R: Sys.getenv on line 2. Fix: put the value in CFG, and the folder of data in the argument folders of pbn::initialize_project().
#> FAIL  no_absolute_paths  v001_functions/data_raw.R:3: "/home/ana/project/data/d.csv". Fix: start a path to data from pbn::folder(), and draw each output with a block of manuscript/blocks.R.
#> 34 PASS, 0 WARN, 9 FAIL, 22 SKIP, 0 OFF
writeLines(raw_code, raw_file)
unlink(file.path(home, "v001_functions", "data_folder.R"))
```

Each finding names the rule, the file, the line where one applies, and
the fix. The rules `results_current` and `results_pbn` also fail the
results of each scenario, because a file changed and another came after
the run. Tan also notes that an agent copies a workaround as if it were
the pattern of the code. The rule `no_local_copy_of_pbn_function` stops
one such workaround: a local copy that patches a pbn function. The fix
belongs in pbn, where every project gets it.

A project MAY set a rule to warn or off in `pbn.yml`. The finding then
shows as WARN or OFF. A person who reads `pbn.yml` thus sees every
exception of the project.
[`?check_all`](https://www.rwhite.no/pbn/reference/check_all.md) lists
the locked rules, which `pbn.yml` cannot change.

Some requirements apply to one project only, for example a variable that
MUST NOT be in a model. Put such a requirement in a check in a data
step, or in an assertion of an `expect_` function.

## Layer 3: verification on fake data

A review of the code that an agent writes finds some mistakes. A run on
fake data with expected values can find a mistake that looks correct in
the code. In pbn, the real data is one scenario among fake ones, and
every scenario runs through the same functions. So a fake scenario tests
the code that gives the real results.

Here the agent simplifies `fit_models()`. It removes the adjustment for
`x`, because it judges that `x` “adds little”. The model code has no
error:

``` r
fit_file <- file.path(home, "v001_functions", "fit_models.R")
fit_code <- readLines(fit_file)
writeLines(sub('if (argset$adjust == "x") "group + x" else "group"', '"group"', fit_code, fixed = TRUE), fit_file)
grep("rhs <-", readLines(fit_file), value = TRUE)
#> [1] "  rhs <- \"group\""
simplified <- run()
simplified$status
#> [1] 1
```

Yet the run fails, with status 1. On the real data, the estimate changes
in the third decimal only, because there `x` is not related to the
group. To look at the real results of a failed run for debugging, read
them with [`qs2::qs_read()`](https://rdrr.io/pkg/qs2/man/qs_read.html):

``` r
simplified_real <- qs2::qs_read(file.path(home, "results/v001", "real", "results.qs2"))$models
rbind(correct = correct, simplified = simplified_real)[, c("estimate", "lower", "upper")]
#>             estimate     lower     upper
#> correct    0.5568597 0.1839498 0.9297696
#> simplified 0.5583728 0.1857086 0.9310369
```

The scenario `confounded` has the true log odds ratio 0.5. Two of its
four assertions fail:

``` r
check <- utils::read.csv(file.path(home, "results/v001", "confounded", "check.csv"))
check[, c("assertion", "observed", "pass")]
#>                                              assertion
#> 1         adjusted model: bias of estimate against 0.5
#> 2  adjusted model: model SE of estimate against its SD
#> 3  adjusted model: coverage of 0.5 by the 90% interval
#> 4 crude model: bias of estimate against 0.5, a control
#>                                                   observed  pass
#> 1                             1.05; 140 of 140 simulations FALSE
#> 2 +6.0% (ModSE 0.231, EmpSE 0.218); 140 of 140 simulations  TRUE
#> 3                            0.000; 140 of 140 simulations FALSE
#> 4                             1.05; 140 of 140 simulations  TRUE
```

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
stops the script when an assertion fails.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
does not read the results of a scenario with a failed assertion. It also
does not read the real results of a run with a fake scenario with a
failed assertion:

``` r
pbn::read_results("v001", scenario = "confounded", home = home)
#> Error:
#> ! /tmp/RtmpjmrYvu/pbn_agents/project/results/v001/confounded/check.csv holds an assertion that did not pass, so read_results() does not read /tmp/RtmpjmrYvu/pbn_agents/project/results/v001/confounded/results.qs2. Fix the analysis and run it again. To look at the results for debugging, read them with qs2::qs_read("/tmp/RtmpjmrYvu/pbn_agents/project/results/v001/confounded/results.qs2").
pbn::read_results("v001", home = home)
#> Error:
#> ! manifest$failed_fake_checks of /tmp/RtmpjmrYvu/pbn_agents/project/results/v001/real/results.qs2 names a fake scenario with a failed assertion: "confounded". Its assertions are in /tmp/RtmpjmrYvu/pbn_agents/project/results/v001/confounded/check.csv. Correct the analysis, and run the scenario "real" again with the fake scenarios. To look at the results for debugging, read them with qs2::qs_read("/tmp/RtmpjmrYvu/pbn_agents/project/results/v001/real/results.qs2").
```

[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) also
fails the project. The run stopped before it wrote the blocks, so
`check_blocks` fails too:

``` r
checked <- callr::rscript(check_file, wd = home, show = FALSE, fail_on_status = FALSE)
cat(grep("^FAIL", strsplit(checked$stdout, "\r?\n")[[1]], value = TRUE), sep = "\n")
#> FAIL  scenario_checks  results/v001/confounded/check.csv: these assertions failed: adjusted model: bias of estimate against 0.5; adjusted model: coverage of 0.5 by the 90% interval. Fix: correct the analysis, and run the scenario again with pbn::run_plan() and pbn::save_results().
#> FAIL  check_blocks  results/v001/confounded/blocks.qs2: there is no such file, and each scenario folder with results needs it. Fix: declare the blocks in manuscript/blocks.R, and run vNNN_run.R again.
#> FAIL  check_blocks  results/v001/known/blocks.qs2: there is no such file, and each scenario folder with results needs it. Fix: declare the blocks in manuscript/blocks.R, and run vNNN_run.R again.
#> FAIL  check_blocks  results/v001/real/blocks.qs2: there is no such file, and each scenario folder with results needs it. Fix: declare the blocks in manuscript/blocks.R, and run vNNN_run.R again.
```

Put the code back, and the run succeeds:

``` r
writeLines(fit_code, fit_file)
run()$status
#> [1] 0
```

A person does not need to read every changed line to trust a run. These
outputs show what the run did:

- `results/v001/<scenario>/check.csv`: each assertion, what was expected
  and what was observed.
- `results/v001/run.md`: the rows before and after the exclusions, the
  exclusion tables, the assertions and the timings. It holds no text of
  an error, because an error can hold a value of the data. That text
  goes to `run_errors_gitexclude.md`, which git ignores.
- the manifest in each results file: the md5 of the run script and of
  each file of the functions folder. For the scenario `real`, it also
  holds the size and the modification time of each data file.

An assertion on fake data is correct only when its expected value is
correct. A person chooses the fake scenarios and their expected values.
An agent MUST NOT decide them alone.

## Layer 4: prose last

The layout of pbn has the file `AGENTS.md`. It holds no rule of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md): those
are in `pbn.yml` and its set. It holds what no check can test in full,
such as what a person decides and how to choose fake scenarios. Keep it
short.
[`pbn::create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
writes it from this template of pbn:

``` r
cat(readLines(system.file("templates", "AGENTS.md", package = "pbn")), sep = "\n")
# AGENTS.md

Before you write code, run `Rscript -e 'pbn::rules()'`, and before you report, run `Rscript -e 'pbn::check_all()'`. Each finding names its fix.

Before you change code, read the section of your task in the newest `docs/pbn-*/` or `docs/writeit-*/`. A person commits them after an update. Without them: https://www.rwhite.no/pbn/, https://www.rwhite.no/writeit/.

| Task | Section |
|---|---|
| Data, fake scenarios | `pbn-*/pbn.md`: "The data steps". `pbn-*/check-on-fake-data.md`: "Traps in simulated data" |
| Analyses, assertions | `pbn-*/pbn.md`: "The analyses and the controls". `pbn-*/check-on-fake-data.md`: "The checks" |
| Figures, tables | `pbn-*/manuscripts.md`: "The figures and the tables". `writeit-*/methods-results-and-displays.md`: "Displays" |
| Text | `writeit-*/writing-a-manuscript.md`: "The fixed rules". `writeit-*/prose-patterns.md`: "Prose patterns" |
| Drafts | `pbn-*/manuscripts.md`: "Manuscripts". `writeit-*/build-and-check-a-draft.md`: "Check the draft" |
| Server run | `pbn-*/air-gapped-server.md`: "Running on an air-gapped server" |

Before you start, run `git pull`. Then run `pbn::verify("vNNN")` on the newest version, so you know which findings were there before you. Run it again after a change of the analysis, until the verdict is PASS.

## What a person decides

- The fake scenarios and their expected values. An agent proposes them, and they count after a person confirms them. A later change to an expected value in an `expect_` function, or a new or a removed fake scenario, goes to that person.
- A change to `pbn.yml`, or to `manuscript/display.md`, the display plan.
- When to freeze a version, and when to start a new one.
- Whether a PASS without the scenario `real` is enough. Such a PASS covers the fake scenarios only.
- The content of `results/vNNN/real/`: the real results that come back from the server, and nothing else. In a one-file project, that is `export_blocks.txt`, which a person saves, and the `blocks.qs2` and `session_info.txt` that `pbn::import_blocks()` writes from it.
- A change to a file that is already in `manuscript/manual/`. An edit of the draft `manuscript/built/vNNN_mKK/` is a new file `manuscript/manual/vNNN_mKK_<INITIALS>.docx`, with the initials of the person who edited it.

## The fake scenarios

- Start with three: `known` (a planted effect), `null` (no effect), and one with the bias that the design must handle, such as `confounded`. Add a scenario only for a risk that these do not cover, such as missing data or a rare outcome. A descriptive study has no effect to plant: plant its shares and means.
- Take each expected value from the code that makes the fake data, never from the result of the analysis.
- Put each `expect_` function in `expect.R` or `expect_*.R` of `vNNN_functions/`. The analysis cannot see these files.
- Give each analysis kind an assertion on its estimate. A check of the rows, the names or the sign is not enough. A kind without one needs a written reason in `pbn.yml`.
- Set the limit before you see the result, for example four Monte Carlo standard errors. When an assertion fails, look for the fault. Do not widen the limit.
- Break the formula on purpose, such as two swapped groups or a wrong denominator, and see the assertion fail.
- Keep the fake data small enough for a run of minutes, and large enough to find the error that matters.
- Draw the figures and tables of one fake scenario: `output = TRUE` in `CFG$scenarios`.

## Data and files

- Never print, copy or commit a row of a person. Code reads the data folder only through `pbn::folder()`.
- Choose the file by tense: `README.md` holds the present, `CHANGELOG.md` the past, and GitHub issues the future. Write no `TODO.md`, `ROADMAP.md` or other list of work to do in a file.
- When a change makes a sentence of `README.md` false, correct it in the same commit.
- Each change to an R script gets an entry in `CHANGELOG.md`, in the section `## vNNN` of its version. Each draft has a section `## vNNN_mKK`.
- Never edit `archive/`, which holds the old versions, or a frozen draft.
- `vNNN_functions/` holds the analysis only. After a change there or in `vNNN_run.R`, run `vNNN_run.R`. When the real results come from a server, a change in `vNNN_functions/` makes them old, also a change of an `expect_` function. So does a change in `vNNN_run.R`, with the few exceptions of `?pbn::initialize_project`, section "The md5 of the run script". Ask a person first.
- In a one-file project, `vNNN_run.R` gives `one_file_home` to `pbn::initialize_project()`. The run on this computer then writes the scenario `real` to `results/vNNN/fake/`. Its numbers are fake, and it is not one of the fake scenarios.

## The manuscript

- `manuscript/blocks.R` holds each figure and each table of the paper, and `manuscript/formatters.R` the formatters. In `blocks.R`, a definition that only the drawings use has a name that starts with `draw_`. After a change in `manuscript/`, run `pbn::make_outputs()`.
- To change the number of a figure or a table, run no analysis:
  1. Change the number in `manuscript/blocks.R`.
  2. Run `pbn::make_outputs()`.
  3. Correct the numbers in the `.qmd` files of the draft, also in the captions, and render the draft again.
- Labels are identifiers: the manuscript quotes figure labels, legend titles, panel tags and table headers. To change one, change the code, the README and the text in one commit.
- `manuscript/built/vNNN_mKK/` is one draft. Put its `.qmd` files in `resources/`, and build it with `writeit::render_built()`.

## Settled, do not reopen

Write here each decision, who took it, and the date. Agents do not reopen it.
```

The template points the agent to the file and the section for each task.
The folder `docs/` holds each article of pbn and of writeit as one file
in plain Markdown, which pbn downloads from the two websites.
[llms.txt](https://www.rwhite.no/pbn/llms.txt) lists every other page.
The question of the study goes into `README.md`. A project MAY add to
`AGENTS.md` a decision of a person that is not a check yet. Each such
decision is a candidate for a check in layer 2.

pbn supports two more practices:

- **The analysis plan is the specification and the decision log.** A
  changed decision goes into the plan first, with a date and a reason,
  and then into the code. In pbn, the values of the plan go into `CFG`.
  The true values of its simulations go into the fake scenarios, where
  the `expect_` functions check them.
- **Keep the data on its server.** The agent works on the code and on
  the fake scenarios, and needs no real data. A person runs the code on
  the server.
  [`pbn::to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes one R script that runs the scenario `real` on a server without
  a network.

Two folders keep the work of an agent apart from the numbers that count:

- **`manuscript/built/vNNN_mKK/`** holds the drafts that code builds
  from the blocks. An edit of a person is a new file in
  `manuscript/manual/`, so no rebuild overwrites it.
- **`results/vNNN/fake/`** holds the scenario `real` of a one-file
  project on this computer. A one-file project is one whose run script
  gives `one_file_home`, and its data on this computer are fake.
  `results/vNNN/real/` then holds only the real results that come back
  from the server, so they can stay beside the local run. `fake/` stands
  in for the real results. It is not one of the fake scenarios, which
  have planted effects and an `expect_` function.

## What the checks do not catch

The checks find only the mistakes that they name. [What pbn does not do
yet](https://www.rwhite.no/pbn/articles/change-verify-freeze.html#what-pbn-does-not-do-yet)
lists the gaps. One of them applies to code that an agent writes. The
cache key holds the code of each function of `v001_functions/` that the
data code names, also in a string. A function whose name the code builds
when it runs, for example `get(paste0("f", 1))`, can change, and the run
then uses the old data.
