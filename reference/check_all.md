# Check a project against the rules of pbn, writeit and checkit

`check_all()` checks the project folder `home` in one call of
[`checkit::check_folder()`](https://www.rwhite.no/checkit/reference/check_folder.html),
and prints one line for each finding. In a session that is not
interactive, it quits R with status 1 when a rule fails.

## Usage

``` r
check_all(home = ".")
```

## Arguments

- home:

  The project folder. It MUST hold the file `pbn.yml`.

## Value

Invisibly, a data.frame of the findings with the columns `rule`,
`status`, `path` and `detail`.

## Details

It runs the 18 rules of pbn below, then the 31 rules of
[`writeit::writeit_rules()`](https://www.rwhite.no/writeit/reference/writeit_rules.html),
then the 12 rules of
[`checkit::general_rules()`](https://www.rwhite.no/checkit/reference/general_rules.html),
each rule once. The help pages of writeit and checkit give the details
of their rules.
[`rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints all 61
rules.

The first line names the rule set of `pbn.yml`, and counts its changes
and its allowed paths. Each finding prints
`PASS|WARN|FAIL|SKIP|OFF <rule> <detail>`. The detail of a WARN or a
FAIL ends with `Fix:` and the change that removes the finding. SKIP
means that the project does not have what the rule reads, such as a
draft. A count line comes last.

## The files that the rules read

- In a git repository, the files that git tracks or does not ignore.
  Otherwise, the files on the disk. The rules on results, blocks and
  output read the disk in both cases, because git ignores the results of
  fake data.

- The rules on code read the `.R` files of the newest version, and those
  directly in `manuscript/`. The newest version is the `vNNN` with the
  largest `NNN`. They do not read `vNNN_one_file.R` of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md),
  `adhoc/` or an older version.

- `frozen_versions_unchanged` reads the files that each
  `vNNN.frozen.md5` of
  [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
  and each manifest of
  [`writeit::freeze_built()`](https://www.rwhite.no/writeit/reference/freeze_built.html)
  covers. Each version but the newest needs its manifest.

- No rule reads the folder `archive/`. Move an old version there. No
  rule reads `docs_gitexclude/` either, see
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).

`results_pbn`, `results_contract`, `results_current`, `check_blocks` and
`drawings_current` read each scenario folder `results/vNNN/<scenario>/`
of the newest version, and the folder that the newest draft reads:

- Each folder needs its `results.qs2` and its `blocks.qs2`. So a project
  with results needs `manuscript/blocks.R`.

- The folder `real/` of a one-file version with `blocks.qs2` and without
  `results.qs2` holds the blocks from the server. There, the rules check
  the stamp of the blocks.

- The three rules on results fail when `run.md` names a run on real data
  and there are no real results. Results from fake real data are no real
  results.

- `drawings_current` reads each scenario whose manifest has `output`
  `TRUE`, also when its folder `output/` is gone. These are the
  scenarios that
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  draws. It also reads each other scenario with output of an earlier
  run, so an old figure or table fails there too.

Each other rule on the manuscript reads the scenario that the newest
draft shows.

## The rules of pbn

- `run_script_initialises` (FAIL): the newest `vNNN_run.R` has no call
  [`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  whose `version` argument is the string `"vNNN"`. A call with an
  argument that
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  does not have does not count, and the detail names that argument.

- `version_items_complete` (FAIL): a `vNNN_run.R` has no
  `vNNN_functions/`, or the reverse.

- `unknown_path` (WARN): the house layout does not name a path. The rule
  reads the top level, `results/`, the files directly in
  `results/vNNN/`, the folders of `manuscript/` and the content of
  `manuscript/manual/`. A top-level dotfile and a top-level `*.Rproj`
  file are never unknown.

- `no_cross_version_reads` (FAIL): a string constant of the run script
  or of an `.R` file at the top of the functions folder names another
  version, an item of it or the folder `adhoc/`. The rule splits each
  string at `/` and `\`, and compares each part:

  - `"v001"`, `"../v001_functions/get_data.R"` and `"adhoc/helpers.R"`
    fail in version `v002`.

  - the own version, a column such as `"v001_age"`, `"v10"`, and a part
    with more words pass. The rule misses a string that
    [`paste0()`](https://rdrr.io/r/base/paste.html) builds.

- `no_local_copy_of_pbn_function` (FAIL): an `.R` file of the functions
  folder defines a function with the name of a pbn export. The one
  exception is `get_data`.

- `agents_points_to_rules` (FAIL): `AGENTS.md` does not hold this line.
  A line break or a run of spaces counts as one space.

  `` Before you write code, run `Rscript -e 'pbn::rules()'`, and before you report, run `Rscript -e 'pbn::check_all()'`. ``

- `pbn_yml_committed` (WARN): in a git repository, `pbn.yml` differs
  from the last commit. A person decides a change to `pbn.yml`, and the
  commit records the decision.

- `readme_and_changelog` (FAIL): `README.md` or `CHANGELOG.md` is
  missing, or `CHANGELOG.md` lacks one of these:

  - a section `## vNNN` for each version, and for each version of a file
    `manuscript/manual/vNNN_mKK_<INITIALS>.docx`.

  - a section `## vNNN_mKK` for each draft `manuscript/built/vNNN_mKK/`.

  - the name of each file `manuscript/manual/vNNN_mKK_<INITIALS>.docx`,
    in the section of its version or of its draft.

- `results_pbn` (FAIL, locked): the part of the check of the results
  that writeit does not have.

  - The exclusion table and the elements that
    [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
    adds to the manifest are valid. In a stack, no element has one value
    for each row of the data of a simulation.

  - `results_gitexclude.qs2` holds exactly the kinds that the manifest
    names. The same holds for each `sim_NNNN_gitexclude.qs2`.

  - The run script has the md5 `run_script_md5` of the manifest, and no
    file of the functions folder came or went.

  - Each data file of the real results is that of `data_files` of the
    manifest, in the folders that the run script gives. Another size
    fails. For a file with another modification time, `check_all()`
    computes the md5, and another md5 fails. So a copy with the same
    content passes. This holds for each file that is on this computer,
    also in a clone. A file that went fails too, when another file of
    its folder is still there. `.gitkeep` and each file that git tracks
    do not count as another file, because a clone has them without the
    data. No rule sees a new data file before the next run.

- `data_file_times` (WARN): a data file of the real results has another
  modification time and the same size. No md5 shows whether its content
  changed. The results of an older pbn than 2027.1.4 hold none, and R
  cannot compute one of a file that it cannot read. An empty file gives
  no finding. In a one-file version, this rule and `results_pbn` compare
  the fake data of `results/vNNN/fake/`. Data files that are not there
  give no finding when their folder is absent, as in a clone, and the
  PASS line names the folder. So does a folder whose path is no string
  in the run script.

- `scenario_checks` (FAIL): a `check.csv` of the newest version has a
  value of `pass` that is not `TRUE`, no assertion, or no column `pass`
  that R can read.

- `estimates_checked` (FAIL): for an analysis kind without
  `control = TRUE`, no assertion of a fake scenario fails when
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  changes the numbers of the kind. One scenario that checks it is
  enough. The section The test of the assertions of
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  describes the test.

  - The parameter `without_check` is a map from a kind to the written
    reason why no assertion checks it. An empty reason stops
    `check_all()`. A kind that the newest version does not have fails,
    also when there are real results only.

  - The rule gives SKIP without results of a fake scenario, and when an
    older pbn made the results of one or more. For a kind that no
    scenario checks, it also gives SKIP when an assertion of a scenario
    failed.

- `fake_displays` (FAIL): `manuscript/blocks.R` declares a figure or a
  table, and no results folder of fake data has an `output/` of
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
  The folder `fake/` of a one-file version counts. `drawings_current`
  checks that the output is complete and new. The rule gives SKIP
  without results of fake data. A clone and a run of the scenario `real`
  alone look the same here.
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) fails such
  a run when a fake scenario has its `expect_` function.

- `fake_data_names` (FAIL, locked): in
  `results/vNNN/<scenario>/output/`, the name of a file of fake values
  does not start with `fake_data_`. Any other file with such a name
  fails too. `fake` of the stamp of `blocks.qs2` decides, or else `fake`
  of the manifest. The files of a
  [`writeit::external()`](https://www.rwhite.no/writeit/reference/external.html)
  and the copies in `manuscript/built/` do not count.

- `real_results_are_fake` (WARN): `results/vNNN/real/results.qs2` comes
  from a run with `fake_real_data = TRUE` of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).

- `real_folder_from_server` (FAIL): in a one-file version,
  `results/vNNN/real/` holds something other than `export_blocks.txt`,
  the files that
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  writes and the output of
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).

- `built_reads_source` (FAIL): the newest draft reads its numbers past
  the check of
  [`writeit::writeit_rules()`](https://www.rwhite.no/writeit/reference/writeit_rules.html).
  The rule reads the text of the `.qmd`, `.Rmd` and `.R` files of
  `resources/`, at any depth and hidden files too, and a comment counts:

  - The text `read_results` fails.
    [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
    reads a results file, and nothing in the draft shows whether its
    numbers are fake.

  - In a one-file version with the `real/blocks.qs2` of
    [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
    one piece of text of a `.qmd` or `.R` file MUST be
    `../../../../results/vNNN/real/blocks.qs2`. Each other piece that
    holds `.qs2` fails. So does a draft on blocks from pages of fake
    data.

- `no_nonum_outputs` (FAIL, locked): the name of an output file, after
  `fake_data_`, or of a sheet of an `.xlsx` output starts with `nonum_`,
  in any case.

## The file pbn.yml

The smallest `pbn.yml` is one line, which names the one rule set of pbn:

    extends: pbn_2026_12_22

To read the set, with each parameter, run
`readLines(system.file("rules", "pbn_2026_12_22.yml", package = "pbn"))`.

The key `rules` MAY change the level of a rule, `fail`, `warn` or `off`,
or a parameter. The key `allow` MAY list paths for each rule. The key
`ignore` MAY list top-level folders that only the locked rules read. It
cannot name a folder of the layout.
[`checkit::folder_findings()`](https://www.rwhite.no/checkit/reference/folder_findings.html)
gives the details. This `pbn.yml` uses each key:

    extends: pbn_2026_12_22
    rules:
      cyclomatic_complexity: {limit: 25}
      unknown_path: off
      estimates_checked:
        without_check:
          table1: "It describes the cohort, and holds no estimate."
    allow:
      lower_case_names: [adhoc/Old_notes.txt, adhoc/Drafts/]
    ignore: [old_work/]

pbn decides these parameters of the rules of writeit itself, and
`pbn.yml` cannot set them: the paths of the results, the blocks, the
output and the drafts, the patterns of their versions, and
`blocks_only`. The error names the parameter.

`pbn.yml` cannot change the level of a locked rule or allow a path for
it. The locked rules are `results_pbn`, `fake_data_names`,
`no_nonum_outputs`, `results_contract` and `gitexclude_not_tracked`.
`check_all()` and
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
stop on an error in `pbn.yml` before any rule runs, with a message that
names the key.

## See also

Other checks:
[`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md),
[`verify()`](https://www.rwhite.no/pbn/reference/verify.md)

## Examples

``` r
home <- file.path(tempdir(), "pbn_check_example")
dir.create(file.path(home, "v001_functions"), recursive = TRUE)
writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
writeLines(
  'pbn::initialize_project(version = "v001", home = ".", folders = c(main = "x"))',
  file.path(home, "v001_run.R")
)
file.copy(system.file("templates", "AGENTS.md", package = "pbn"), home)
#> [1] TRUE
writeLines("# A fake project", file.path(home, "README.md"))
writeLines(c("# Changelog", "", "## v001"), file.path(home, "CHANGELOG.md"))
found <- pbn::check_all(home)
#> pbn: wrote docs_gitexclude/pbn.md (pbn 2027.1.14) and docs_gitexclude/writing-a-manuscript.md (writeit 2027.1.7).
#> Rules: pbn_2026_12_22, 0 overrides, 0 allowed paths (pbn.yml)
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
#> SKIP  fake_displays  manuscript/blocks.R declares no figure and no table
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
#> 32 PASS, 0 WARN, 0 FAIL, 29 SKIP, 0 OFF
table(found$status)
#> 
#> PASS SKIP 
#>   32   29 

unlink(home, recursive = TRUE)
```
