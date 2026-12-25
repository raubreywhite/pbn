# Start a new version of a project

`new_version()` freezes the version `from` and copies its run script and
its functions folder to the version `to`. The project then passes the
rule `frozen_versions_unchanged` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md).

## Usage

``` r
new_version(from = "v001", to = NULL, home = ".")
```

## Arguments

- from:

  The version to copy, `"v"` and three digits, for example `"v001"`.

- to:

  The new version, or `NULL`, the default, for the version after `from`.
  For `"v001"` that is `"v002"`.

- home:

  The project folder.

## Value

Invisibly, `to`.

## Details

`new_version()` does these steps in this order:

1.  It freezes `from` with
    [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md),
    when `<from>.frozen.md5` does not exist. When it exists and no file
    of `from` changed after it, `new_version()` leaves it as it is.

2.  It copies `<from>_run.R` to `<to>_run.R`, and each file under
    `<from>_functions/` to `<to>_functions/`.

3.  It changes the argument `version` of the call
    [`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
    in `<to>_run.R` from `from` to `to`. It changes no other text of the
    file.

4.  It adds an entry `<to>_functions/<path>` to each list under `allow:`
    of `pbn.yml` that has the entry `<from>_functions/<path>`, so the
    copied file stays allowed. `<path>` MAY be empty, as in
    `<from>_functions/`. It edits two forms of a list, each with or
    without quotes around an entry and a trailing comment:

    - a flow list `rule: [a, b]` on one line. The new entries go at the
      end of the list.

    - a block list of lines `- a`. Each new entry goes on a new line
      after the old entry.

    A new entry has the quotes of the old entry. A line that has no
    entry of `<from>_functions/` stays as it is, so each comment stays.
    The step adds no entry that the list has already. It prints each
    entry that it adds. After the edit it reads `pbn.yml` again with the
    rules of
    [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md).
    When the entries under `allow:` are not the old entries and the new
    entries, it stops. The error gives the entries to add by hand. One
    cause is a flow list on more than one line.

5.  It adds the section `## <to>` above the first section `## ` of
    `CHANGELOG.md`, with one line that names `from`. It creates
    `CHANGELOG.md` when the file does not exist. When the section is
    there already, it leaves the file as it is, and its message says so.

It stops before it writes anything in each of these cases:

- `<to>_run.R`, `<to>_functions/` or `<to>.frozen.md5` exists. The error
  names each one.

- `<from>_run.R` or `<from>_functions/` does not exist.

- `from` is not the newest version of the project. The error names the
  newest.

- `to` is not newer than each version of the project.

- `<from>.frozen.md5` exists, and a file of `from` changed, came or went
  after it. The error names each file. Put the files back, or record the
  change as intended with
  [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md).

- `<from>_run.R` has no call
  [`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  whose argument `version` is the string `from`.

- `pbn.yml` exists, and
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  cannot read its rules.

When a step stops after `new_version()` wrote something, it removes each
file and folder that the call created, also `<from>.frozen.md5`. It
writes `CHANGELOG.md` and `pbn.yml` back as they were. So a second call
can start again.

## See also

Other project setup:
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md),
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md),
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
[`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md),
[`rules()`](https://www.rwhite.no/pbn/reference/rules.md),
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)

## Examples

``` r
home <- file.path(tempdir(), "pbn_new_version_example")
dir.create(home)
pbn::create_project(home = home)
#> create_project(): wrote 17 files in /tmp/RtmpE4H9c6/pbn_new_version_example. The project is at version v001. Run pbn::verify("v001") in that folder.
pbn::new_version("v001", home = home)
#> new_version(): v001 is now frozen in v001.frozen.md5. Wrote v002_run.R and v002_functions/. Added the section ## v002 to CHANGELOG.md.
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
#> SKIP  results_pbn  there is no folder results/v002/<scenario>/ yet
#> PASS  data_file_times  each data file of the real results of the newest version has the time that it had in the run, or the results hold its md5
#> PASS  scenario_checks  every results/vNNN/<scenario>/check.csv of the newest version passes
#> SKIP  estimates_checked  there are no results of a fake scenario
#> SKIP  fake_displays  there are no results of fake data, as in a clone or after a run of the scenario real alone
#> PASS  fake_data_names  every output file of a scenario with fake data, and no file elsewhere, has a name that starts with fake_data_
#> PASS  real_results_are_fake  no real results of the newest version come from fake real data
#> PASS  real_folder_from_server  in a one-file version, results/vNNN/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#> PASS  built_reads_source  the newest draft does not name read_results(). In a one-file version with an imported results/vNNN/real/blocks.qs2, it reads that file and no other .qs2 file
#> PASS  no_nonum_outputs  no output name of the newest version, and no sheet name of an .xlsx output, starts with nonum_
#> SKIP  results_contract  there is no folder results/v002/<scenario>/ yet
#> SKIP  results_current  there is no folder results/v002/<scenario>/ yet
#> SKIP  blocks_list  no version matches results/*
#> SKIP  check_blocks  there is no folder results/v002/<scenario>/ yet
#> SKIP  built_layout  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  built_outputs_current  there is no draft, because no entry manuscript/built/* matches ^(v[0-9]{3}_m[0-9]{2})$
#> SKIP  draft_current  there is no draft
#> SKIP  drawings_current  there is no folder results/v002/<scenario>/ yet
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
