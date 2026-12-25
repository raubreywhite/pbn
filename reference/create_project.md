# Create a new project

`create_project()` writes the files of a new project at version `v001`
into the folder `home`. The project passes
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) at
once, and [`verify()`](https://www.rwhite.no/pbn/reference/verify.md)
gives a PASS on the fake scenarios without the real data.

## Usage

``` r
create_project(home = ".", folders = c(main = "../data"))
```

## Arguments

- home:

  The project folder. It MUST exist.

- folders:

  The folders outside the project that the project reads, as for
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  The run script gets them as they are given.

## Value

Invisibly, the paths of the files that it wrote, relative to `home`.

## Details

`create_project()` writes these files:

- `pbn.yml`, with the line `extends: pbn_2026_12_22`, and the sections
  and word limits of `manuscript.qmd` and `sap.qmd` for the rule
  `document_sections` of
  [`writeit::writeit_rules()`](https://www.rwhite.no/writeit/reference/writeit_rules.html).

- `v001_run.R`, the run script. Its data steps are `raw`, `clean` and
  `cohort`. It has the analysis kind `risk_difference`, adjusted for
  age, and the control `crude`, which is not adjusted.

- `v001_functions/`, with `_cfg.R`, the data steps `data_raw.R`,
  `data_clean.R` and `data_cohort.R`, the analysis
  `fit_risk_difference.R` and the checks `expect_known.R`,
  `expect_null.R` and `expect_confounded.R`.

- `manuscript/blocks.R`, with one block with a
  [`writeit::figure()`](https://www.rwhite.no/writeit/reference/figure.html)
  and one with a
  [`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html),
  `manuscript/formatters.R`, with the formatter of the table, and
  `manuscript/display.md`, the display plan.

- `README.md`, with a title from the name of `home`, a section How to
  run, and the arithmetic and the truth of each fake scenario.

- `CHANGELOG.md`, with the section `## v001`.

- `AGENTS.md`, a copy of
  `system.file("templates", "AGENTS.md", package = "pbn")`.

- `.gitignore`. git leaves out each path with `gitexclude` in its name,
  and each folder `results/<version>/<scenario>/` but `real/`. So it
  tracks no result of a fake scenario, and none in `fake/` of a one-file
  project. It tracks `run.md` and `scenarios.csv` of each version. It
  also tracks fake data in `real/`, from `fake_real_data = TRUE`. The
  same holds for old results in `archive/`.

`CFG$scenarios` has the scenario `real` and three fake scenarios:

- `known` has 10 rows. The step cohort excludes 1, and the difference of
  the risks is 0.35. `expect_known()` checks both numbers.

- `null` has 100 simulations without a difference of the risks.

- `confounded` has 100 simulations where age raises the chance of group
  b and the risk. The difference adjusted for age is 0.1.
  `expect_confounded()` checks that the adjusted analysis recovers it,
  and that the crude one does not.

The run script calls
`pbn::scenarios(CFG, only = setdiff(CFG$scenarios$scenario, "real"))`.
So a run includes each fake scenario of `CFG$scenarios`, and never
`real`. That is why `verify("v001")` gives a PASS on a computer without
the real data. Its verdict line then says that the PASS covers the fake
scenarios only. `data_raw()` stops for `real` with the message to
replace the [`stop()`](https://rdrr.io/r/base/stop.html) with code that
reads the real data. When that code is there, remove `only` from the
call.

The files hold no comments. `README.md` says why, and `CHANGELOG.md`
says what changed.

`create_project()` writes no file that is already there. It stops before
it writes anything in each of these cases:

- one of its files exists. The error names each such file.

- the package cohort is not installed, because the step `cohort` needs
  it. The error gives the line that installs it:
  `pak::pak(c("raubreywhite/pbn", "raubreywhite/cohort"))`.

When a write stops part way, `create_project()` removes each file and
folder that the call created. So a second call can start again.

## See also

Other project setup:
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md),
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
[`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md),
[`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md),
[`rules()`](https://www.rwhite.no/pbn/reference/rules.md),
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)

## Examples

``` r
home <- file.path(tempdir(), "pbn_create_example")
dir.create(home)
pbn::create_project(home = home)
#> create_project(): wrote 17 files in /tmp/RtmpE4H9c6/pbn_create_example. The project is at version v001. Run pbn::verify("v001") in that folder.
pbn::check_all(home)
#> pbn: wrote docs_gitexclude/pbn.md (pbn 2027.1.14) and docs_gitexclude/writing-a-manuscript.md (writeit 2027.1.7).
#> Rules: pbn_2026_12_22, 1 override, 0 allowed paths (pbn.yml)
#> PASS  run_script_initialises  the newest vNNN_run.R calls pbn::initialize_project() with its own version
#> PASS  version_items_complete  every vNNN_run.R has a vNNN_functions/, and the reverse
#> PASS  unknown_path  the house layout names every path at the top level, in results/ and in manuscript/
#> PASS  no_cross_version_reads  no string in the run script or the functions folder of the newest version names another version or adhoc/
#> PASS  no_local_copy_of_pbn_function  no file of the newest vNNN_functions/ defines a pbn export
#> PASS  agents_points_to_rules  AGENTS.md tells an agent to run pbn::rules() before it writes code, and pbn::check_all() before it reports
#> PASS  pbn_yml_committed  the project is not a git repository, so nothing to compare
#> PASS  readme_and_changelog  README.md and CHANGELOG.md exist, and CHANGELOG.md has a section ## vNNN for every version, a section ## vNNN_mKK for every draft, and the name of every manuscript/manual/vNNN_mKK_<INITIALS>.docx in one of the two
#> SKIP  results_pbn  there is no folder results/v001/<scenario>/ yet
#> PASS  data_file_times  each data file of the real results of the newest version has the time that it had in the run, or the results hold its md5
#> PASS  scenario_checks  every results/vNNN/<scenario>/check.csv of the newest version passes
#> SKIP  estimates_checked  there are no results of a fake scenario
#> SKIP  fake_displays  there are no results of fake data, as in a clone or after a run of the scenario real alone
#> PASS  fake_data_names  every output file of a scenario with fake data, and no file elsewhere, has a name that starts with fake_data_
#> PASS  real_results_are_fake  no real results of the newest version come from fake real data
#> PASS  real_folder_from_server  in a one-file version, results/vNNN/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#> PASS  built_reads_source  the newest draft does not name read_results(). In a one-file version with an imported results/vNNN/real/blocks.qs2, it reads that file and no other .qs2 file
#> PASS  no_nonum_outputs  no output name of the newest version, and no sheet name of an .xlsx output, starts with nonum_
#> SKIP  results_contract  there is no folder results/v001/<scenario>/ yet
#> SKIP  results_current  there is no folder results/v001/<scenario>/ yet
#> SKIP  blocks_list  no version matches results/*
#> SKIP  check_blocks  there is no folder results/v001/<scenario>/ yet
#> SKIP  built_layout  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  built_outputs_current  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_current  there is no draft
#> SKIP  drawings_current  there is no folder results/v001/<scenario>/ yet
#> SKIP  image_paths  there is no draft
#> SKIP  word_pages  there is no draft
#> SKIP  word_pages_font  there is no draft
#> SKIP  real_values_used  there is no draft
#> SKIP  draft_is_real  there is no draft
#> SKIP  built_reads_own_version  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_names  there is no draft, because there is no folder in manuscript/built/ and no .docx file in manuscript/manual/
#> SKIP  display_numbering  there is no output file and no manuscript file, so nothing to check
#> PASS  display_names  names has no set, so no order is checked
#> SKIP  guidelines_valid  there is no checklist file guidelines/*.yml
#> SKIP  guidelines_covered  there is no checklist file guidelines/*.yml
#> SKIP  methods_no_results  there is no label, because no entry results/* matches ^(v[0-9]{3})$, so there are no block values
#> SKIP  limitations_heading  there is no draft and no manuscript file, so there is no text to check
#> SKIP  document_sections  there is no .md file of the newest draft, so there is no section to check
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
#> 31 PASS, 0 WARN, 0 FAIL, 30 SKIP, 0 OFF

unlink(home, recursive = TRUE)
```
