# Create a new project

`create_project()` writes the files of a new project at version `v01`
into the folder `home`. The project passes
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
at once, and [`verify()`](https://www.rwhite.no/pbn/reference/verify.md)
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

- `pbn.yml`, with the line `extends: house_2026_12_11`.

- `v01_run.R`, the run script. Its data steps are `raw`, `clean` and
  `cohort`, and it has one analysis kind, `risk_difference`. After
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
  it ends without the real data, and otherwise calls
  [`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md).

- `v01_functions/`, with `_cfg.R`, the data steps `data_raw.R`,
  `data_clean.R` and `data_cohort.R`, the analysis
  `fit_risk_difference.R`, the checks `expect_known.R` and the output
  function `output.R`.

- `README.md`, with a title from the name of `home`, a section How to
  run, and the arithmetic of the fake scenario.

- `CHANGELOG.md`, with the section `## v01`.

- `AGENTS.md`, a copy of
  `system.file("templates", "AGENTS.md", package = "pbn")`.

- `.gitignore`, with the line `*gitexclude*`.

- `check_project.R`, with the line
  [`pbn::check_project()`](https://www.rwhite.no/pbn/reference/check_project.md).

`CFG$scenarios` has the scenario `real` and the fake scenario `known`.
`known` has 10 rows. The step cohort excludes 1, and the difference of
the risks is 0.35. `expect_known()` checks both numbers.

The run script calls
`pbn::scenarios(CFG, only = setdiff(CFG$scenarios$scenario, "real"))`.
So a run includes each fake scenario of `CFG$scenarios`, and never
`real`. That is why `verify("v01")` gives a PASS on a computer without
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
[`end_unless_real()`](https://www.rwhite.no/pbn/reference/end_unless_real.md),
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
#> create_project(): wrote 14 files in /tmp/RtmpJxqZWC/pbn_create_example. The project is at version v01. Run pbn::verify("v01") in that folder.
pbn::check_project(home)
#> Rules: house_2026_12_11, 0 overrides, 0 allowed paths (pbn.yml)
#> PASS  lower_case_names  no capital letter in a name
#> PASS  run_script_initialises  the newest vNN_run.R calls pbn::initialize_project() with its own version
#> PASS  version_items_complete  every vNN_run.R has a vNN_functions/, and the reverse
#> PASS  frozen_versions_unchanged  every version but the newest has a vNN_frozen.md5, and no file of a frozen version changed after pbn::freeze_version()
#> PASS  readme_and_changelog  README.md and CHANGELOG.md exist, CHANGELOG.md has a section ## vNN for every version, and the section ## vNN names every manuscript/manual/vNN_<INITIALS>.docx
#> PASS  agents_points_to_rules  AGENTS.md tells an agent to run Rscript -e 'pbn::rules()' before it writes code
#> PASS  changelog_with_code  the project is not a git repository, so nothing to compare
#> PASS  pbn_yml_committed  the project is not a git repository, so nothing to compare
#> PASS  results_contract  in the newest version, every vNN_results/<scenario>/results.qs2 and each vNN_results/<scenario>/sims_gitexclude/sim_NNNN.qs2 on the disk passes check_results()
#> PASS  results_current  in the newest version, every vNN_results/<scenario>/results.qs2 comes from the run script and the functions folder on the disk now
#> PASS  gitexclude_not_tracked  the project is not a git repository, so nothing to check
#> PASS  scenario_checks  every vNN_results/<scenario>/check.csv of the newest version passes
#> PASS  manual_manuscript_names  every file in manuscript/manual/ is named vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx
#> PASS  draft_manuscript_names  every .docx file under manuscript/draft/ is named vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx
#> PASS  manuscript_reads_real  manuscript/built/ reads only the real results
#> PASS  built_reads_own_version  every read_results() call in manuscript/built/vNN/ reads the version vNN
#> PASS  built_reads_source  every manuscript in manuscript/built/vNN/ reads the numbers of its source: an imported vNN_results/real/blocks.qs2 of real pages with read_blocks() or txt() in a one-file version, and no read_blocks() in another version
#> PASS  built_has_run  every folder manuscript/built/vNN/ has a vNN_run.R
#> PASS  built_outputs_current  the newest vNN_run.R calls pbn::copy_outputs("vNN") after pbn::make_outputs(), every file of vNN_results/real/output/ has a copy of the same md5 in manuscript/built/vNN/, and no other file there has an output name
#> PASS  built_layout  the top of manuscript/built/vNN/ of the newest run version holds only .docx files, the copies of pbn::copy_outputs() and the folder resources/
#> PASS  manual_not_ahead  every manuscript/manual/vNN_<INITIALS>.docx is older than the newest run version
#> PASS  manual_has_supplement  every manuscript/manual/vNN_<INITIALS>.docx of the newest manual version NN has a supplement manuscript/manual/vMM_<INITIALS>_si.docx of any initials with MM at or below NN
#> PASS  manual_si_has_main  every manuscript/manual/vNN_<INITIALS>_si.docx has the main file manuscript/manual/vNN_<INITIALS>.docx
#> PASS  fake_data_names  every file in an output_fake_data/ folder, and no file elsewhere, has a name that starts with fake_data_
#> PASS  no_local_copy_of_pbn_function  no file of the newest vNN_functions/ defines a pbn export
#> PASS  loc_per_file  no .R file outside the older versions has more than 1000 code lines
#> PASS  cyclomatic_complexity  no function of an .R file outside the older versions has a cyclomatic complexity above 15
#> PASS  comment_share  neither the run script nor an .R file of the functions folder of the newest version has more than 25% comment lines
#> PASS  no_environment_variables  no Sys.getenv or Sys.setenv in the run script or the functions folder of the newest version
#> PASS  no_cross_version_reads  no string in the run script or the functions folder of the newest version names another version or adhoc/
#> PASS  no_local_assign  no .R file outside the older versions calls local, assign, delayedAssign, assignInNamespace or assignInMyNamespace, or uses <<- or ->>
#> PASS  no_escape_hatches  neither the run script nor the functions folder of the newest version calls suppressWarnings(), suppressMessages(), try(), tryCatch() or withCallingHandlers()
#> PASS  no_absolute_paths  no .R file outside the older versions has an absolute path or a file.path() from a string, outside the arguments of pbn::initialize_project()
#> PASS  no_plot_title  no .R file outside the older versions gives a figure a title
#> PASS  no_plot_subtitle  no .R file outside the older versions gives a figure a subtitle
#> PASS  no_plot_caption  no .R file outside the older versions gives a figure a caption
#> PASS  blocks_list  blocks, when the newest functions folder has it, is a list of named functions in vNN_functions/blocks.R, and no other code uses a name of that file
#> PASS  real_results_are_fake  no real results of the newest version come from fake real data
#> PASS  real_folder_from_server  in a one-file version, vNN_results/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#> PASS  guidelines_valid  every guidelines/*.yml follows the checklist schema
#> PASS  guidelines_covered  every result item of guidelines/*.yml has a block, and every item of a block is in guidelines/*.yml
#> PASS  display_numbering  every output name and sheet name has a number or nonum_, and there is no manuscript to match
#> PASS  figures_from_blocks  each figure file of the output is a figure of a pbn::block()
#> PASS  figures_drawn  each block figure is drawn from the blocks of real/blocks.qs2
#> PASS  unknown_path  the house layout names every top-level path
#> 45 PASS, 0 WARN, 0 FAIL, 0 OFF

unlink(home, recursive = TRUE)
```
