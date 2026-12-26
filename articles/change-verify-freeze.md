# Change, verify and freeze

**FAKE DATA**

This article is for the person who changes an analysis and records its
versions. It goes on with the project of [Get started with
pbn](https://www.rwhite.no/pbn/articles/pbn.md) after the runs of [Check
an analysis on fake
data](https://www.rwhite.no/pbn/articles/check-on-fake-data.md). In the
code, `home` is the folder of the project, `root` is the folder above
it, `run_file` is `v001_run.R`, and `file` is `fit_models.R`.
`run_lines()` runs the script and shows the lines of the data.
`new_home` is the project of [“Creating a
project”](https://www.rwhite.no/pbn/articles/pbn.html#creating-a-project).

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

The two runs of the section [“A check that goes
red”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#a-check-that-goes-red)
read the cache. Change an analysis: `fit_models()` also reports the
number of imputations. The data comes from the cache again:

``` r
code <- readLines(file)
code <- sub("upper = mean(est) + z * se)", "upper = mean(est) + z * se, n_imp = length(est))", code, fixed = TRUE)
writeLines(code, file)
third <- run_lines()
#> pbn: data d, real sim_0001: reused the cache of 2026-12-26 14:21.
#> pbn: data d, known sim_0001: reused the cache of 2026-12-26 14:21.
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

The section History of [“The run
log”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-run-log)
now has one line for each run of the project. The runs with
`only = c("real", "known")` name their scenarios:

``` r
log <- readLines(file.path(home, "results/v001", "run.md"))
cat(log[seq(grep("^## History", log) + 4, length(log))], sep = "\n")
#> | Started             | Result                                   | Scenarios   |   Workers | run_plan() | save_results() | make_outputs() | pbn       |
#> |---------------------|------------------------------------------|-------------|----------:|-----------:|---------------:|---------------:|-----------|
#> | 2026-12-26 14:21:02 | All 9 assertions passed, fake real data  | 4           |         2 |       7.66 |           3.27 |           1.20 | 2027.1.16 |
#> | 2026-12-26 14:21:16 | 1 of 2 assertions failed, fake real data | real, known |         2 |       0.97 |           0.04 |                | 2027.1.16 |
#> | 2026-12-26 14:21:18 | All 2 assertions passed, fake real data  | real, known |         2 |       0.98 |           0.05 |           0.03 | 2027.1.16 |
#> | 2026-12-26 14:21:22 | 9 of 9 analyses failed, fake real data   | real, known |         2 |       1.12 |                |                | 2027.1.16 |
#> | 2026-12-26 14:21:30 | All 2 assertions passed, fake real data  | real, known |         2 |       0.97 |           0.05 |           1.28 | 2027.1.16 |
#> | 2026-12-26 14:21:35 | All 2 assertions passed, fake real data  | real, known |         2 |       1.24 |           0.05 |           1.30 | 2027.1.16 |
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
it starts v002 of the project of the section [“Creating a
project”](https://www.rwhite.no/pbn/articles/pbn.html#creating-a-project):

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

## What pbn does not do yet

Some limits are in the section of their topic: the threads and the
processes of a worker in [“Running the
plan”](https://www.rwhite.no/pbn/articles/pbn.html#running-the-plan),
and tracked changes in
[“Manuscripts”](https://www.rwhite.no/pbn/articles/manuscripts.html#manuscripts).
The limits of the checks are in [“The
checks”](https://www.rwhite.no/pbn/articles/check-on-fake-data.html#the-checks)
and [“The
results”](https://www.rwhite.no/pbn/articles/manuscripts.html#the-results).
These are the others:

- A run always runs every selected scenario and simulation. pbn keeps no
  results of an earlier run to resume from.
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
- pbn does not stop an analysis that runs. With workers, the stop of the
  run waits for the analyses that run at the time of the first failure.
