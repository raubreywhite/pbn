# Print the rules that check a project

`rules()` prints each rule of the set that `pbn.yml` extends, in the
order of
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md).
It runs no check and reads no data or results.

## Usage

``` r
rules(home = ".")
```

## Arguments

- home:

  The top folder of the project. The default `"."` is the working
  directory.

## Value

A data.frame, invisibly, with one row for each rule and the columns
`rule`, `level`, `needs`, `fix` and `parameters`. `parameters` is `""`
for a rule without parameters.

## Details

For each rule, it prints the name, the level after the changes of
`pbn.yml`, what the rule needs, and the fix of a finding. A rule with
parameters, such as `loc_per_file`, also prints them. The text is the
text of the PASS line and of the fix of
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md).

## See also

[`?check_project`](https://www.rwhite.no/pbn/reference/check_project.md)
for the details of each rule.

Other project setup:
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md),
[`end_unless_real()`](https://www.rwhite.no/pbn/reference/end_unless_real.md),
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md),
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
[`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md),
[`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md),
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)

## Examples

``` r
home <- tempfile()
dir.create(home)
writeLines("extends: house_2026_12_02", file.path(home, "pbn.yml"))
pbn::rules(home)
#> Rules: house_2026_12_02, 0 overrides, 0 allowed paths (pbn.yml)
#> 
#> lower_case_names (FAIL)
#>   needs: no capital letter in a name
#>   fix: rename it in lower case
#> 
#> run_script_initialises (FAIL)
#>   needs: the newest vNN_run.R calls pbn::initialize_project() with its own version
#>   fix: call pbn::initialize_project(version = "vNN") in it
#> 
#> version_items_complete (FAIL)
#>   needs: every vNN_run.R has a vNN_functions/, and the reverse
#>   fix: create the missing vNN_run.R or vNN_functions/, or delete the one that is there
#> 
#> frozen_versions_unchanged (FAIL)
#>   needs: every version but the newest has a vNN_frozen.md5, and no file of a frozen version changed after pbn::freeze_version()
#>   fix: put the files of the version back as they were and make the change in a new version, or run pbn::freeze_version() again to record the change as intended
#> 
#> readme_and_changelog (FAIL)
#>   needs: README.md and CHANGELOG.md exist, and CHANGELOG.md has a section ## vNN for every version
#>   fix: create the missing file, or add the missing section ## vNN to CHANGELOG.md
#> 
#> agents_points_to_rules (FAIL)
#>   needs: AGENTS.md tells an agent to run Rscript -e 'pbn::rules()' before it writes code
#>   fix: add the line "Before you write code, run `Rscript -e 'pbn::rules()'`. It prints the rules this project is checked against." at the top of AGENTS.md
#> 
#> changelog_with_code (WARN)
#>   needs: every uncommitted change to a vNN_run.R or a file under vNN_functions/ comes with a change to CHANGELOG.md
#>   fix: add what changed and why to CHANGELOG.md, under the section of the version
#> 
#> pbn_yml_committed (WARN)
#>   needs: pbn.yml has no uncommitted change
#>   fix: commit pbn.yml after the person who decides the rules confirms the change, or restore it with git restore pbn.yml
#> 
#> results_contract (FAIL)
#>   needs: in the newest version, every vNN_results/<scenario>/results.qs2 and each vNN_results/<scenario>/sims_gitexclude/sim_NNNN.qs2 on the disk passes check_results()
#>   fix: delete the file, and write it again with pbn::run_plan() and pbn::save_results()
#> 
#> results_current (FAIL)
#>   needs: in the newest version, every vNN_results/<scenario>/results.qs2 comes from the run script and the functions folder on the disk now
#>   fix: run vNN_run.R again
#> 
#> gitexclude_not_tracked (FAIL)
#>   needs: git tracks no path with gitexclude in its name
#>   fix: remove the path from git with git rm --cached, and add the line *gitexclude* to .gitignore
#> 
#> scenario_checks (FAIL)
#>   needs: every vNN_results/<scenario>/check.csv of the newest version passes
#>   fix: correct the analysis, and run the scenario again with pbn::run_plan() and pbn::save_results()
#> 
#> manual_manuscript_names (FAIL)
#>   needs: every file in manuscript/manual/ is named vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx
#>   fix: rename it to vNN_<INITIALS>.docx, for example v01_AB.docx, or vNN_<INITIALS>_<suffix>.docx, for example v01_AB_si.docx
#> 
#> draft_manuscript_names (FAIL)
#>   needs: every .docx file under manuscript/draft/ is named vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx
#>   fix: rename the Word draft to vNN_<INITIALS>.docx, for example v01_AB.docx, or vNN_<INITIALS>_<suffix>.docx, for example v01_AB_si.docx
#> 
#> manuscript_reads_real (FAIL)
#>   needs: manuscript/built/ reads only the real results
#>   fix: remove the argument scenario from the call
#> 
#> built_reads_own_version (FAIL)
#>   needs: every read_results() call in manuscript/built/vNN/ reads the version vNN
#>   fix: read the version of the folder, as in read_results("vNN"), or move the file to the folder of the version that it reads
#> 
#> built_reads_source (FAIL)
#>   needs: every manuscript in manuscript/built/vNN/ reads the numbers of its source: an imported vNN_results/real/blocks.qs2 of real pages with read_blocks() or txt() in a one-file version, and no read_blocks() in another version
#>   fix: in a one-file version, read the numbers with pbn::read_blocks() or pbn::txt() after pbn::import_blocks() of the pages of the server, and keep a manuscript on fake numbers in manuscript/draft/; in another version, read them with pbn::read_results() or pbn::txt()
#> 
#> built_has_run (FAIL)
#>   needs: every folder manuscript/built/vNN/ has a vNN_run.R
#>   fix: move the folder to the version of the run that it reads, or create the run script of the version
#> 
#> built_outputs_current (FAIL)
#>   needs: the newest vNN_run.R calls pbn::copy_outputs("vNN") after pbn::make_outputs(), every file of vNN_results/real/output/ has a copy of the same md5 in manuscript/built/vNN/, and no other file there has an output name
#>   fix: call pbn::copy_outputs("vNN") in vNN_run.R after pbn::make_outputs(), and run vNN_run.R again
#> 
#> built_layout (FAIL)
#>   needs: the top of manuscript/built/vNN/ of the newest run version holds only .docx files, the copies of pbn::copy_outputs() and the folder resources/
#>   fix: move it to resources/ in the same folder, where pbn::render_built() renders the .qmd files
#> 
#> manual_not_ahead (FAIL)
#>   needs: every manuscript/manual/vNN_<INITIALS>.docx is older than the newest run version
#>   fix: start the next run version with the call of pbn::new_version() in the detail
#> 
#> manual_has_supplement (FAIL)
#>   needs: every manuscript/manual/vNN_<INITIALS>.docx has a supplement manuscript/manual/vMM_<INITIALS>_si.docx of any initials with MM at or below NN
#>   fix: add the supplement manuscript/manual/vNN_<INITIALS>_si.docx, or turn the rule off with the line manual_has_supplement: off under rules: in pbn.yml
#> 
#> manual_si_has_main (FAIL)
#>   needs: every manuscript/manual/vNN_<INITIALS>_si.docx has the main file manuscript/manual/vNN_<INITIALS>.docx
#>   fix: add the main file manuscript/manual/vNN_<INITIALS>.docx with the version and the initials of the _si file, or rename the _si file
#> 
#> fake_data_names (FAIL)
#>   needs: every file in an output_fake_data/ folder, and no file elsewhere, has a name that starts with fake_data_
#>   fix: write the output of fake data with pbn::make_outputs(), and rename any other file whose name starts with fake_data_
#> 
#> no_local_copy_of_pbn_function (FAIL)
#>   needs: no file of the newest vNN_functions/ defines a pbn export
#>   fix: rename the function, or use the pbn export and correct any fault in pbn
#> 
#> loc_per_file (FAIL)
#>   needs: no .R file outside the older versions has more than 1000 code lines
#>   parameters: limit: 1000
#>   fix: split the file into smaller files
#> 
#> cyclomatic_complexity (FAIL)
#>   needs: no function of an .R file outside the older versions has a cyclomatic complexity above 15
#>   parameters: limit: 15
#>   fix: split the function into smaller functions
#> 
#> comment_share (WARN)
#>   needs: neither the run script nor an .R file of the functions folder of the newest version has more than 25% comment lines
#>   parameters: limit: 0.25
#>   fix: move the explanation to README.md (why) or CHANGELOG.md (what changed)
#> 
#> no_environment_variables (FAIL)
#>   needs: no Sys.getenv or Sys.setenv in the run script or the functions folder of the newest version
#>   fix: put the value in CFG, and the folder of data in the argument folders of pbn::initialize_project()
#> 
#> no_cross_version_reads (FAIL)
#>   needs: no string in the run script or the functions folder of the newest version names another version or adhoc/
#>   fix: move the shared code into the functions folder of this version
#> 
#> no_local_assign (FAIL)
#>   needs: no .R file outside the older versions calls local, assign, delayedAssign, assignInNamespace or assignInMyNamespace, or uses <<- or ->>
#>   parameters: forbid: local(), assign(), delayedAssign(), assignInNamespace(), assignInMyNamespace(), <<-, ->>
#>   fix: return the value from a function, and assign it with <- where it is used
#> 
#> no_escape_hatches (WARN)
#>   needs: neither the run script nor the functions folder of the newest version calls suppressWarnings(), suppressMessages(), try(), tryCatch() or withCallingHandlers()
#>   fix: remove the call and let the warning or the error show, or allow the path in pbn.yml with a reason in a comment
#> 
#> no_absolute_paths (FAIL)
#>   needs: no .R file outside the older versions has an absolute path or a file.path() from a string, outside the arguments of pbn::initialize_project()
#>   fix: start a path to data from pbn::folder(), and a path for output from the argument dir of the output function of pbn::make_outputs()
#> 
#> no_plot_title (FAIL)
#>   needs: no .R file outside the older versions gives a figure a title
#>   fix: remove the title, because the legend of a figure belongs in the manuscript, or allow the path in pbn.yml
#> 
#> no_plot_subtitle (FAIL)
#>   needs: no .R file outside the older versions gives a figure a subtitle
#>   fix: remove the subtitle, because the legend of a figure belongs in the manuscript, or allow the path in pbn.yml
#> 
#> no_plot_caption (FAIL)
#>   needs: no .R file outside the older versions gives a figure a caption
#>   fix: remove the caption, because the legend of a figure belongs in the manuscript, or allow the path in pbn.yml
#> 
#> blocks_list (FAIL)
#>   needs: blocks, when the newest functions folder has it, is a list of named functions in vNN_functions/blocks.R, and no other code uses a name of that file
#>   fix: keep the list blocks and the functions of the blocks in vNN_functions/blocks.R only, and use none of its names in another file
#> 
#> real_results_are_fake (WARN)
#>   needs: no real results of the newest version come from fake real data
#>   fix: run the scenario "real" again with pbn::initialize_project(fake_real_data = FALSE)
#> 
#> real_folder_from_server (FAIL)
#>   needs: in a one-file version, vNN_results/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#>   fix: move it out of vNN_results/real/: the run on this computer writes the scenario "real" to vNN_results/fake/
#> 
#> guidelines_valid (FAIL)
#>   needs: every guidelines/*.yml follows the checklist schema
#>   fix: correct the file to the checklist schema of ?check_project
#> 
#> guidelines_covered (WARN)
#>   needs: every result item of guidelines/*.yml has a block, and every item of a block is in guidelines/*.yml
#>   fix: name the item in items of a pbn::block() in vNN_functions/blocks.R, or correct the item of the block to one of guidelines/*.yml
#> 
#> display_numbering (FAIL)
#>   needs: every output name and sheet name has a number or nonum_, and the manuscript cites each series in the order 1, 2, 3
#>   fix: rename the output file or the sheet by the scheme of ?check_project, or renumber the figures and the tables of the output function and of the manuscript in the order of their first citation
#> 
#> unknown_path (WARN)
#>   needs: the house layout names every top-level path
#>   fix: move it into a folder of the layout, such as adhoc/, or delete it
unlink(home, recursive = TRUE)
```
