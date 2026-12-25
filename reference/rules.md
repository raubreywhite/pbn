# Print the rules that check a project

`rules()` prints each rule of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md), in
its order: the rules of pbn, of writeit and of checkit. It runs no rule,
and it reads only `pbn.yml`.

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
`package`, `rule`, `level`, `needs`, `fix` and `parameters`.
`parameters` is `""` for a rule without parameters.

## Details

It prints one line for each rule: the name, the level after the changes
of `pbn.yml`, and what the rule needs. Each finding of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) names
its fix.

## See also

[`?check_all`](https://www.rwhite.no/pbn/reference/check_all.md),
[`writeit::writeit_rules()`](https://www.rwhite.no/writeit/reference/writeit_rules.html)
and
[`checkit::general_rules()`](https://www.rwhite.no/checkit/reference/general_rules.html)
for the details of each rule.

Other project setup:
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md),
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md),
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
[`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md),
[`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md),
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)

## Examples

``` r
home <- tempfile()
dir.create(home)
writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
pbn::rules(home)
#> pbn: wrote docs_gitexclude/pbn.md (pbn 2027.1.14) and docs_gitexclude/writing-a-manuscript.md (writeit 2027.1.7).
#> Rules: pbn_2026_12_22, 0 overrides, 0 allowed paths (pbn.yml)
#> 
#> Rules of pbn:
#> run_script_initialises (FAIL): the newest vNNN_run.R calls pbn::initialize_project() with its own version
#> version_items_complete (FAIL): every vNNN_run.R has a vNNN_functions/, and the reverse
#> unknown_path (WARN): the house layout names every path at the top level, in results/ and in manuscript/
#> no_cross_version_reads (FAIL): no string in the run script or the functions folder of the newest version names another version or adhoc/
#> no_local_copy_of_pbn_function (FAIL): no file of the newest vNNN_functions/ defines a pbn export
#> agents_points_to_rules (FAIL): AGENTS.md tells an agent to run pbn::rules() before it writes code, and pbn::check_all() before it reports
#> pbn_yml_committed (WARN): pbn.yml has no uncommitted change
#> readme_and_changelog (FAIL): README.md and CHANGELOG.md exist, and CHANGELOG.md has a section ## vNNN for every version, a section ## vNNN_mKK for every draft, and the name of every manuscript/manual/vNNN_mKK_<INITIALS>.docx in one of the two
#> results_pbn (FAIL): in every results/vNNN/<scenario>/ of the newest version, the results files pass the checks of pbn, and come from the run script, the files of the functions folder and the data files that are there now
#> data_file_times (WARN): each data file of the real results of the newest version has the time that it had in the run, or the results hold its md5
#> scenario_checks (FAIL): every results/vNNN/<scenario>/check.csv of the newest version passes
#> estimates_checked (FAIL): for each analysis kind without control = TRUE, an assertion of a fake scenario fails when the numbers of the kind change, or pbn.yml has a written reason
#> fake_displays (FAIL): when manuscript/blocks.R declares a figure or a table, the newest version has the output of one scenario or more with fake data
#> fake_data_names (FAIL): every output file of a scenario with fake data, and no file elsewhere, has a name that starts with fake_data_
#> real_results_are_fake (WARN): no real results of the newest version come from fake real data
#> real_folder_from_server (FAIL): in a one-file version, results/vNNN/real/ of the newest version holds only export_blocks.txt and the blocks.qs2 and session_info.txt of pbn::import_blocks()
#> built_reads_source (FAIL): the newest draft does not name read_results(). In a one-file version with an imported results/vNNN/real/blocks.qs2, it reads that file and no other .qs2 file
#> no_nonum_outputs (FAIL): no output name of the newest version, and no sheet name of an .xlsx output, starts with nonum_
#> 
#> Rules of writeit:
#> results_contract (FAIL): every results.qs2 and sim_NNNN.qs2 in results/vNNN/<scenario>/ of the newest version passes writeit::check_results()
#> results_current (FAIL): every results/vNNN/<scenario>/results.qs2 of the newest version comes from the functions folder on the disk now
#> blocks_list (FAIL): manuscript/blocks.R assigns blocks, a list of blocks, and no other code uses a name of that file
#> check_blocks (FAIL): every results/vNNN/<scenario>/blocks.qs2 of the newest version comes from the results and the blocks of manuscript/blocks.R as they are now
#> built_layout (FAIL): the top of the newest draft folder manuscript/built/{version} holds only the .docx files, the output copies of writeit::render_built() and the folder resources
#> built_outputs_current (FAIL): each file of results/{analysis}/{scenario}/output has a copy with the same md5 in the newest draft folder manuscript/built/{version}, and no other file there has an output name
#> draft_current (FAIL): the newest draft is not older than the values and the code of the blocks
#> drawings_current (FAIL): every figure and table in results/vNNN/<scenario>/output/ of the newest version is one of a block, and is not older than its values and its code
#> image_paths (FAIL): each image of the newest draft is a file at the top of the draft
#> word_pages (FAIL): the pages of the newest draft have no fault
#> word_pages_font (WARN): no finding of word_pages depends on a font that this computer does not have
#> real_values_used (FAIL): the newest draft has no fake values while real values of its version exist
#> draft_is_real (WARN): the newest draft has no fake values
#> built_reads_own_version (FAIL): each .qs2 file that the sources of the newest draft folder manuscript/built/{version} name is the blocks file of its record
#> draft_names (FAIL): each folder of manuscript/built and each .docx file of manuscript/manual has a name that matches its pattern
#> display_numbering (FAIL): every output name has a number or is a nonum_ file that is no workbook, every sheet name has a number, and the manuscript cites each series in the order 1, 2, 3
#> display_names (FAIL): the names of each set have one order in each table
#> guidelines_valid (FAIL): each guidelines/*.yml follows the checklist schema
#> guidelines_covered (WARN): each result item of guidelines/*.yml has a block, and each item of a block is in guidelines/*.yml
#> methods_no_results (FAIL): the Methods section of the manuscript holds no interval, no p-value, no number with three or more significant digits and no number with a number in brackets of a block
#> limitations_heading (FAIL): the Discussion section of each manuscript file has a heading that holds the word "limitation"
#> document_sections (FAIL): each listed document has its sections within their limits
#> no_plot_title (FAIL): no .R file gives a figure a title
#> no_plot_subtitle (FAIL): no .R file gives a figure a subtitle
#> no_plot_caption (FAIL): no .R file gives a figure a caption
#> no_em_dash (FAIL): no line of the .md files of the newest draft holds an em dash
#> no_list_lines (FAIL): no line of the main text of the .md files of the newest draft is a list line, outside the sections of lists_under
#> no_internal_names (FAIL): no line of the .md files of the newest draft, outside the reference section, holds an internal name
#> cross_references_found (FAIL): each pointer of the .md files of the newest draft names an item with a caption or a heading
#> pointers_kept (FAIL): each pointer names the same display as in the draft before
#> display_text_length (WARN): no caption, note or legend of the newest draft has more words than its limit
#> 
#> Rules of checkit:
#> rule_set_pinned (FAIL): each package of the rule set is installed at its minimum version or newer
#> lower_case_names (FAIL): no capital letter in a name
#> frozen_versions_unchanged (FAIL): every version but the newest has a vNNN.frozen.md5, and no file of a frozen version or draft changed
#> changelog_with_code (WARN): every uncommitted change to the run script, the functions folder or the .R files of manuscript/ comes with a change to CHANGELOG.md
#> gitexclude_not_tracked (FAIL): git tracks no path with gitexclude in its name
#> loc_per_file (FAIL): no .R file has more than 1000 code lines, other than manuscript/blocks.R
#> cyclomatic_complexity (FAIL): no function of an .R file has a cyclomatic complexity above 15
#> comment_share (WARN): no .R file has more than 25% comment lines
#> no_environment_variables (FAIL): no .R file calls Sys.getenv or Sys.setenv
#> no_local_assign (FAIL): no .R file calls local, assign, delayedAssign, assignInNamespace or assignInMyNamespace, or uses <<- or ->>
#> no_escape_hatches (WARN): no .R file calls suppressWarnings(), suppressMessages(), try(), tryCatch() or withCallingHandlers()
#> no_absolute_paths (FAIL): no .R file has an absolute path or a file.path() from a string
unlink(home, recursive = TRUE)
```
