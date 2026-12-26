# Changelog

## pbn 2027.1.16

- pbn now downloads the articles of pbn and writeit from their websites
  into `docs/pbn-<version>/` and `docs/writeit-<version>/` of a project,
  one file for each article. Before, it copied one long file for each
  package. It asks a website only when the installed version is newer
  than the newest folder, and it waits at most 10 seconds for a file.
  Without a connection, or when the website has another version, the
  files stay as they are, and one message says so.
- After a download, pbn removes the older folders of the package, and
  `docs/pbn.md` or `docs/writing-a-manuscript.md` of an older pbn. A
  file without the version line of pbn stays. Commit `docs/` after the
  update.
- `AGENTS.md` of a project still names the two old files. pbn prints the
  new lines for it until a person puts them in.
- An older pbn writes the old files again, so update pbn on each
  computer of a project.
- A project in the temporary folder of the computer gets no articles.
- The manual is now five articles, each with one topic. “Get started
  with pbn” links to the other four: “Check an analysis on fake data”,
  “Change, verify and freeze”, “Manuscripts in a pbn project” and
  “Running on an air-gapped server”.

## pbn 2027.1.15

- The folder of the manuals in a project is `docs/`, in place of
  `docs_gitexclude/`, and git tracks it. Commit it after an update, so
  coworkers get the manuals. pbn does not remove the old folder: delete
  it by hand.
- pbn replaces a manual only when the installed package is newer than
  the version in the first line of the file. So an older installed
  version keeps the newer copy of a coworker. pbn leaves a file without
  that line, with a message.

## pbn 2027.1.14

- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
  [`rules()`](https://www.rwhite.no/pbn/reference/rules.md) and
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  write the folder `docs_gitexclude/` of a project. It holds the manual
  of pbn and the article of writeit, copied from the installed packages,
  so they have the installed versions. The `.gitignore` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  covers it.
- `make_outputs(scenarios)`, the last step of a run, prints the FAIL
  lines of
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md), at
  most five WARN lines of each rule and the count of each status. It
  never stops the run.
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) and the
  file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  do not print them twice.
- The manual starts with a table that names the section for a task. So
  does `AGENTS.md` of a new project.
- pbn needs writeit 2027.1.7. Its rule `display_text_length` joins the
  set, at `warn`: the caption and the note of a table have at most 80
  words together, and the legend of a figure at most 100.
  [`rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints 61.

## pbn 2027.1.13

- Behaviour change: the analysis no longer sees the files `expect.R` and
  `expect_*.R` of the functions folder. Before, it could use a constant
  or a function of them without a sign, also one that replaced its own.
  Now such a use gives an error. An assertion still sees `CFG` and the
  analysis. The md5 values do not change, so results stay current.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  stops when the top level of such a file holds more than functions and
  constants. It also stops when a name is in both groups.
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
  stops when an analysis file holds an `expect_<scenario>()`.
- New
  [`get_expect()`](https://www.rwhite.no/pbn/reference/get_expect.md)
  gives an `expect_` function at the console, because it is no longer in
  the workspace.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  stops when the run script runs from another folder than `home`.
  Before, a run of a copy of a project with a full path in `home` wrote
  into the original.
- A second
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  in one R session removes what the first one sourced. Before, a
  function that was no longer in a file stayed.
- A file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  from an older pbn stops. Make it again.

## pbn 2027.1.12

- The `AGENTS.md` of a new project has a section on the fake scenarios:
  which ones to start with, where an expected value comes from, and how
  to set a limit. It also says how to handle data, where to write what,
  and that labels are identifiers. An empty section at its end is for
  settled decisions. A project that exists keeps its file: copy the
  sections by hand.
- [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  writes the fake scenarios `known`, `null` and `confounded`, and the
  control `crude`. Its example analysis adjusts for age. Before, it
  wrote `known` only.
- The manual computes one limit from the Monte Carlo standard error, and
  has a section on four traps in simulated data.

## pbn 2027.1.11

- pbn needs writeit 2027.1.5. Its rules `word_pages`, at `fail`, and
  `word_pages_font`, at `warn`, join the set. They read the pages of
  each Word file of the newest draft in LibreOffice, and give SKIP
  without LibreOffice and poppler-utils. The set has 30 rules of writeit
  now, and [`rules()`](https://www.rwhite.no/pbn/reference/rules.md)
  prints 60.
- `render_built()` starts a new page between two displays that follow
  each other. A draft of an older writeit with two of them on one page
  fails `word_pages`. Render it again, in a new folder when it is
  frozen.
- `no_list_lines` passes a list in `sap.md`, the statistical analysis
  plan.

## pbn 2027.1.10

- New rule `estimates_checked`, at `fail`. It fails an analysis kind
  whose numbers no assertion of a fake scenario checks, unless
  `without_check` in `pbn.yml` gives a written reason.
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  tests the assertions and records the result in the manifest, see
  [`?save_results`](https://www.rwhite.no/pbn/reference/save_results.md).
  The rule gives SKIP while the results of one fake scenario or more
  come from an older pbn.
- New rule `fake_displays`, at `fail`. It fails a version whose blocks
  declare a figure or a table when no results folder of fake data has
  output. The folder `fake/` of a one-file version counts. The set has
  18 rules of pbn and 28 rules of writeit, and
  [`rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints 58.
- pbn needs writeit 2027.1.3. A table sheet now has a name after its
  number, such as `tab_1_effect`, and `tab_1` stops. Give each table a
  name in `manuscript/blocks.R` and in the `.qmd` files of the draft.
  Then run
  [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
  and render the draft. No run of the analysis is necessary.
- The rules `display_names` and `pointers_kept` of writeit join the set,
  at `fail`. Without a list of names in `pbn.yml`, `display_names` finds
  nothing. With one draft, `pointers_kept` gives SKIP.
- `manifest$packages` keeps the packages that only the data code loads
  when the data comes from the cache. Before, a second run lost them.
- The manual and `AGENTS.md` of a new project give the steps for a new
  number of a figure or a table. They need no run of the analysis.

## pbn 2027.1.9

- Behaviour change: the words of a heading do not count for a word limit
  of `document_sections`. An abstract of 250 words passes `max: 250`.
  The manual and the comment in the `pbn.yml` of a new project say so.
- pbn needs writeit 2027.1.2, which counts this way.

## pbn 2027.1.8

- New rule `document_sections` of writeit, at `fail`. It checks the
  sections and the word limits that `pbn.yml` lists for each document of
  the newest draft. The set `pbn_2026_12_22` has 26 rules of writeit
  now, and [`rules()`](https://www.rwhite.no/pbn/reference/rules.md)
  prints 54. Without a list in `pbn.yml` the rule finds nothing, so an
  existing project does not change.
- [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  writes a default list for `manuscript.qmd` and `sap.qmd` into
  `pbn.yml`. The word limits of the manuscript are a start: change them
  for the journal.
- The manual says how to change the list, and shows the line of
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) with
  the counts.
- pbn needs writeit 2027.1.1, which has the rule.

## pbn 2027.1.7

- pbn needs writeit 2026.12.30, whose `render_built()` stops on a table
  that does not come from
  [`writeit::word_table()`](https://www.rwhite.no/writeit/reference/word_table.html).
  Run
  [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  once in each project, and render its draft again. Until then,
  `drawings_current` fails each older workbook, and `draft_current`
  fails each older draft whose blocks declare a table.
- The main file of a draft is `manuscript.qmd`, as in the example of
  writeit. Only this file gets double line spacing and line numbers in
  Word. The manual says so, and shows a table with
  [`writeit::word_table()`](https://www.rwhite.no/writeit/reference/word_table.html).
- The manual says when to run `git init`, and what to do with the
  example files of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md).
  It also says how to check an adjusted model by hand, when `txt()`
  needs `col`, and which paths `make_checklists()` takes.
- The manual shows the first chunk of a draft on blocks from
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
  with `blocks_only = TRUE`. It lists the lines that change from the
  fake to the real blocks.

## pbn 2027.1.6

- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  accepts results of another version of pbn. It ignores the values of
  `pbn_version` and of the column `cache_key` of `data_cache`, also in
  the stamps of the blocks. A results file without one of these fields
  still stops. Before, the check stopped after each update of pbn.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  compares three things only through the results: the kind of random
  number generator, a value of `CFG` from outside the project, such as
  an environment variable, and the body of a data function from another
  package. Before, `cache_key` showed them too, for data with
  `cache = TRUE`.

## pbn 2027.1.5

- A slow computer no longer makes the tests of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md), its
  progress and its run log fail. They use a fixed clock or wait longer.
  The behaviour of pbn does not change.
- The manual gives the path of the blocks file, and the place of the
  block names, for a draft that starts from `paper.qmd` of writeit.

## pbn 2027.1.4

- `manifest$data_files` of the real results holds the md5 of each data
  file. [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  computes it once for a run with the scenario `real`, so a large data
  file adds the time of one read. The cache key does not change.
- Behaviour change: `results_pbn` fails real results when a data file
  changed after the run. It fails a data file that went only when
  another file of its folder is still there, so a clone without the data
  passes. It compares each data file that is there, also in such a
  clone.
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  compares the size and the time with the folders of the run script, and
  runs nothing. It computes the md5 of a file only when its time differs
  and its size does not.
- New rule `data_file_times`, at `warn`. It names a data file with
  another time and the same size, when no md5 shows whether it changed.
  The results of an older pbn hold none, and R gives none for a file
  that it cannot read. pbn has 16 rules now, and
  [`rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints 53.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  accepts another version of writeit in `manifest$writer`. Before, it
  stopped after each update of writeit.
- pbn needs writeit 2026.12.29, whose `results_current` compares
  `source_md5` and no data file.
- The manual says what takes the place of `writeit.yml`,
  [`writeit::check_all()`](https://www.rwhite.no/writeit/reference/check_all.html)
  and
  [`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html)
  in a pbn project.

## pbn 2027.1.3

**A project from an older pbn needs pbn 2027.1.2 until its conversion.**
To keep that version, run `pak::pak("raubreywhite/pbn@e6b8650")`.

This version reads the new layout only: versions such as `v001`, results
in `results/v001/`, blocks in `manuscript/blocks.R`, and the one rule
set `pbn_2026_12_22`.

- The file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  holds a copy of each file of the functions folder, of
  `manuscript/blocks.R` and of `manuscript/formatters.R`. The run on the
  server writes the copies byte by byte into a temporary folder, and
  stops when an md5 differs. It then writes `blocks.qs2` and draws the
  output, with the digests of this computer.
- [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  stops when a file for the server holds the path of the project folder
  or of a data folder of this computer. A path in a comment counts too.
- Behaviour change:
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  also compares the names, the raw values and the stamps of the blocks.
  It stops with an error on each difference, on each earlier fault and
  without `manuscript/blocks.R`. Raw values MUST be identical when the
  results are identical. Before, it printed FAIL and returned `FALSE`.
- Breaking change: each header line of
  [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  names the export, an md5 of the text of all pages. The session
  information holds a digest of all values.
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  compares both, so pages of two exports of one day do not mix. It stops
  on an export without a stamp or a digest.
- [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  gives each data.table back as a data.table, also in a list. Before, it
  gave a data.frame.
- Behaviour change: the `.gitignore` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  leaves out the results of the fake scenarios and of `fake/`, in each
  `results/<version>/<scenario>/` but `real/`. git tracks `run.md` and
  `scenarios.csv`.
- Behaviour change:
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  stops after it wrote the results when the project has no
  `manuscript/blocks.R`.
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  stops without it or without `manuscript/formatters.R`.
- The help of
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  says that a Mac with an Apple processor can read a number with another
  last bit. The tests of the hex route accept that.
- New article [The
  packages](https://www.rwhite.no/pbn/articles/stack.html) says what
  checkit, writeit, pbn and swereg each do.
- pbn needs writeit 2026.12.25, for
  [`writeit::read_rendered()`](https://www.rwhite.no/writeit/reference/read_rendered.html)
  and for a draft that stays current after a run with the same values.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  no longer deletes `output/` before it writes. So
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) passes on
  a project with a draft when the run gives the same values.
  `drawings_current` also reads the old output of a scenario that
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  does not draw.
- Breaking change: pbn has one rule set, `pbn_2026_12_22`. The 13 older
  sets are gone, and a `pbn.yml` that names one stops with a message
  that names the one set. A project on an older set needs a conversion,
  or the pbn that it was written with.
- Breaking change:
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  replaces `check_project()` and the file `check_project.R`. One run of
  [`checkit::check_folder()`](https://www.rwhite.no/checkit/reference/check_folder.html)
  checks a project against the 15 rules of pbn, the 25 rules of
  [`writeit::writeit_rules()`](https://www.rwhite.no/writeit/reference/writeit_rules.html)
  and the 12 rules of
  [`checkit::general_rules()`](https://www.rwhite.no/checkit/reference/general_rules.html).
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) ends with
  it, and [`rules()`](https://www.rwhite.no/pbn/reference/rules.md)
  prints all 52 rules, one line each.
- Breaking change: 22 more rules left pbn. checkit has 11 of them.
  writeit has the 3 on the text of plots, `results_contract` and
  `results_current`. Other rules of writeit replace the 6 on
  `manuscript/`: `built_has_run`, `draft_manuscript_names`,
  `manual_has_supplement`, `manual_manuscript_names`, `manual_not_ahead`
  and `manual_si_has_main`.
- New locked rule `results_pbn`: the checks of pbn on its own parts of
  the results. It fails results whose run script changed, and results of
  a functions folder where a file came or went.
- Behaviour change: each scenario folder of the newest version needs its
  `results.qs2` and its `blocks.qs2`. So a project with results needs
  `manuscript/blocks.R`.
- Behaviour change: the rules on results fail when `run.md` names a run
  on real data and there are no real results. Results from fake real
  data do not count as real.
- `pbn.yml` cannot set the parameters of writeit that pbn decides, such
  as `blocks_only` and the paths of the results.
- Behaviour change: the code rules read the newest version and the `.R`
  files directly in `manuscript/`. They no longer read `adhoc/`. No rule
  reads `archive/`.
- Breaking change:
  [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
  writes `vNNN.frozen.md5`, in place of `vNNN_frozen.md5`.
- Behaviour change: `agents_points_to_rules` needs a line with
  [`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) and
  [`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md).
  `readme_and_changelog` needs a section `## vNNN_mKK` for each draft.
  `built_reads_source` fails `read_results` in each draft.
- Behaviour change: `unknown_path` warns on a folder of `manuscript/`
  other than `built/` and `manual/`, and on a file of
  `manuscript/manual/` that is no Word file. `scenario_checks`,
  `real_results_are_fake`, `no_nonum_outputs` and `fake_data_names` also
  read results that git ignores.
- pbn reads no `pbn_allow.txt`, and gives no advice on a file
  `pbn.yaml`.
- Breaking change: [writeit](https://www.rwhite.no/writeit/) writes the
  results and the blocks.
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  writes each `results.qs2` with
  [`writeit::write_results()`](https://www.rwhite.no/writeit/reference/write_results.html),
  and each `blocks.qs2` with
  [`writeit::make_blocks()`](https://www.rwhite.no/writeit/reference/make_blocks.html).
  pbn imports writeit and checkit.
- Breaking change: a version is `v` and three digits, such as `v001`. A
  version with two digits stops with one line that gives the new name.
- Breaking change: the results are in `results/v001/<scenario>/`, in
  place of `v01_results/<scenario>/`. The output of fake data is in
  `output/` with the prefix `fake_data_`, and the folder
  `output_fake_data/` is gone.
- Breaking change: the blocks and their formatters are in
  `manuscript/blocks.R` and `manuscript/formatters.R`. A block is a
  [`writeit::block()`](https://www.rwhite.no/writeit/reference/block.html).
  It reads `results.qs2` only, and no kind of `gitexclude`.
- Breaking change: `make_outputs(scenarios)` takes no output function.
  It draws the blocks with
  [`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html).
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  alone draws again after a change in `manuscript/`, without a run.
- Breaking change: these functions are gone, because writeit has them:
  `block()`, `figure()`, `table_sheet()`, `bin_counts()`, `txt()`,
  `read_blocks()`, `check_results()`, `copy_outputs()` (now a part of
  [`writeit::render_built()`](https://www.rwhite.no/writeit/reference/render_built.html)),
  `render_built()`, `make_checklists()`, `plot_dag()`,
  `plot_path_model()` and `panel_numbers()`.
- Breaking change: `stamp_fake()`, `make_figures()`, `update_blocks()`,
  `end_unless_real()` and `render_run()` are gone.
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  does the work of the first three.
- The manifest has the new elements `fake`, on each results file,
  `output` and `run_script_md5`. `output` tells whether
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  draws the scenario, and `drawings_current` reads it. `fake` replaces
  `fake_real_data`. `source_md5` holds the files of `vNNN_functions/`
  only.
- The rules `blocks_list`, `built_layout`, `built_outputs_current`,
  `built_reads_own_version`, `display_numbering`, `figures_drawn`,
  `figures_from_blocks`, `guidelines_covered`, `guidelines_valid` and
  `manuscript_reads_real` are gone, because writeit has them.
- [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  also prints the stamp of the values, and
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  writes it.
- [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  writes the new layout, with one figure and one table in
  `manuscript/blocks.R`.
- [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  writes `extends: pbn_2026_12_22`.
- `run_plan(workers = )` tries up to 20 other ports when its port is
  taken. Before, two runs that started at the same moment could collide,
  and one stopped.

## pbn 2027.1.2

- Behaviour change:
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) gives FAIL
  when a fake scenario of `CFG$scenarios` with an `expect_<scenario>()`
  has no `check.csv` of this run. This holds also when the run script
  leaves it out with `only`. Before, one `check.csv` of any scenario was
  enough ([\#5](https://github.com/raubreywhite/pbn/issues/5)).
- Behaviour change:
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) gives FAIL
  for a `check.csv` that R cannot read, that has no column `pass` or
  that has no row, also when `scenario_checks` is `off`. Before, such a
  file had 0 failed assertions
  ([\#5](https://github.com/raubreywhite/pbn/issues/5)).
- [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
  writes `<version>_results/scenarios.csv` after
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  It names each scenario of `CFG$scenarios`, whether the run includes
  it, and whether it has an `expect_<scenario>()`. `unknown_path` knows
  the file ([\#5](https://github.com/raubreywhite/pbn/issues/5)).
- Behaviour change:
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) also gives
  FAIL when the run did not reach
  [`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md),
  and when `real` ran and its `expect_real()` left no `check.csv`
  ([\#5](https://github.com/raubreywhite/pbn/issues/5)).
- Behaviour change: the verdict of a run on fake real data is
  `PASS on fake data only`, and no longer a plain `PASS`. This holds for
  each one-file project on its own computer
  ([\#5](https://github.com/raubreywhite/pbn/issues/5)).
- [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) names each
  scenario checked and each one missing. Its value has the new element
  `scenarios` ([\#5](https://github.com/raubreywhite/pbn/issues/5)).
- The PDF manual builds again. The help page of `check_project()` turned
  its example of an image caption into a figure, and LaTeX found no file
  for it.
- The tests run in parallel. They compare the numbers of an export and
  of [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) with a
  relative tolerance of 1e-12, because the last digits differ between
  platforms.
- `check_project()` and
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) list the
  files of the project once for each check, and no longer once for each
  question of a rule. A check with `house_2026_12_12` starts git 2 times
  and not 109 times on a project that is no git repository. The findings
  do not change.

## pbn 2027.1.1

- New rule set `house_2026_12_12`: the set `house_2026_12_11` with the
  new locked rule `no_nonum_outputs`. It fails each output file of the
  newest run version whose name starts with `nonum_`, in any case. It
  also fails each such sheet of another `.xlsx` output file. A workbook
  named `nonum_<name>.xlsx` fails as a file, and the rule does not read
  its sheets. `pbn.yml` cannot allow it, or set it to `warn` or `off`.
  The line for a new `pbn.yml` names `house_2026_12_12`.
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  still names `house_2026_12_11`, because its output function writes
  `nonum_risk_difference.csv`. Projects of an older set see no change,
  and `display_numbering` still allows `nonum_`.

## pbn 2026.12.31

- [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) styles
  have the optional field `p.significant`: `p` with that many
  significant figures, and at most `p.digits` decimals. The Lancet asks
  for two significant figures, at most four decimals, or p\<0·0001
  ([\#4](https://github.com/raubreywhite/pbn/issues/4)).
- [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) styles
  have the optional field `cont.other_template`. A `"cont"` variable
  with `template = "other"` in `vars` gets it, so a table can give mean
  (SD) and median (IQR) for different variables
  ([\#4](https://github.com/raubreywhite/pbn/issues/4)).
- The fake data of a style proof can have a weight: a row of type
  `weight` in `vars_<k>.csv` names a column of whole numbers, and the
  test counts each fake person that many times. So a large Table 1 keeps
  its printed counts and their thousands mark, and its cells can be
  checked ([\#4](https://github.com/raubreywhite/pbn/issues/4)).
- A source of a style or an exception can cite a guideline by a line of
  its text file, as `L54`, in place of a page
  ([\#4](https://github.com/raubreywhite/pbn/issues/4)).
- The formatting code of
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) moved from
  `R/table1.R` to `R/table1_format.R`, to keep each file under 1000 code
  lines.

## pbn 2026.12.30

- New rule set `house_2026_12_11`: the set `house_2026_12_10`, but
  `manual_has_supplement` reads only the main files of the newest manual
  version. A manual from before the project had a supplement cannot
  change, so under the older sets it failed for ever. The line for a new
  `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_12_11`. Projects of an older set see no change.
- [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) no longer
  stops or prints a comma as the decimal point under
  `options(OutDec = ",")`. It formats each number with the decimal point
  `.`, or the `decimal.mark` of the style
  ([\#4](https://github.com/raubreywhite/pbn/issues/4)).

## pbn 2026.12.29

- [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  has the new argument `width`, the most characters of one line of hex.
  The default is `getOption("width")`, the width of the console, which
  RStudio keeps up to date. Before, each line of hex had 192 hex
  characters and 203 characters in all. In a narrower console each line
  wrapped onto two rows, and a reader of the screen could not match the
  rows.
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  reads lines of any length, so it also reads the pages of an older pbn.
  Pages printed without `hex = TRUE` do not change.

## pbn 2026.12.28

- `copy_outputs()` in a one-file version without
  `<version>_results/real/output/` no longer stops. It prints the steps
  to run,
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
  `make_figures()` and `copy_outputs()`, and returns `character(0)`
  invisibly. In a one-file version only `make_figures()` writes that
  folder, so a run script that calls `copy_outputs()`, as
  `built_outputs_current` asks, stopped on every run on fake data. Other
  projects see no change.

## pbn 2026.12.27

- New `table_sheet()` declares the table of a block. Give it as the new
  argument `table` of `block()`, for example
  `table = pbn::table_sheet("tab_1")`.
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  and `make_figures()` write the formatted value of the block, which
  MUST be a data.frame, as the sheet `tab_1` of `tables.xlsx` in the
  output folder. So a one-file version gets its tables into
  `real/output/` from the imported blocks, and `display_numbering` finds
  them. A project without a block table sees no change.
- `make_figures()` prints the block figures and the block tables that it
  drew, and
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  names both in its next step.

## pbn 2026.12.26

- `figure()` has the argument `formats`, `"pdf"` by default. With
  `formats = c("pdf", "png")`,
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  and `make_figures()` also write `<name>.png` at 300 dots per inch, for
  a Word manuscript that cannot hold a PDF.
- `make_figures()` without
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  now says what to run: the first call of `<version>_run.R`, then
  `make_figures()`.
- [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  stops with a clear error when `version` is a file path. The error says
  where to save the pages of
  [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md).
- [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  ends with the next step when `blocks.R` declares a block figure: run
  the first call of `<version>_run.R`, then `make_figures("<version>")`.
- New rule set `house_2026_12_10`: the set `house_2026_12_03` with the
  new rule `figures_drawn` at `warn`. When `real/blocks.qs2` of the
  newest version exists, it warns on each block figure that is not drawn
  from it: no file in `real/output/`, or a sheet of
  `data_behind_figures.xlsx` that differs from the block value. It
  compares contents, not dates, because a git clone resets the dates.
  The line for a new `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_12_10`.

## pbn 2026.12.25

- A [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) style
  gained the optional field `decimal.mark`, the decimal point of each
  number that
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) prints. A
  style without it prints `.` as before. The Lancet asks for the
  mid-line point `·`, as in `23·4`.
- The shape rule of a style proof changed to use the `decimal.mark` of
  the style as the decimal point. With `·`, `0·04` gives `N·NN` and
  keeps its number of decimals. A style without `decimal.mark` gets the
  same shapes as before.

## pbn 2026.12.24

- New `figure()` declares a figure that is drawn from the raw value of
  one block only. Give it as the new argument `figure` of `block()`. Its
  name is an output name such as `fig_2_<name>`, with at most 31
  characters.
- [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  draws each block figure after the output function, from the
  `blocks.qs2` of the scenario. It writes `<name>.pdf` and the raw value
  as the sheet `<name>` of `data_behind_figures.xlsx` in the output
  folder. It adds the sheets to the workbook of the output function when
  there is one. A project without a block figure sees no change.
- New `make_figures()` draws the block figures again on this computer
  from the blocks that `read_blocks()` returns, for example after
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md).
  In a one-file version it writes `real/output/`, and `copy_outputs()`
  copies it as before. So a figure from an air-gapped server needs no
  screenshot.
- `block()` has the argument `digits`. It rounds each double column of
  the raw value to that many significant digits before pbn saves,
  prints, exports or draws it. The default `NULL` keeps each number.
- [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and
  [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  have the argument `max_numbers`, default 1000. They print a line that
  starts with `Warning:` for each block with more numbers.
  [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  prints it before the first page, where
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  ignores it.
- New `bin_counts()` counts a numeric vector by bin, so that a figure of
  the data of each person can be a block figure.
- New rule set `house_2026_12_03`: the set `house_2026_12_02` with the
  new rule `figures_from_blocks` at `warn`. It warns on each figure file
  of an output folder that is not a block figure. `allow:` of `pbn.yml`
  lists a figure that a block value cannot draw. From this set,
  `real_folder_from_server` passes `real/output/` and
  `real/output_fake_data/` in a one-file version. The line for a new
  `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_12_03`.
- The documentation of
  [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  says that pbn does not check the numbers of a block for disclosure. A
  small count MAY leave a server; the person who exports judges
  combinations that identify a person.
- pbn now imports openxlsx.

## pbn 2026.12.23

- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  has the argument `one_file_workers`, for example
  `one_file_workers = 1L`, for a server with fewer cores or less memory
  than this computer.
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes it as `workers` of the one call
  [`pbn::run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  of its file, and the run script keeps its own `workers`. The header of
  the file says that the workers come from `one_file_workers`. It needs
  `one_file_home`, and
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  stops when the run script has not exactly one call
  [`pbn::run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md).
  The md5 of the run script leaves out a literal `one_file_workers`, as
  it leaves out the paths of the server.

## pbn 2026.12.22

- [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  prints the session information of the run after the blocks, as pages
  with the header line `pbn-session` and an md5, in the plain and in the
  hex form. It holds `pbn_version`, `r_version`, `run_date`, `version`,
  `scenario`, `source_md5` and `packages` of the manifest of the real
  results, and the platform of the server.
- [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  checks those pages and writes their text to
  `<version>_results/real/session_info.txt`. A file without them, from
  an older pbn, still imports, and writes no `session_info.txt`.
- The rule `real_folder_from_server` passes `session_info.txt` in
  `vNN_results/real/`, and the `AGENTS.md` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  names it.

## pbn 2026.12.21

- [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  has the argument `hex`. With `hex = TRUE`, it compresses the pages
  with xz and prints them as lines of lowercase hex, each with its line
  number and a checksum, after a header line with the md5 of all the
  hex. It prints about one eighth of the lines, for a server whose
  screen a person or OCR reads. It uses base R only.
- [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  reads such a file. It maps the characters that OCR reads for a digit
  to that digit, and it stops with the numbers of all the lines with a
  wrong checksum and all the missing lines. It then checks the md5,
  decompresses the pages, and checks them as before. The text pages are
  read as before.

## pbn 2026.12.20

- From `house_2026_12_02`, a prose or an author item of
  `guidelines/<x>.yml` MAY have the key `reported_in`, one string with
  its location. `make_checklists()` writes it in Reported in, with the
  status `reported`. `guidelines_valid` fails the key on a result item,
  with `not_applicable`, or under an older set.
- From `house_2026_12_02`, with `manuscript/built/vNN/resources/`,
  `make_checklists()` and `display_numbering` read only each
  `resources/<stem>.md` with a `resources/<stem>.qmd`. The other `.md`
  files there are notes, such as `DISPLAY.md`, and do not count.

## pbn 2026.12.19

- New `plot_dag()` draws a causal diagram with no estimates, and a
  legend of the kinds of box. New `plot_path_model()` draws a fitted
  path diagram with an estimate on each arrow. An optional `title`
  column puts a bold title above each estimate. Both draw rounded boxes
  and arrows from box edge to box edge.
- New `render_built("vNN")` renders each `.qmd` file of
  `manuscript/built/vNN/resources/` with Quarto. After each render of
  `<stem>.qmd`, it moves `<stem>.docx` to `manuscript/built/vNN/`, and a
  failed render stops.
- From `house_2026_12_02`, `make_checklists()` reads the `.md` files of
  `manuscript/built/vNN/resources/` when that folder exists. It then
  writes `resources/checklist_<id>.md`, and with Pandoc
  `checklist_<id>.docx` at the top, with the styles of
  `resources/reference.docx`. Without `resources/`, or under an older
  set, it does as before.
- New rule set `house_2026_12_02`: the set `house_2026_12_01` with four
  new rules and one change. A project on an older set sees no change.
  The line for a new `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_12_02`.
- New rule `built_layout` reads the top of `manuscript/built/vNN/` of
  the newest run version. It fails a file that is not a `.docx` file, a
  copy of `copy_outputs()` or the folder `resources/`, and
  `reference.docx`.
- New rule `pbn_yml_committed` warns when `pbn.yml` has a change that
  git did not commit.
- New rule `real_folder_from_server` fails a file in `vNN_results/real/`
  of a one-file version other than `export_blocks.txt` and `blocks.qs2`.
- New rule `draft_manuscript_names` fails a `.docx` file under
  `manuscript/draft/` without a name of `manual_manuscript_names`. Other
  files there, such as a `.qmd` on fake numbers, pass.
- From `house_2026_12_02`, `readme_and_changelog` also fails a
  `manuscript/manual/vNN_<INITIALS>.docx` that the section `## vNN` of
  `CHANGELOG.md` does not name, and `display_numbering` reads
  `manuscript/built/vNN/resources/*.md`.
- The `AGENTS.md` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  has a note on the layout of `manuscript/built/vNN/`.

## pbn 2026.12.18

- New
  [`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md)
  is `TRUE` while the scenario `real` runs on fake real data, also in
  the run of
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md).
  It is `FALSE` in the file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  on the server.
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  sets it before it sources the functions folder, so `_cfg.R` can read
  it.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  has the argument `packages_missing_ok`, which it gives to
  [`org::initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.html).
  The file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  never holds it, so the server needs each package. pbn now needs org
  2026.12.01 or later.
- From `house_2026_12_01`, the rule `no_local_copy_of_pbn_function`
  fails a local function `real_data_is_fake`.

## pbn 2026.12.17

- The `AGENTS.md` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  holds no rule. A line that a rule checks is gone, because
  [`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints
  that rule. The other lines moved to the sections “What a person
  decides” and “Notes”, and the line that points to
  [`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) stays
  first. The tests of pbn now fail when a rule of `check_project()` has
  no fixture that makes it fail, or none that makes it pass.

## pbn 2026.12.16

- New `panel_numbers()` draws a table of numbers as a ggplot, with an
  outline on each cell. It goes under a figure with the same x scale,
  with patchwork.
- New `copy_outputs("vNN")` copies `vNN_results/real/output/` into
  `manuscript/built/vNN/`, and deletes a stale output name there. Call
  it in `vNN_run.R` after
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
  [`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md)
  changes its version too.
- New [`rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints
  the rules of the set of `pbn.yml`: the level, what each rule needs,
  and the fix. It runs no check.
- New rule set `house_2026_12_01`: the set `house_2026_11_28` with the
  rules `agents_points_to_rules` and `built_outputs_current` at `fail`.
  A project on an older set sees no change. The line for a new `pbn.yml`
  and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_12_01`.
- New rule `built_outputs_current` fails the newest `vNN_run.R` without
  `pbn::copy_outputs("vNN")` after
  [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
  It also fails a copy in `manuscript/built/vNN/` that is missing or
  differs, and a stale output name there.
- New rule `agents_points_to_rules` fails a project whose `AGENTS.md`
  does not tell an agent to run `Rscript -e 'pbn::rules()'` before it
  writes code.
- The `AGENTS.md` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  starts with that line, and tells an agent to run
  [`pbn::verify()`](https://www.rwhite.no/pbn/reference/verify.md)
  before it changes anything. Its section on manuscripts names
  `copy_outputs()`.
- Behaviour change: in each set, a file with an output name at the top
  of `manuscript/built/vNN/`, such as `nonum_notes.md`, is not a
  manuscript or code. The rules that read a manuscript or an `.R` file
  skip it, and `make_checklists()` skips it too.

## pbn 2026.12.15

- `display_numbering` has an Extended Data series: `fig_edN_<name>`
  figures, sheets `tab_edN` and `fig_edN_<name>`, and `_external.txt`
  items. “Extended Data Fig. 4” and “Extended Data Table 1” cite this
  series, with their own order 1, 2, 3. An Extended Data caption MAY use
  “Fig.” and “\|”, as in “Extended Data Fig. 4 \|”. The FAIL details
  that list the allowed names now name the `ed` forms.

## pbn 2026.12.14

- Behaviour change:
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  takes two doubles of the results as the same when they differ by at
  most 1e-6 of the larger absolute value, or by at most
  `sqrt(.Machine$double.eps)`, about 1.5e-8. Before, the relative limit
  was also 1.5e-8. An `lme4::lmer()` fit stops at its own convergence
  tolerance, so an estimate differed by 6.3e-8 relative between the
  project and the file, and gave FAIL.
- New rule set `house_2026_11_28`: the set `house_2026_11_27` with the
  rule `results_current` at `fail`, and the key `not_applicable` of a
  checklist entry. A project on an older set sees no change. The line
  for a new `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_11_28`.
- New rule `results_current` fails each
  `vNN_results/<scenario>/results.qs2` of the newest version on the
  disk, also when git ignores it, whose `manifest$source_md5` differs
  from the md5 of the code on the disk now. The detail names the
  scenario and the first file that differs. The rule reads the manifest
  only.
- From `house_2026_11_28`, an entry of a project copy of
  `guidelines/<x>.yml` MAY have the key `not_applicable: "<reason>"`.
  `guidelines_valid` fails a value that is not one non-empty string.
  `guidelines_covered` gives no WARN for such a result item, and one
  WARN for a block that names it.
- From `house_2026_11_28`, `make_checklists()` gives an entry with the
  key `not_applicable` the status `not applicable: <reason>`, for each
  kind, and reads no block of that item. Under an older set it still
  stops on the key, now with an error that names `guidelines_valid`.

## pbn 2026.12.13

- New rule set `house_2026_11_27`: the set `house_2026_11_26` with the
  rule `display_numbering` at `fail`. A project on an older set sees no
  change. The line for a new `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_11_27`.
- New rule `display_numbering` fails an output name of the newest run
  version without `fig_N_`, `fig_sN_`, `nonum_` or `_external.txt`,
  other than `tables.xlsx` and `data_behind_figures.xlsx`. It also fails
  a bad sheet name of these two workbooks, and a figure file without a
  sheet of its data.
- `display_numbering` also checks the newest manuscript. In each series,
  the first citations MUST come in the order 1, 2, 3. Each caption needs
  a citation, and the numbered items MUST match those of the real
  output, or of the fake output without it.
- A list of citations follows the Oxford comma: “Figures 1 and 2”, or
  “Figures 1, 2, and 3”. `display_numbering` fails “Figures 1, 2 and 3”,
  and a comma after one item ends the citation, so “Figures 1 and 2, 25
  and 30 persons” cites two figures.
- `docx_lines()`, which `make_checklists()` and `display_numbering` use,
  no longer reads the text of a tracked deletion `<w:del>` or of moved
  text `<w:moveFrom>` of a `.docx` file. Before, such text in `<w:t>`
  counted.
- The output function of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  writes `nonum_risk_difference.csv`, so that a new project passes
  `display_numbering`.
- Behaviour change: the rules of `check_project()` that read the code or
  the results of a version read only the newest version, in every rule
  set. `?check_project` names the 17 rules, and `unknown_path` reads
  only the `vNN_results/` of the newest version. A frozen version cannot
  change, so its files no longer fail them. An `.R` file outside the
  version items, such as `adhoc/x.R`, is still read. The PASS lines of
  these rules name the newest version.

## pbn 2026.12.12

- Fix:
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  takes two doubles of the results as the same when they differ by at
  most `sqrt(.Machine$double.eps)` of the larger absolute value, the
  default tolerance of
  [`all.equal()`](https://rdrr.io/r/base/all.equal.html). Before, it
  compared them exactly, so an estimate that differed in the tenth
  significant digit between two R sessions gave FAIL. Every other value
  MUST still be identical, such as an integer, a string, a `Date`, a
  `POSIXct` or an attribute.
- Fix: the cache key of the data holds each element of `CFG` that the
  data code reads as `CFG$x` or `CFG[["x"]]`, beside `CFG$data`. The
  data code is `fn` or each step, and each function of the functions
  folder that it calls. Before, a change of such an element, for example
  `CFG$ncc$id`, left the old data in use without a warning. When the
  data code uses `CFG` in another way, such as `cfg = CFG`, each element
  of `CFG` is in the key. Otherwise, an element that only an analysis
  reads still leaves the cache in use. The cache line names a changed
  element, for example “CFG\$ncc changed”. `fake_md5` holds code only,
  as before.
- [`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md)
  adds `<to>_functions/<path>` to each list under `allow:` of `pbn.yml`
  that has `<from>_functions/<path>`, and prints each entry it adds.
  Before, the new version failed `check_project()` until a person added
  the entries by hand. It keeps each comment, and stops on a form it
  cannot edit, such as a flow list on more than one line.
- Behaviour change: after the assertions pass,
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  calls each block of `blocks` on simulation 1 of each scenario and
  writes the values to `<version>_results/<scenario>/blocks.qs2`. A
  block that fails stops the run with an error that names the block and
  the scenario, so
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) gives
  FAIL. Before, a failed block passed a full run, and only
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  found it.
- New rule set `house_2026_11_25`: the set `house_2026_11_20` with three
  new rules at `fail`. A figure has no title, no subtitle and no
  caption, because its legend belongs in the manuscript. A project on an
  older set sees no change.
- New rule `no_plot_title` fails `ggtitle()`, the argument `title` of
  `labs()` and of `plot_annotation()`, and an assignment to
  `<x>$labels$title`, in each `.R` file that `no_absolute_paths` reads.
  The value `NULL` passes, and so do the other arguments, such as `x`,
  `tag` and `tag_levels`, and a theme element such as `plot.title`.
- New rule `no_plot_subtitle` fails the argument `subtitle` of
  `ggtitle()`, `labs()` and `plot_annotation()`, and an assignment to
  `<x>$labels$subtitle`.
- New rule `no_plot_caption` fails the argument `caption` of `labs()`
  and `plot_annotation()`, and an assignment to `<x>$labels$caption`.
- New rule set `house_2026_11_26`: the set `house_2026_11_25` with the
  rules `guidelines_valid` at `fail` and `guidelines_covered` at `warn`,
  and the folder `guidelines/` in the house layout. A project on an
  older set sees no change. The line for a new `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_11_26`.
- `house_2026_11_26` also has the rules `manual_has_supplement` and
  `manual_si_has_main` at `fail`. A main file
  `manuscript/manual/vNN_<INITIALS>.docx` needs an `_si` file of any
  initials with a version at or below NN. Each `_si` file needs the main
  file of the same version and the same initials. A project without a
  supplement sets `rules: manual_has_supplement: off`.
- New rule `guidelines_valid` fails each file `guidelines/<x>.yml` that
  breaks the checklist schema of the methods repository, also a file
  that does not parse. `?check_project` lists the schema. A project copy
  MAY set `design: cohort` to keep the entries of that design.
- New rule `guidelines_covered` warns about each result item of
  `guidelines/*.yml` that no `block()` names, and about each item of a
  block that no checklist has. It reads the literal `items` of the
  newest `vNN_functions/blocks.R` without running code.
- New `make_checklists(version, manuscript)` writes
  `manuscript/built/<version>/checklist_<id>.md` for each checklist. A
  result item is `numbers found` only when the `.md` or `.docx`
  manuscript holds each formatted string of its blocks. A reader still
  confirms each item.
- New `block(fn, format, items)` declares one block that returns numbers
  and names its formatter and its checklist items. The set
  `house_2026_11_26` needs it for each block. An older set keeps plain
  functions as before.
- pbn has five house formatters: `ci`, `p`, `effect`, `n_pct` and
  `mean_sd`. A function of `<version>_functions/formatters.R` wins over
  a house formatter of the same name.
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and
  [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  print the formatted value.
- New `txt(name, row, col, version)` returns one formatted string from
  the real `blocks.qs2`, for the manuscript. New `update_blocks()`
  writes `blocks.qs2` again from the saved results, without a run.
- New
  [`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  prints the raw value of each block on the server as
  [`dput()`](https://rdrr.io/r/base/dput.html) text, in pages of at most
  35 lines. Each header line holds an md5 of the text of its page. On
  fake real data, each header line ends with the token `fake`. New
  [`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
  reads the captured pages into `vNN_results/real/blocks.qs2`, with the
  attribute `pbn_fake = TRUE` for fake pages. It stops on a page whose
  md5 differs, on a missing page, on a page twice with other text, and
  on mixed tokens.
- New `read_blocks(version)` returns `vNN_results/real/blocks.qs2`.
  Without it, it returns the `blocks.qs2` of the scenario `real` of this
  computer with a warning that the numbers are fake. In a one-file
  project that file is in `fake/`. Behaviour change: `txt()` and
  `make_checklists()` read the blocks in the same way, so a one-file
  project gets the imported numbers of `real/`.
- A document that knitr renders and that reads fake values with
  `read_blocks()`, `txt()` or `make_checklists()` starts with the line
  **FAKE DATA**.
- New rule `built_reads_source` in `house_2026_11_26`, at `fail`. In a
  one-file version, a file in `manuscript/built/vNN/` fails without a
  `read_blocks()` or `txt()` call, and on a
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  call. It also fails while `vNN_results/real/blocks.qs2` is missing or
  has `pbn_fake = TRUE`. In another version, it fails on a
  `read_blocks()` call. `built_reads_own_version` also reads each
  `read_blocks()` call.
- Each page of
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  has the line `<version>, run <run date>` under the page line, so a
  screenshot shows its version and its run date. A page with a line
  wider than 270 characters ends with a warning that names the block and
  the width of the widest line.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
  `update_blocks()`,
  [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md),
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and `txt()` stop on a raw value of a `block()` with a formatted number
  in a label cell. Examples are `0.80` and `n = 3`. A comparison in a
  label, such as `Education < 16 years`, passes. The error names the
  block, the column and the cell. `blocks.qs2` holds the raw values.
- For `house_2026_11_26`,
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  leaves `formatters.R` out of `manifest$source_md5` under the
  conditions of `blocks.R`. The rule `blocks_list` fails a plain
  function and a `block()` whose format or items are not literal. It
  also fails a use of the names of `formatters.R` outside `blocks.R`.
- For `house_2026_11_26`, `built_reads_own_version` and
  `manuscript_reads_real` also read each `txt()` call of a manuscript.
- Fix:
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  stops when it cannot create the output folder that it emptied. Before,
  it ignored a failed
  [`dir.create()`](https://rdrr.io/r/base/files2.html), and the output
  function then wrote into a folder that was not there. It tries 8
  times, with pauses that double from 0.5 seconds to 8, about 30 seconds
  in all, because a network drive of Windows keeps a folder that was
  just deleted “pending delete” while another program holds it: on TSD,
  [`dir.create()`](https://rdrr.io/r/base/files2.html) said “already
  exists” and the folder was gone a moment later. A folder counts as
  created only when pbn can write a file into it. The error names the
  folder and what R said.
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
  the run log and
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  create their folders in the same way.
- Behaviour change: in a one-file project, whose run script gives
  `one_file_home`, the scenario `real` of this computer is in
  `<version>_results/fake/`. `real/` then holds only the real results of
  the server.
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md),
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
  the blocks,
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  and [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) use
  `fake/` there, and its manifest gets `fake_real_data = TRUE`. A
  project that is not one-file keeps `real/`.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  stops on `one_file_home` together with `fake_real_data = TRUE`, and
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
  refuses a scenario named `fake`.
- `manuscript/draft/vNN_<INITIALS>.docx` and `vNN_<INITIALS>_si.docx`
  hold the drafts of an agent, outside the version counter.
  `lower_case_names` passes their initials, as in `manuscript/manual/`.
- Behaviour change:
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  drops a final `/` or `\` of `home` and of each path of `folders`,
  `one_file_home` and `one_file_folders`. So pbn builds no path with
  `//`, such as `N:/project//v05_results`. A root such as `N:/` or `/`
  stays as it is. A file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  with a final `/` in a path of the server is then older than the run
  script for
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md).
  Run
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  again.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  refuses real results whose `manifest$failed_fake_checks` names a fake
  scenario with a failed assertion. It names the scenario and its
  `check.csv`, and runs nothing. The comparison then leaves
  `failed_fake_checks` out. Before, a project without blocks got the
  FAIL of a manifest difference only.
- Behaviour change: a project formatter sees `CFG` and the functions of
  the functions folder in
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md),
  `txt()` and `make_checklists()`, as in the file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).
  Before, only that file gave it more than the base environment. Without
  a session, `txt()` evaluates the top-level assignments of the
  functions folder and runs no other top-level call.
- Fix:
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and
  [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  read `formatters.R` only when a block is a `pbn::block()`. Before, a
  project on an older set with plain blocks stopped when its
  `formatters.R` held other top-level code.
- Fix: in a project that is not one-file, a run with
  `fake_real_data = TRUE` gives `real/blocks.qs2` the attribute
  `pbn_fake = TRUE`, also through `update_blocks()`. So `read_blocks()`
  and `txt()` treat its values as fake, and a rendered document gets the
  line **FAKE DATA**.

## pbn 2026.12.11

- A manual manuscript MAY have a suffix of one word of lower-case
  letters and digits, for a second file of the same version:
  `manuscript/manual/v02_AB_si.docx` beside `v02_AB.docx`. It counts as
  the version `v02` for `readme_and_changelog` and `manual_not_ahead`.

## pbn 2026.12.10

- `pbn.yml` takes a new key, `ignore`: a list of folders at the top
  level, such as `ignore: [archive/]`, that no rule reads. Their files
  give no finding and no WARN. The locked rules `results_contract`,
  `gitexclude_not_tracked` and `fake_data_names` still read them. An
  entry MUST be one folder at the top level that the house layout does
  not name. The first line of `check_project()` counts the ignored
  folders.

## pbn 2026.12.9

- pbn installs the Table 1 style `ijoa_brief_report_2026_11_21`. It
  comes from methods `observational/ijoa-brief-report/v004`, commit
  1051a10. Three published IJOA Table 1s prove it, with 61 listed format
  exceptions. pbn never edits it.

## pbn 2026.12.8

- A style needs `cont.mean_digits` only when `cont.template` holds
  `{mean}`, `cont.sd_digits` only when it holds `{sd}`, and
  `missing.template` only when `missing.show` is `if_any` or `always`.
- The proof of a style accepts a decision of a named person as a source,
  in the form `decision: <Name>, <YYYY-MM-DD>: <reason>`.
  `exceptions.yml` gains the rule `author_decision`, whose source MUST
  be a decision. A field or an exception whose source says “editorial”
  fails.

## pbn 2026.12.7

- Behaviour change: the proof of a style compares each value cell by its
  shape, the string with each number masked. Labels stay exact. An
  exception lists only a cell whose two shapes differ, as
  [`?table1`](https://www.rwhite.no/pbn/reference/table1.md), section
  Styles, says.

## pbn 2026.12.6

- A style needs `missing.row_pct_digits` only when
  `missing.row_template` holds [pct](https://itsleeds.github.io/pct/).
  The template `"{missing}"` gives a Missing row with the count only,
  because the level percentages and the test use the non-missing rows.

## pbn 2026.12.5

- [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) no longer
  stops when Fisher’s exact test needs more than the default workspace.
  It tries again with a workspace of `2e7`. When that also fails, `p` is
  `NA`, `test` is `"fisher_failed"`, and a warning names the variable.

## pbn 2026.12.4

- Behaviour change: pbn withdraws the style
  `ijoa_brief_report_2026_11_20`, because no real published table proves
  it. [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) stops
  on its name with the version and the reason,
  [`table1_styles()`](https://www.rwhite.no/pbn/reference/table1_styles.md)
  does not list it, and pbn installs no style.
- Each installed style MUST have the folder `inst/table1/<name>/` of the
  real Table 1s that it reproduces from fake data. A test of pbn
  compares every printed cell, and each cell that differs MUST be a
  listed exception with a rule.
  [`?table1`](https://www.rwhite.no/pbn/reference/table1.md), section
  Styles, gives the files.
- That test also fails a field whose `source` says “editorial”, or cites
  neither a reference table nor a guideline page.
- Behaviour change: the output of
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) gets the
  column `label` after the old ones, and each old column and row keeps
  its values. `vars` can have the columns `label` and `section`.
- With a style and the column `section`, the output gets a section row
  for each group before the first variable of each section. The new
  optional style fields `cat.level_prefix` and `missing.row_label` give
  the labels of a level row and a Missing row.

## pbn 2026.12.3

- New type `"cat"` of
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md): one row
  per level and group, with the new column `level`. Its `pct` divides by
  the non-missing count, and its P comes from the chi-square or Fisher
  test over the levels.
- Behaviour change: the output of
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) gets the
  columns `level`, `median`, `q1` and `q3` after the old ones. A
  `"cont"` row holds the median and quartiles,
  [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html) with
  `type = 7`. Each old column keeps its values.
- New optional fields of a style: `cont.median_digits` for `{median}`,
  `{q1}` and `{q3}`, the section `cat`, and a Missing row through
  `missing.show` `row_if_any` or `row_always`. A styled output gets the
  column `row`. A style file of pbn 2026.12.2 stays valid.

## pbn 2026.12.2

- New style `ijoa_brief_report_2026_11_20` of
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md), for a
  Brief Report in the International Journal of Obstetric Anesthesia. It
  is the file `TABLE1.yml` of the methods guide
  `observational/ijoa-brief-report/v003`, which cites the IJOA Guide for
  Authors saved on 2026-11-20. pbn never edits it.

## pbn 2026.12.1

- New argument `style` of
  [`table1()`](https://www.rwhite.no/pbn/reference/table1.md). With a
  style, [`table1()`](https://www.rwhite.no/pbn/reference/table1.md)
  adds the columns `value_pretty` and `p_pretty` and the attribute
  `footnotes`. With `style = NULL`, the output is the same as in pbn
  2026.11.30.
- New
  [`table1_styles()`](https://www.rwhite.no/pbn/reference/table1_styles.md)
  gives the names of the installed styles. pbn 2026.12.1 installs no
  style. [`?table1`](https://www.rwhite.no/pbn/reference/table1.md)
  describes a style file, and the article Table 1 styles shows each
  installed style.
- In `house_2026_11_20`, `no_local_copy_of_pbn_function` knows the
  export `table1_styles`.

## pbn 2026.11.30

- New rule set `house_2026_11_20`: the set `house_2026_11_19` with three
  new rules at `fail`, for one version counter of the run scripts and
  the manuscripts. A project on `house_2026_11_17` or `house_2026_11_19`
  sees no change. The line for a new `pbn.yml` and
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  now name `house_2026_11_20`.
- New rule `built_reads_own_version` fails a
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  call in `manuscript/built/vNN/` that does not read the version
  `"vNN"`.
- New rule `built_has_run` fails a folder `manuscript/built/vNN/`
  without `vNN_run.R`.
- New rule `manual_not_ahead` fails a manual manuscript
  `vNN_<INITIALS>.docx` at or above the newest run version. Its message
  names the call `pbn::new_version("vMM", to = "vPP")` that starts the
  next run version.
- In `house_2026_11_20`, `readme_and_changelog` also needs a section
  `## vNN` in `CHANGELOG.md` for each manual manuscript.
- The template `AGENTS.md` gets the section Manuscripts, and the
  `README.md` of
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  states the one version counter.

## pbn 2026.11.29

- Fix: a .R file with CR LF line ends no longer counts as changed in
  [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
  and the rule `frozen_versions_unchanged` of `house_2026_11_19`, which
  pbn 2026.11.26 released. pbn hashes a .R file with each CR LF as LF,
  and each other file as its bytes.
- Behaviour change: `fake_md5` also holds the code of each function of
  the functions folder that the data code calls, as the cache key does.
  Data code that calls no such function keeps its `fake_md5`.
- Each record of the loaded packages of a cache key now holds the
  packages that qs2 loads, such as Rcpp. Before, only the records after
  the first save of the cache in an R session held them.
- The run log, the progress line of a failed analysis, the error of
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  on failed assertions and the error of
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md) on a
  missing setting write each scenario name as code, for example “the
  scenario `real`”. The error of
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  says “scenario” for one scenario.
- The fix of `frozen_versions_unchanged` says to run
  [`pbn::freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
  again “to record the change as intended”. The message of
  [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
  says “now records these changes as intended:”.

## pbn 2026.11.28

- New
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  writes a new project at version v01 that passes `check_project()`. It
  stops, and writes nothing, when one of its files exists. Its run
  script runs the fake scenarios only, so `verify("v01")` gives a PASS
  on the fake scenarios before code reads the real data. It stops before
  it writes anything when the package cohort is not installed.
- New
  [`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md)
  freezes the newest version and copies its run script and its functions
  folder to a new version. It changes the version of the call
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
  and adds the section of the version to `CHANGELOG.md`. It stops in the
  cases that
  [`?new_version`](https://www.rwhite.no/pbn/reference/new_version.md)
  lists.
- [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  and
  [`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md)
  remove each file and folder that they created when they stop part way,
  so a second call can start again.
- Behaviour change: after a run without real results, the verdict line
  of a PASS of
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) names the
  fake scenarios only. The verdict and the exit status stay the same.
- [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) writes
  “The run wrote no check of a fake scenario.” for a run without
  `check.csv`.
- New template `inst/templates/AGENTS.md`.
  [`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
  copies it into the project.
- The set `house_2026_11_19` gets three new rules:
  `readme_and_changelog` (fail), `changelog_with_code` (warn) and
  `comment_share` (warn, `limit` 0.25). pbn 2026.11.26 released this
  set, and no project used it yet. The maintainer approved the change. A
  project on `house_2026_11_17` sees no change.
- In `house_2026_11_19`, `no_local_copy_of_pbn_function` knows the
  exports `create_project` and `new_version`.

## pbn 2026.11.27

- Behaviour change:
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) fails
  an analysis that changes values of the shared data in place, for
  example `data$d[1, x := 0]`. The error names each changed column.
  Before, each later analysis in the same R session got the changed
  data.
- The cache key of `add_data(cache = TRUE)` holds the code of each
  function of `vNN_functions/` that the data code calls, also through
  other functions. A changed helper in another file now computes the
  data again, and the cache line names it.
- `rlang` moves into Imports, because the check of the shared data uses
  [`rlang::hash()`](https://rlang.r-lib.org/reference/hash.html).

## pbn 2026.11.26

- New rule set `house_2026_11_19`: the set `house_2026_11_17` with three
  new rules. A project on `house_2026_11_17` sees no change. The line
  for a new `pbn.yml` now names `house_2026_11_19`.
- New
  [`freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
  writes `vNN_frozen.md5`, the md5 of `vNN_run.R` and of each file under
  `vNN_functions/`. The new rule `frozen_versions_unchanged` fails when
  such a file changes, comes or goes, and when a version older than the
  newest has no `vNN_frozen.md5`.
- New rule `no_cross_version_reads` fails a string of a run script or a
  functions folder that names another version, such as `"v01_results"`
  in `v02_functions/`, or that names the folder `adhoc/`.
- New rule `no_escape_hatches` warns on
  [`suppressWarnings()`](https://rdrr.io/r/base/warning.html),
  [`suppressMessages()`](https://rdrr.io/r/base/message.html),
  [`try()`](https://rdrr.io/r/base/try.html),
  [`tryCatch()`](https://rdrr.io/r/base/conditions.html) and
  [`withCallingHandlers()`](https://rdrr.io/r/base/conditions.html) in a
  run script or a functions folder.
- New [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) runs
  `vNN_run.R` in a new R session, checks the project, and prints the
  exit status, the failed assertions and each FAIL and WARN. Its verdict
  is FAIL also for a failed assertion when `scenario_checks` is off, and
  for a run that wrote no `check.csv`. It reads only the `check.csv`
  files of this run.
- In `house_2026_11_19`, `unknown_path` names `vNN_frozen.md5`, and
  `no_local_copy_of_pbn_function` knows the exports `freeze_version` and
  `verify`.
- A `pbn.yml` that names a rule that its set does not have stops, and
  the message names the oldest set with the rule.
- `callr` moves from Suggests to Imports, because
  [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) uses it.

## pbn 2026.11.25

- Behaviour change:
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  for `"real"` now stops when a fake scenario of the same run has a
  failed assertion. The fake and the real results come from the same
  code, so a failed fake check can show a fault in the real results.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  writes each fake scenario with a failed assertion to the new
  `manifest$failed_fake_checks` of the real results. It writes the fake
  scenarios first. Real results of pbn 2026.11.24 or older have no such
  element, and read as before.
- [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and
  [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  stop on such real results too.
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  then skips `"real"` and prints one line.
- The rule `manifest_data` of `check_results()` checks
  `failed_fake_checks` of `"real"`. It needs it when
  `manifest$pbn_version` is 2026.11.25 or newer.
- Each WARN and FAIL of `check_project()` ends with `Fix:` and the
  change that removes it. The rules, their levels, each status and the
  columns of the value stay the same.

## pbn 2026.11.24

- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  now applies the rule `loc_per_file` as `check_project()` does, also
  the section `allow` of `pbn.yml`. Before, a file under
  `allow: loc_per_file:` stopped the start of the project.

## pbn 2026.11.23

The run script is now one `plnr` plan over every scenario and
simulation. pbn no longer starts the run script in a new R session for
each scenario. To move a project, change these items:

| Removed | Use instead |
|----|----|
| `p <- pbn::initialize_project(...)`, with `p$scenario`, `p$sim`, `p$data_raw` and `p$settings` | `pbn::initialize_project(...)` sets the paths only. A data function reads `pbn::folder("main")`, and each argset holds `scenario`, `sim` and the settings. |
| `use_scenario()` and its commented lines in `vNN_run.R` | `pbn::get_argset(p, "<scenario>", <sim>, "<name>", <i>)` and `pbn::get_data(p, "<scenario>", <sim>)` inside `if (plnr::is_run_directly())`. |
| `run_scenarios()`, `run_scenarios.R`, `workers` and `resume` | `pbn::scenarios(CFG)`, or `pbn::scenarios(CFG, only = "null")`, and `pbn::run_plan(p, workers = 2)`. A run always runs every chosen scenario. |
| `fake_<scenario>(dir)` and the folder `data/` of a fake run | One data function `get_data(scenario, sim)` for every scenario, added with [`pbn::add_data()`](https://www.rwhite.no/pbn/reference/add_data.md). |
| The command-line arguments `scenario=` and `sim=` | `pbn::scenarios(CFG, only = ...)` in the run script. |
| `save_results(..., d = d)` | `pbn::save_results(r, p, scenarios)`. Each element is an analysis kind of [`pbn::add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md). |
| `end_if_fake_scenario()` | `pbn::end_unless_real(scenarios)`. |
| `run.log` and `run.ok` | Nothing. [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) prints each failed analysis with its full error. |

- New [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md),
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md),
  [`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md),
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) and
  `end_unless_real()`.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  sets no seed and reads no command line. It creates no folder, and it
  stops when `vNN_functions/` is missing. A folder of the project MAY be
  absent: only
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  for `"real"` then stops.
- A data function MUST take `scenario` and `sim` without a default, or
  neither.
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md) stops
  on a default for either and on `sim` without `scenario`, and it sets
  the seed to `sim` before each call.
- Each analysis gets its own seed in `argset$seed`, from its kind, its
  counter and `sim`, and never `sim` itself for sims 1 to 9999. To step
  through an analysis by hand, run `set.seed(argset$seed)`.
- With more workers,
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) gives
  the same results when a function reads only its arguments, the
  functions folder, the attached packages and the seed. R options are
  not copied to the workers.
- `add_analyses(control = TRUE)` adds an analysis for the fake scenarios
  only. The real results never hold it.
- `run_plan(workers > 1)` needs doParallel and foreach, which are now in
  Suggests. It copies the objects of the sourced environment and the
  paths of
  [`org::project`](https://www.rwhite.no/org/reference/project.html) to
  each worker, and attaches the attached packages there.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) fails
  an analysis that adds, removes, renames or replaces a column of the
  shared data. It does not find a change of values in place. When it
  stops, the results files of an earlier run stay.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  stops on a value of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) from
  another plan, and on `scenarios` with other settings than the argsets.
- [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  stops on results whose `check.csv` holds an assertion that did not
  pass, holds no assertion, or has no column `pass`. The error says how
  to read them with
  [`qs2::qs_read()`](https://rdrr.io/pkg/qs2/man/qs_read.html).
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  marks new results “not checked yet” in `check.csv` until their
  `expect_` function has run. It writes each `check.csv` to a temporary
  file and renames it.
- `scenario_checks` fails a `check.csv` with no assertion.
- The manifest gains `analyses`, the analysis kinds with `control`.
  `n_rows_data` is a named vector with one count for each data element.
  `fake_md5` is the md5 of the code of the data functions of
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md). The
  manifest no longer holds `data_raw`.
- `no_row_per_person` checks each count of `n_rows_data` of 2 or more. A
  results file with one count works as before.
- `check_project()` no longer has the rules `no_active_use_scenario` and
  `use_scenario_lines`, and it no longer starts an R session.
  `unknown_path` no longer knows `run_scenarios.R`.
- pbn imports `plnr` (\>= 2026.11.17) again. `callr` moves to Suggests.
- A data function MAY return a
  [`cohort::CohortPipeline`](https://www.rwhite.no/cohort/reference/CohortPipeline.html).
  The analyses get its data.table after the exclusions, and
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  writes its exclusion table to the element `exclusions`, with a column
  `data`. `cohort` is in Suggests.
- New argument `cache` of
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md). With
  `TRUE`,
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) keeps
  the data of each scenario and simulation in `vNN_cache_gitexclude/`,
  and reads it again while the cache key is the same. It prints one line
  for each scenario and simulation, with the reason of each new
  computation.
- In a git repository,
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) with a
  cache and
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  with `gitexclude` stop until git ignores the files they write.
- `save_results(gitexclude = )` writes the kinds that it names to
  `results_gitexclude.qs2`, and deletes an old one when it names none.
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  reads both files, and gives one warning when the second is missing.
- The manifest gains `data_cache`, and `manifest$analyses` gains the
  column `file`.
- [`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
  stops on the kind name `exclusions`. The rule `exclusions_table`
  allows the column `data`.
- New
  [`cohort_data()`](https://www.rwhite.no/pbn/reference/cohort_data.md)
  and
  [`keep_exclusions()`](https://www.rwhite.no/pbn/reference/cohort_data.md),
  for a step after the cohort such as `data_cohort() |> data_impute()`.
  Its value MAY be any R object. For a list of data.frames with one
  number of rows, `n_rows_data` is the rows of one of them.
- The manifest gains `n_rows_before_exclusions`, the rows given to the
  cohort. `no_row_per_person` checks it too.
- `p$get_data()` and `p$run_one()` by hand use the cache. The cache line
  gives the date and the time.
- The cache key holds the md5 of the raw data at the time of the use,
  and [`RNGkind()`](https://rdrr.io/r/base/Random.html). A use stops
  when a `data_*.R` file changed after
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  The key file records the versions of the loaded packages, and a new
  version computes the data again.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  computes the md5 of a changed raw data file again, and
  `manifest$data_md5` names the data that the run read.
- The manifest gains `n_rows_after_exclusions`, which
  `no_row_per_person` checks too.
- `element_names` passes a `results.qs2` with `manifest` only when the
  manifest puts kinds in `results_gitexclude.qs2`.
- New `check_project()` rule `gitexclude_not_tracked`.
  `results_contract` also checks each `results_gitexclude.qs2`, and
  `unknown_path` knows `vNN_cache_gitexclude/`.
- New
  [`expect_recovers()`](https://www.rwhite.no/pbn/reference/expect_recovers.md)
  checks the bias, the standard error and the coverage of an estimate
  over the simulations of a fake scenario. Each limit is 3.89 Monte
  Carlo standard errors, and each row shows the smallest error that it
  finds with a probability of 80%.
- New
  [`expect_biased()`](https://www.rwhite.no/pbn/reference/expect_biased.md),
  for a control analysis that MUST be biased. Both functions fail an
  assertion below 100 simulations, or 288 for the coverage of a 95%
  interval, and above 5% missing values. They also fail an `se` of 0 or
  less, a `lower` above its `upper`, and estimates that are all equal.
- New
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  calls the output function of the project for `"real"` and for each
  fake scenario with `output = TRUE`. The fake output goes to
  `<scenario>/output_fake_data/` with the name prefix `fake_data_`, and
  pbn empties each folder first. It stops when the call for a fake
  scenario changes a file outside its folder. It deletes the output of a
  scenario whose checks failed.
- New `stamp_fake()`, which puts the label “FAKE DATA” on a ggplot of a
  fake scenario. ggplot2 is in Suggests, and grid in Imports.
- `CFG$scenarios` MAY have the column `output`, `TRUE` or `FALSE`, and
  `FALSE` for `"real"`. It is not a setting. Before, a column `output`
  was a setting of any atomic type.
- New `check_project()` rule `fake_data_names`.
- The article Get started has the scenarios `null` and `confounded`,
  with 140 simulations each and recovery checks, and an output part with
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
- [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md) takes
  the data as the steps `raw`, `clean`, `cohort` and `after_cohort`, or
  as one function `fn`. The data fails when `clean` changes the number
  of rows, or when the cohort does not start with every row. Each
  exclusion thus goes through the cohort, which counts it.
- pbn puts the exclusion table of the cohort on the value of
  `after_cohort`, so the step needs no
  [`keep_exclusions()`](https://www.rwhite.no/pbn/reference/cohort_data.md).
  [`keep_exclusions()`](https://www.rwhite.no/pbn/reference/cohort_data.md)
  is for a data function `fn`.
- With the steps, the cache key and `fake_md5` hold each step, and the
  cache line names a changed step. The article Get started uses the
  steps.
- The error of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) also
  names the first failed analysis and holds its error. pbn cuts it so
  that the whole error stays below 900 bytes. A knitr build keeps this
  error and loses the output of
  [`cat()`](https://rdrr.io/r/base/cat.html).
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) with
  workers starts each worker with the library paths of this R session,
  through `R_LIBS`. Before, a worker did not find a library that the
  session added with
  [`.libPaths()`](https://rdrr.io/r/base/libPaths.html), for example
  that of `R CMD build` on Windows.
- git gets the stacked `<scenario>/results.qs2` only.
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  writes the results of each simulation to
  `<scenario>/sims_gitexclude/sim_<kkkk>.qs2`, and in a git repository
  it stops until git ignores that folder.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  deletes the folders `sim_<kkkk>/` of the old layout of a scenario, and
  prints one line.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  empties the folder `sims_gitexclude/` of a scenario before it writes
  it, and deletes it for a scenario with 1 simulation. It prints one
  line when it deleted a file. Before, a stale simulation stayed, and
  `read_results(sim = )` read it.
- In a git repository,
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  checks each file that it writes into `sims_gitexclude/`, with one call
  of git, and names the first 3 that git does not ignore.
- `read_results(sim = k)` reads `sims_gitexclude/sim_<kkkk>.qs2`.
  Without that file, for example in a clone, it stops and says to run
  the scenario.
- `results_contract` checks each file of `sims_gitexclude/` on the disk,
  and needs none in a clone.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  prints each failed assertion with
  [`cat()`](https://rdrr.io/r/base/cat.html). Its error gives the count,
  the scenarios and the path of `check.csv`, because R cut the list at
  1000 bytes.
- `no_row_per_person` checks stacked results for each simulation, with
  the new `manifest$n_rows_by_sim`. Before, it checked nothing on
  stacked results.
- New argument `label` of
  [`expect_recovers()`](https://www.rwhite.no/pbn/reference/expect_recovers.md)
  and
  [`expect_biased()`](https://www.rwhite.no/pbn/reference/expect_biased.md).
  The text of the bias and coverage assertions names the truth, for
  example “bias of estimate against 0.673”.
- A kind whose analyses each return a list of data.frames with the same
  names is a named list of row-bound data.frames, for example
  `results$sem$estimates`. This changes the shape of such a kind in
  results that this unreleased version wrote, where it was
  `results$sem$sem__1` and so on.
- `manifest$packages` also names the packages that the workers loaded,
  for example the package of a model.
- New `get_data(p, scenario, sim)` and
  `get_argset(p, scenario, sim, name, i)` give the data and the argset
  of one analysis without its name. An example is
  `pbn::get_data(p, "real")$d`. `no_local_copy_of_pbn_function` allows a
  project function `get_data`.
- New argument `coverage` of
  [`expect_recovers()`](https://www.rwhite.no/pbn/reference/expect_recovers.md).
  With `FALSE`, it makes no coverage assertion, needs no `lower` and
  `upper`, and needs 100 simulations.
- `read_results(sim = 1)` reads the `results.qs2` of a scenario with 1
  simulation.
- On Windows, in a git repository,
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) and
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  stopped even when `.gitignore` held `*gitexclude*`. pbn now gives
  `git check-ignore` its paths with LF line ends, because git reads the
  CR of CR LF as part of a path.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  writes the run log `vNN_results/run.md`. It holds the result, the
  failures first, the scenarios, the data, the exclusions, the
  assertions, the files and the timings. It also writes it when it stops
  on a failed assertion or a failed rule of `check_results()`.
- Only the sections When and Timings of the run log change in every run.
  So the log goes to git, and `git diff` shows the real changes of a
  run.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  measures each data step and each analysis where it runs, also on a
  worker. The timings go to the run log, and not to the value of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md), a
  results file or a cache key.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) writes
  the run log with the failed analyses when it stops on them after
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  At its start, it replaces the run log with one that says the run has
  not finished.
- The run log never holds the text of an error. It numbers each error,
  and `vNN_results/run_errors_gitexclude.md` holds the text when git
  ignores that file.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  writes the run log as failed when it stops in the checks of its
  arguments.
- [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  adds its files and its seconds to the run log of
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  in the same R session.
- New `render_run()` renders the run log to `run.pdf` with Quarto and
  its Typst format, without LaTeX. A run never calls it. It writes the
  PDF to a temporary file and renames it.
- `unknown_path` reads the files directly in `vNN_results/`, and knows
  `run.md`, `run.pdf` and `run_errors_gitexclude.md` there.
- `get_data(p, scenario, sim)` works directly after
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md). It
  takes the scenarios of the last
  [`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
  before
  [`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md), which
  the plan keeps.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  and
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  stop when a file that they delete stays, for example because another
  program holds it open on Windows. The error names the file.
- [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  compares the new names of the files of a fake scenario in lower case,
  as Windows and macOS do.
- pbn passes R CMD check on Windows (R-hub, R-devel).
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) with
  workers now runs the analyses through doFuture, and no longer through
  doParallel. The future plan is
  [`future::cluster`](https://future.futureverse.org/reference/cluster.html),
  on the PSOCK cluster that pbn makes. doParallel does not relay the
  progress of a worker to this R session, and a future does. future and
  doFuture replace doParallel in Suggests.
- A future empties the global environment of its worker. So with
  workers, each batch of analyses takes the objects of the functions
  folder to its worker. The output, the messages and the warnings of a
  worker now reach this R session. A worker has no option `mc.cores`, as
  before.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) shows
  one line for each scenario, drawn again in place in a console. A log
  gets no line in the first 60 seconds. Then it gets one when a scenario
  finishes, and at most one every 60 seconds for a running scenario. It
  replaces the progress bar of plnr. pbn imports progressr.
- New `progress(done, total, label)` shows the progress of a long
  analysis on the line of its scenario. It does nothing outside
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) and in
  a forked child process.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) fails
  an analysis that changes an object of the functions folder. An example
  is the index that a data.table subset `CFG$table[x == 1]` adds in
  place.
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  records these objects.
- The rule `no_local_copy_of_pbn_function` also fails a function
  `progress` of a project.
- [`progress()`](https://www.rwhite.no/pbn/reference/progress.md) checks
  its arguments at each call, also within 0.5 seconds of a call that it
  showed.
- An error outside an analysis, for example of a worker that stops, no
  longer ends
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) with a
  raw error of future.
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) writes
  the run log with the error, sets the backend back, and stops with one
  message.
- An analysis fails when it leaves a new object in the global
  environment. A data function fails when it changes an object of the
  functions folder.
- The data functions and the analyses set the kind of random number
  generator of the run before each seed. An analysis that calls
  [`RNGkind()`](https://rdrr.io/r/base/Random.html) then changes no
  later draw.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) and
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  read the argsets of a plan in one pass. Before, the time grew with the
  square of the number of analyses.
- [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) stops
  the run at its first failed analysis, because pbn saves nothing from a
  run with a failure. No new data function or analysis starts, and the
  error and the run log give the number of analyses that did not run.
  Before, every analysis ran.
- With workers, a worker sees the stop before its next data function, or
  within 0.5 seconds before its next analysis. pbn does not stop an
  analysis that runs.
- The display counts the failed analyses of each scenario, and the time
  left comes from the analyses without a failure. A scenario whose data
  failed shows its time. The header and each line of a log give the time
  since the start of the run.
- The section Timings of the run log gives seconds on the clock only,
  and no longer sums seconds over the workers. It gives the wall seconds
  of each scenario. Each data step and analysis kind gets its calls, the
  median and the maximum of one call, and its share.
- The run log ends with the section History, one line for each run of
  this version, also for a run that did not finish. A deleted `run.md`
  starts the history again.
- The check of the objects of the functions folder names the first
  element that changed, for example `CFG$vars`, and how. The output
  function of
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  and each `expect_` function get the same check.
- The section Run gives the number of the other packages. A cohort
  without an exclusion step gets one sentence. The section Output gives
  the number of warnings of the output function. The row of dashes of a
  table is as wide as its column.
- New `check_project()` rule `cyclomatic_complexity`: a function of the
  project MUST score at most 15 in cyclocomp. pbn imports cyclocomp.
- New `check_project()` rule `no_local_assign`: an `.R` file of the
  project MUST NOT call [`local()`](https://rdrr.io/r/base/eval.html),
  [`assign()`](https://rdrr.io/r/base/assign.html),
  [`delayedAssign()`](https://rdrr.io/r/base/delayedAssign.html),
  [`assignInNamespace()`](https://rdrr.io/r/utils/getFromNamespace.html)
  or
  [`assignInMyNamespace()`](https://rdrr.io/r/utils/getFromNamespace.html),
  or use `<<-` or `->>`.
- `check_project()` reads its rules from the file `pbn.yml` in the
  project folder, and each project MUST have it. Its one line
  `extends: house_2026_11_17` names a dated house rule set, which pbn
  never changes after its release. So a new pbn does not change the
  rules of a project.
- `pbn.yml` MAY set the level of a rule to `fail`, `warn` or `off`, and
  MAY change `limit` of `loc_per_file` and `cyclomatic_complexity` and
  `forbid` of `no_local_assign`. It lists exceptions under `allow:`. It
  cannot weaken `results_contract`, `gitexclude_not_tracked` or
  `fake_data_names`.
- `check_project()` prints the rule set on its first line, OFF for a
  rule that is off, and the count of OFF on its last line.
- pbn reads no `pbn_allow.txt`, a change from the earlier builds of this
  version. `check_project()` stops on the file and prints its lines as
  the YAML of `allow:`. Paste them into `pbn.yml`, and delete
  `pbn_allow.txt`.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  stops without `pbn.yml`. It gives org the `limit` of `loc_per_file`,
  or `Inf` when the rule is `warn` or `off`. pbn imports `yaml`.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  takes `folders`, the named folders that the project reads, such as
  `c(main = "../data", lookup = "../codes")`, in the place of
  `data_raw`. One folder without a name is `main`. A call with
  `data_raw =` stops and gives the new argument.
- New `folder(name, ...)` gives the path of a folder of the project, or
  of a path inside it, such as `pbn::folder("main", "sub", "d.csv")`,
  also on a worker of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md). A
  part with a leading `/`, a drive or `..` stops. pbn gives org no
  folder, so `org::project$data_raw` is gone.
- pbn reads no content of a data file. `manifest$data_files`, in the
  place of `data_md5`, lists each file under each folder at any depth,
  as `<folder>/<path>`, with its size and its modification time in whole
  seconds. A file that changed in place and kept its size and that
  second is not seen.
- The cache key holds that fingerprint and no path. So the same files in
  another place, copied with their modification times, give the same key
  and the same results. A changed, new or removed file gives the cache
  line “the raw data in the folder lookup changed”.
- The rule `manifest_data` of `check_results()` needs `data_files` for
  `"real"`, and fails a manifest with `data_md5`.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  stops on a folder inside another, on a folder that holds or is inside
  the results or the cache folder, and on a broken link.
- The run log names the folders of the scenario `real` with their number
  of files. It holds no absolute path.
- New `check_project()` rule `no_absolute_paths`: no string of an `.R`
  file is an absolute path, and no
  [`file.path()`](https://rdrr.io/r/base/file.path.html) or
  [`fs::path()`](https://fs.r-lib.org/reference/path.html) starts from a
  string, outside the arguments of
  [`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  and
  [`pbn::to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).
- New `check_project()` rule `blocks_list`: the object `blocks` of the
  functions folder is a list of named functions.
- The set `house_2026_11_17` gets both new rules, and its md5 changes.
  It had no release yet. After the first release of pbn, a new rule
  needs a new dated set.
- `run_script_initialises` does not count a call with an argument that
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  does not have.
- New
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes the run of the real data as one R script, `vNN_one_file.R` in
  the project of the session, for a server without a network. It stops
  on kept code that uses a left-out `expect_` function, and on a file
  that does not parse.
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  gains the argument `one_file` for that script.
- New
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  runs that script on copies of the folders and compares its real
  results with those of the project. When the run stops, it prints the
  exit status and the last 20 lines of its output.
- `unknown_path` knows `vNN_one_file.R`, and the code rules do not read
  it.
- New
  [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  print the blocks of the manuscript one page at a time, from the real
  results on the disk. They set back each option that a block function
  sets.
- [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes an ASCII file from code that is not ASCII. Each such character
  of a string becomes its escape `\uXXXX`, and of a comment the text
  `<U+XXXX>`. The code of the file is
  [`identical()`](https://rdrr.io/r/base/identical.html) to that of the
  project. A name that is not ASCII stops. Before, any such byte
  stopped.
- [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  drops the comment lines directly above a left-out `expect_` function.
  It stops with the file and the line on a string that is not valid
  UTF-8 after its escapes.
- `manifest$source_md5` leaves out `vNN_functions/blocks.R`, so a change
  of a block keeps the results current.
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  leaves it out too, also for older results.
- The rule `blocks_list` needs `blocks` in `vNN_functions/blocks.R`
  only. It fails a top-level expression of that file other than an
  assignment of a name to `function(...)` or of `blocks` to `list(...)`.
  It also fails a name that another file assigns too, and a use of one
  of its names in the other code. Its detail gives the file and the
  line.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  leaves `blocks.R` out of `source_md5` only when it passes these
  checks, also when the rule is off.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  deletes `output/` and `output_fake_data/` of each scenario that it
  writes, with one printed line. The run log then says that the run made
  no output until
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  runs.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  runs each block on both real results, in a new R session without the
  packages of the run script. It fails a block that stops or prints
  other text. Its PASS line counts the blocks.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  says that the results are older than the code, and runs nothing, when
  a file of the project changed after the run. Without results, it runs
  the checks of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  and stops.
- A block that calls a function that R does not find stops with the hint
  to name its package.
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  attaches no package.
- An entry of `allow:` in `pbn.yml` covers its path and each path under
  it, with or without a final `/`. Before, a folder entry covered the
  folder only. An entry `/`, `.`, a path from `/` or a path with `..`
  stops.
- `run_plan(workers > 1)` starts each worker with `OMP_NUM_THREADS`,
  `OPENBLAS_NUM_THREADS` and `MKL_NUM_THREADS` at 1, and calls
  `data.table::setDTthreads(1)` there. With 1 worker, nothing changes.
- In a log, each line of the display gives the time of its event, for
  example the end of a scenario. The lines come in that order. Before,
  each line had the time of the first line after 60 seconds.
- `stamp_fake()` puts one label over the whole figure of a patchwork.
  Before, the label was on its last panel. patchwork is in Suggests.
- A setting column of `CFG$scenarios` MAY have `NA` for `"real"`.
  `"real"` then has no such setting in its argsets, its cache key and
  its manifest.
- The manifest gains `n_rows_lists`, the rows of each data.frame of a
  list of data.frames with 2 or more numbers of rows.
  `no_row_per_person` checks each of them.
- New argument `fake_real_data` of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
  for folders that hold fake files in the formats of the real data. The
  real manifest gains `fake_real_data`, and `manifest_data` fails a real
  manifest without it. The run log,
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
  `stamp_fake()` and the blocks label such results. All but the run log
  read the flag from the manifest of the real results, never from the R
  session. The file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  never has the argument.
- New `check_project()` rule `real_results_are_fake`, a warning while
  the real results on the disk come from fake real data. The set
  `house_2026_11_17` gets it and the new `blocks_list`, and its md5
  changes before the first release.
- `stamp_fake()` keeps every panel of a patchwork. Before, the label
  covered the last plot with an opaque background, so a figure `a / b`
  lost `b`. It now wraps the whole patchwork with
  [`patchwork::wrap_elements()`](https://patchwork.data-imaginist.com/reference/wrap_elements.html)
  and puts the label on it without a background.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  first compares `<version>_one_file.R` in the project with the file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  now, with the paths of the server from that file. It prints FAIL with
  the first line that differs, or when there is no such file. Then it
  runs the file of the project, with temporary paths in place of the
  paths of the server. Before, it ran a new file and passed while the
  file in git was older.
- [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  changes only the characters that are not ASCII in a string, and keeps
  its quotes, escapes and line breaks. Before, it wrote each such string
  again from its value, so a multi-line string became one long line. A
  raw string, and a string with an escape `\x` or an octal escape, still
  come from the value.
- `stamp_fake()` puts one label over the whole figure of a ggplot too,
  also with facets. Before, each panel of a faceted figure clipped its
  own copy of the label. ggplot2 and patchwork move from Suggests to
  Imports.
- The FAIL of
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  for an old one file cuts each quoted line to 80 characters, with ”
  \[…\]“.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  gains `one_file_home` and `one_file_folders`, the paths on the server
  for
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).
  Give both or neither, with the folder names of `folders`.
- [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  and
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  take no argument: the version and the paths of the server come from
  the last
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  A call with the old arguments stops, and so does a call without the
  paths. This changes the unreleased
  `to_one_file(version, home, folders)` and `check_one_file(version)`.
- The argument `one_file` of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  in the one file is now `generated`. Generate each one file again with
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  says when an older pbn wrote the file.
- [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  takes the paths of the server from the R session, not from the one
  file. A file with other paths is older than the run script.
- The one file leaves out each line that holds only a comment
  `# pbn::to_one_file()` or `# pbn::check_one_file()`.
- `manifest$source_md5` leaves out the paths of the server, when they
  are literal strings, and those two comment lines of the run script. So
  a run script that gains them keeps its results current.
  [`?initialize_project`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  gives the rule.
- `no_absolute_paths` no longer exempts the arguments of
  [`pbn::to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).

## pbn 2026.11.22

- `save_results(..., d)` saves each named argument as one result under
  its name. A call with the names `exclusions`, `estimates`, `tables`
  and `extra` works as before.
- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  stops on a result named `manifest`, an unnamed result, a repeated or
  non-syntactic name, and a call with no result.
- `d` is required, so a call of
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  without `d` stops. Pass `d = d`, or `d = NULL` when the run has no
  single data table. Before, `d` was `NULL` by default.
- `exclusions` is optional. When it is there, the rule
  `exclusions_table` checks it as before. `estimates` no longer has to
  be a data.frame, and `tables` no longer has to be a list of
  data.frames.
- A result MAY be a data.frame, an atomic vector, `NULL`, or a list of
  these to any depth. The new rule `allowed_objects` replaces
  `no_fitted_models`. It also fails a function, an environment, an S4 or
  R6 object, a formula and a list with a class outside a fixed set. The
  detail names the path and the class.
- The new rule `element_names` replaces `top_level_names`. The rules
  `exclusions_table`, `no_row_per_person`, `manifest_scenario`,
  `manifest_data` and `manifest_source` keep their names.
- `run_scenarios()` stacks every element of the results. Before, it
  dropped `extra`. A data.frame gets a first column `sim`, and a list is
  stacked element by element. Each other value becomes a list with one
  entry for each simulation.
- Stacking stops when two simulations differ in the structure at one
  path, and the error names the path and the two simulations.
- `no_row_per_person` also fails an atomic vector of length
  `n_rows_data` and a matrix or an array with a dimension `n_rows_data`,
  for example `fitted(fit)`. It does not look in `manifest`, and it
  checks nothing when `n_rows_data` is 0 or 1. Before, a 1-row table
  failed when the data had 1 row.
- `allowed_objects` and `no_row_per_person` also walk the attributes of
  each object, so the `terms` attribute of a model frame fails. They
  skip the attributes that R and data.table set, for example `names` and
  `.internal.selfref`.
- The detail of `allowed_objects` gives a fix for a model, a formula, an
  `htest`, a `POSIXlt`, a `package_version` and an `sf` geometry.
- Stacking stops on a nested list that is unnamed or partly named, and
  on `NULL` in the place of a value. It also stops on a data.frame
  column of another class, a factor column with other levels, and a
  data.frame with a column `sim`.
- A results file that pbn 2026.11.21 wrote passes the new rules, unless
  it holds an object that `allowed_objects` or `no_row_per_person`
  fails.

## pbn 2026.11.21

- `run_scenarios()` writes the stdout and the stderr of each run to
  `run.log` in the results folder of the simulation. For a failed run,
  it prints the whole log, and the error names the run and the log.
  Before, the output was in the error message, and R cuts an error
  message at 1000 bytes by default.
- New argument `workers` of `run_scenarios()`: the number of simulations
  that run at the same time, each in a new R session. After a failed
  run, no new run starts, the started runs end, and the error names each
  failed run.
- New argument `resume` of `run_scenarios()`. With `TRUE`, it keeps each
  simulation with a `results.qs2` from a completed run of the same run
  script and functions folder, and runs the others. The default `FALSE`
  runs every simulation.
- After a run that succeeds, `run_scenarios()` writes `run.ok` with the
  md5 of `results.qs2`. A run that quits with status 0 but writes no
  valid `results.qs2` for its scenario and simulation now fails. Before,
  a scenario with 1 simulation and no `expect_` function could pass with
  an invalid file.
- `run.log` and `run.ok` are run artefacts: list both in the
  `.gitignore` of a project. `check_project()` does not read them.
- The manifest gains `source_md5`, the md5 of the run script and of each
  file of the functions folder, for every scenario. New
  `check_results()` rule `manifest_source`.
- A `results.qs2` that pbn 2026.11.20 or older wrote has no
  `source_md5`. It fails `manifest_source` and the `check_project()`
  rule `results_contract`: run the scenarios again to write it.
- Each column of `CFG$scenarios` other than `scenario` and `sims` is a
  setting of the scenario.
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  returns the settings of the run as `settings`, and the manifest stores
  them. A list column or an `NA` is an error. Before, pbn dropped these
  columns without a message.
- `run_scenarios()` deletes the `check.csv` of each chosen scenario and
  each stacked `results.qs2` before the first run, and the `results.qs2`
  of each simulation that it runs.
- pbn no longer imports `plnr`. `run_scenarios()` starts and watches its
  R sessions with `callr`.

## pbn 2026.11.20

- New article
  [`vignette("pbn")`](https://www.rwhite.no/pbn/articles/pbn.md), Get
  started. It builds a small fake project file by file and runs it. The
  README links to it and no longer holds the walk-through.

## pbn 2026.11.19

- For a fake scenario, the manifest has `fake_md5`, the md5 of the code
  of `fake_<scenario>()`, in the place of `data_md5`. A writer such as
  `haven::write_sav()` stamps the time into a file, so `data_md5`
  changed on every run. This changes the format of `results.qs2`. The
  new `check_results()` rule `manifest_data` fails the results file of a
  fake scenario that an older pbn wrote: run the scenarios again to
  write it. The rule also fails a `data_md5` or `fake_md5` that is not
  in the form of an md5.
- `run_scenarios()` keeps the class of each stacked table, so a
  data.table in simulation 1 gives a stacked data.table. Before, every
  stacked table was a data.frame.
- New `check_project()` rule `use_scenario_lines`. A `vNN_run.R` MUST
  have exactly one top-level comment
  `# pbn::use_scenario("<name>", sim = 1)` above
  [`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  for each scenario of `CFG$scenarios`. A comment for another scenario
  fails too. To read them, `check_project()` sources `vNN_functions/` in
  a new R session, so it runs project code.

## pbn 2026.11.18

- Removed the `scenario` argument of
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
  A call that still passes it stops with R’s unused-argument error. The
  command line `scenario=<name> sim=<k>` gives the scenario, or else the
  new `use_scenario()`, or else `"real"`.
- New `use_scenario(scenario, sim = 1)` chooses the scenario for the
  rest of the R session when a person steps through a run script by
  hand. It stops in a non-interactive R session.
- In an interactive R session,
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  prints one line with the scenario and the simulation, and `(fake)` for
  a fake scenario. A call that stops leaves no run for
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  or `end_if_fake_scenario()`.
- New `end_if_fake_scenario()` ends a run script after
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  for a fake scenario, so the output part runs for the real data only.
  It quits with status 0 under `Rscript`, and `run_scenarios()` counts
  that as a success.
- New `check_project()` rule `no_active_use_scenario`. It fails an
  active call or the reference `pbn::use_scenario`, also in a function
  body or an `if`. `run_script_initialises` names each argument that
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  does not have.
- `unknown_path` knows `run_scenarios.R`. It no longer knows
  `vNN_output.R`: the output part goes in `vNN_run.R`, after
  `end_if_fake_scenario()`.

## pbn 2026.11.17

- Scenarios: `CFG$scenarios` names the real data and the fake scenarios,
  with the number of simulations of each. The same run script runs on
  each.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  takes `scenario`, and reads `scenario=<name>` and `sim=<k>` from the
  command line. It sets the seed to the simulation before org sources
  the functions and again before it calls `fake_<scenario>(dir)` for
  fake data.
- Results go to `vNN_results/<scenario>/results.qs2`, or to
  `vNN_results/<scenario>/sim_NNNN/results.qs2` for a scenario with more
  than 1 simulation. pbn needs `org` 2026.11.16 for this.
- New `run_scenarios()` runs every simulation of every scenario in a new
  R session with a `plnr` plan, stacks the simulations, and checks them
  with `expect_<scenario>()`.
- `run_scenarios()` needs `expect_<scenario>()` for every fake scenario,
  and stops before any run when one is missing. An `expect_` function
  that errors or returns no assertions counts as a failed assertion.
- `run_scenarios()` deletes the results of a simulation before it runs
  it, and stops when the run writes no `results.qs2`. An older file is
  never stacked or checked.
- [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  takes `scenario` (default `"real"`) and `sim`.
- The manifest gains `scenario`, `sim` and `sims`. New `check_results()`
  rule `manifest_scenario`.
- New `check_project()` rules `scenario_checks` and
  `manuscript_reads_real`. `results_contract` fails a `results.qs2`
  directly in `vNN_results/`. `unknown_path` knows `vNN_output.R`.
- Removed: `run_version()`, the command-line argument `data_raw=<path>`,
  the folder `vNN_results/scenario/<name>/`, `manifest$data_raw_source`,
  the stops of a `data_raw=` run, and `vNN_check_scenarios.R` from the
  known names of `unknown_path`.

The entries below describe the first push of this version.

- First trial version: the house layout, `check_project()`, the results
  contract, [`table1()`](https://www.rwhite.no/pbn/reference/table1.md),
  and `run_version()`.
- A run with `data_raw=<path>` writes its results to
  `<version>_results/scenario/<basename of the normalised path>/`, so it
  never overwrites the real `results.qs2`.
- [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  resolves `..`, `~` and a trailing slash in `data_raw=<path>` first.
  Before, `data_raw=..` wrote over the real `results.qs2`.
- A scenario run stops when its data folder is the default data folder,
  or is or holds the real results folder.
- A scenario run stops when its scenario folder holds the results of
  another data folder with the same basename.
- `manifest$data_md5` lists the files in the data folder at
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
  so a file that the run writes later is not an input.
- `manifest$packages` always names `qs2`, and `manifest$run_date` is the
  date only, so an unchanged run on the same day writes the same bytes.
- [`table1()`](https://www.rwhite.no/pbn/reference/table1.md) stops on a
  level of `by` named `"All"`. A level with no non-missing value is left
  out of the test. With fewer than two groups left, `p` and `test` are
  `NA`.
- In a git repository, `check_project()` reads only the files that git
  does not ignore. It never reads `.DS_Store`, `.Rhistory`, `.RData`,
  `~$*` or `.Rproj.user/`.
- `check_project()` checks the `results.qs2` of every scenario folder,
  and `unknown_path` knows `vNN_check_functions.R`,
  `vNN_check_scenarios.R`, top-level dotfiles and `*.Rproj`.
