#' Check a project against the house layout
#'
#' `check_project()` checks a project folder against the rules of its file
#' `pbn.yml` and prints one line per finding. In a non-interactive R session
#' it quits with status 1 when any rule fails.
#'
#' @param path The project folder. It MUST hold the file `pbn.yml`.
#' @details
#' The first line names the rule set of `pbn.yml`, and counts its changes
#' and its allowed paths. A rule with no finding prints one PASS line, and a
#' rule that is off prints one OFF line. Each finding prints one line:
#' `PASS|WARN|FAIL  <rule>  <detail>`. The detail of a WARN or a FAIL ends
#' with `Fix:` and the change that removes the finding. A count line comes
#' last.
#'
#' Every rule reads one list of files and their folders:
#' - When `path` is the top folder of a git repository, the list is the
#'   output of `git ls-files --cached --others --exclude-standard`. These are
#'   the tracked files, and the untracked files that git does not ignore.
#' - Otherwise, the list is every file and folder on disk.
#'
#' Both lists leave out `.DS_Store`, `.Rhistory`, `.RData`, the Word lock
#' files `~$*`, and everything in `.git/` or `.Rproj.user/`.
#'
#' A version older than the newest is frozen and cannot change. So these
#' rules read only the files of the newest version, the `vNNN` with the
#' largest `NNN`: `run_script_initialises`, `results_contract`,
#' `results_current`, `real_folder_from_server`, `scenario_checks`,
#' `comment_share`, `no_local_copy_of_pbn_function`,
#' `loc_per_file`, `cyclomatic_complexity`, `no_environment_variables`,
#' `no_cross_version_reads`, `no_escape_hatches`, `no_local_assign`,
#' `no_absolute_paths`, `no_plot_title`, `no_plot_subtitle`,
#' `no_plot_caption` and `real_results_are_fake`. The rules
#' that read each `.R` file still read an `.R` file outside the version
#' items, such as `adhoc/x.R`. In `results/vNNN/`, `unknown_path` reads only
#' the folder of the newest version. `frozen_versions_unchanged` checks the
#' older versions.
#'
#' The rules, with their level in the rule set, are below.
#' - `lower_case_names` (FAIL): a file or folder name has a capital letter.
#'   Everything under `background/` is not checked. These are exempt:
#'   `README.md`, `CHANGELOG.md`, `AGENTS.md`, `CLAUDE.md`, `LICENSE`,
#'   `DESCRIPTION`, a top-level dotfile, a top-level `*.Rproj` file, file
#'   extensions, and the initials in `manuscript/manual/vNNN_mKK_<INITIALS>.docx`
#'   and `manuscript/manual/vNNN_mKK_<INITIALS>_<suffix>.docx`, and in the drafts
#'   of an agent with the same names in `manuscript/draft/`.
#' - `run_script_initialises` (FAIL): a `vNNN_run.R` at the top level has no
#'   call `pbn::initialize_project()` whose `version` argument is the string
#'   `"vNNN"`. A call with an argument that [initialize_project()] does not
#'   have does not count, and the detail names that argument.
#' - `version_items_complete` (FAIL): a `vNNN_run.R` has no `vNNN_functions/`,
#'   or the reverse.
#' - `frozen_versions_unchanged` (FAIL): one of these is true:
#'   - a version older than the newest has no `vNNN_frozen.md5` of
#'     [freeze_version()]. A version is a `vNNN_run.R` or a `vNNN_functions/`
#'     at the top level, and the newest is the one with the largest `NNN`.
#'     So a deleted `vNNN_frozen.md5` of an older version fails. The newest
#'     version needs none. The fix names the call
#'     `pbn::freeze_version("vNNN")`.
#'   - a file of a version changed, came or went after `freeze_version()`
#'     wrote its `vNNN_frozen.md5`. The files are `vNNN_run.R` and each file
#'     under `vNNN_functions/`, as `freeze_version()` lists them from the
#'     disk. The detail names the file, with `changed`, `added` or
#'     `removed`. A `.R` file whose line ends change between LF and CR LF,
#'     and nothing else, does not count as changed. A change of the line
#'     ends of any other file counts, see [freeze_version()].
#'   - a line of `vNNN_frozen.md5` is not `<md5>  <path>`.
#' - `readme_and_changelog` (FAIL): `README.md` or `CHANGELOG.md` is not at
#'   the top level, or `CHANGELOG.md` has no section for a version. A
#'   section is a line that starts with `## vNNN`, with a space or nothing
#'   after it, for example `## v001` or `## v001 (2026-11-19)`. A version is a
#'   `vNNN_run.R` or a `vNNN_functions/` at the top level. A version is also the
#'   `vNNN` of a file `manuscript/manual/vNNN_mKK_<INITIALS>.docx` with a name that
#'   `manual_manuscript_names` passes. `README.md` says
#'   what the project is, how to run it and why its code is as it is.
#'   `CHANGELOG.md` says what changed in each version. The detail is
#'   `README.md: missing`, `CHANGELOG.md: missing` or
#'   `CHANGELOG.md: no section "## vNNN"`. The section `## vNNN` also names each file
#'   `manuscript/manual/vNNN_mKK_<INITIALS>.docx` and
#'   `manuscript/manual/vNNN_mKK_<INITIALS>_<suffix>.docx` of its version, as
#'   text anywhere in the section. A section ends at the next line that
#'   starts with `# ` or `## `. The detail is then
#'   `CHANGELOG.md: the section "## vNNN" does not name <file>`.
#' - `agents_points_to_rules` (FAIL): `AGENTS.md` is not at the top level,
#'   or it does not hold the sentence
#'   ``Before you write code, run `Rscript -e 'pbn::rules()'`.``. A line
#'   break or a run of spaces counts as one space. [rules()] prints the
#'   rules of the project.
#' - `changelog_with_code` (WARN): in a git repository, a `vNNN_run.R` or a
#'   file under `vNNN_functions/` differs from the last commit, and
#'   `CHANGELOG.md` does not. A change is staged or not staged, or the file
#'   is untracked and git does not ignore it. A deleted file counts too. In
#'   a repository without a commit, each staged file is a change. The rule
#'   reads the project folder `path` only, also when it is a folder inside a
#'   repository. When git is not installed or `path` is not in a git
#'   repository, the rule has nothing to compare. It then prints one PASS
#'   line that says so. The detail is
#'   `<file>: changed since the last commit, and CHANGELOG.md did not change`.
#' - `pbn_yml_committed` (WARN): in a git repository,
#'   `git status --porcelain -- pbn.yml` prints a line. So `pbn.yml` differs
#'   from the last commit, or git does not track it. A person decides a
#'   change to `pbn.yml`, and the commit records the decision. When git is
#'   not installed or `path` is not in a git repository, the rule prints one
#'   PASS line that says so.
#' - `results_contract` (FAIL): a `results/vNNN/<scenario>/results.qs2` fails
#'   [writeit::check_results()] or a check of pbn on its own parts. These parts are the exclusion table and the elements that
#'   [save_results()] adds to the manifest. pbn also checks the rows for each
#'   person in each simulation of a stack.
#'
#'   The rule also reads each `results/vNNN/<scenario>/sims_gitexclude/sim_NNNN.qs2`
#'   on the disk, also when git ignores it, and fails a file that fails
#'   these checks. A clone of the repository has none, and the rule then needs
#'   none.
#'
#'   The rule also reads each `results_gitexclude.qs2` beside a
#'   `results.qs2`, and each `sim_NNNN_gitexclude.qs2` beside a
#'   `sim_NNNN.qs2`, also when git ignores it. It fails when the file does
#'   not hold exactly the analysis kinds that the manifest of the results
#'   file puts there, and checks nothing else in it.
#' - `results_current` (FAIL): a `results/vNNN/<scenario>/results.qs2` of the
#'   newest version comes from other code than the files on the disk now.
#'   The rule finds the files on the disk, also when git ignores them.
#'   The rule compares `manifest$source_md5` with the md5 of each file of
#'   `vNNN_functions/` now, and `manifest$run_script_md5` with that of
#'   `vNNN_run.R`. The two lists, sorted by file name, MUST be identical, so a
#'   file name twice in the manifest fails. No file of `manuscript/` is in
#'   them. The detail names the scenario
#'   and the first file that differs, in the C locale. The rule reads only
#'   the manifest of `results.qs2`, and never `results_gitexclude.qs2`. A
#'   file that `results_contract` fails for its shape gives no FAIL here.
#' - `gitexclude_not_tracked` (FAIL): git tracks a path with `gitexclude` in
#'   its name, from `git ls-files` in `path`. Such a path holds data for each
#'   person. When git is not installed or `path` is not in a git repository,
#'   the rule has nothing to check. It then prints one PASS line that says
#'   so.
#' - `scenario_checks` (FAIL): a `results/vNNN/<scenario>/check.csv` has a
#'   value of `pass` that is not `TRUE`, holds no assertion, or has no column
#'   `pass` that R can read. [save_results()] writes these files.
#' - `manual_manuscript_names` (FAIL): a file in `manuscript/manual/` does not
#'   match `^v[0-9]{3}_m[0-9]{2}_[A-Z]{2,4}[0-9]?(_[a-z0-9]+)?\.docx$`. The suffix is
#'   one word of lower-case letters and digits, for a second file of the same version, such as the
#'   supporting information `v002_m01_AB_si.docx`.
#' - `draft_manuscript_names` (FAIL): a `.docx` file at any depth under
#'   `manuscript/draft/` has a name that does not match the pattern of
#'   `manual_manuscript_names`. An agent saves its Word drafts there. Each
#'   other file passes, such as the `.qmd` of a manuscript on fake numbers.
#' - `built_reads_source` (FAIL): the newest version is a one-file version with
#'   the `results/vNNN/real/blocks.qs2` of [import_blocks()], and its newest
#'   draft reads something else. [initialize_project()] says what a one-file
#'   version is. The rule reads the text of the `.qmd` and `.R` files of
#'   `manuscript/built/vNNN_mKK/resources/`, at any depth and hidden files too. At least one piece of text MUST be
#'   `../../../../results/vNNN/real/blocks.qs2`. Each other piece that holds
#'   `.qs2` fails, also in a comment. The text `read_results` fails, because the
#'   results of this computer are fake. The draft also fails when the blocks come
#'   from pages of fake data.
#' - `built_has_run` (FAIL): a draft `manuscript/built/vNNN_mKK/` has no
#'   `vNNN_run.R` at the top level.
#' - `manual_not_ahead` (FAIL): a file `manuscript/manual/vNNN_mKK_<INITIALS>.docx`
#'   has a version after the newest `vNNN_run.R`. The file is an edit of the draft
#'   `vNNN_mKK`, so its version has a run script.
#' - `manual_has_supplement` (FAIL): a main file
#'   `manuscript/manual/vNNN_mKK_<INITIALS>.docx` has no supplement
#'   `manuscript/manual/vMMM_mKK_<INITIALS>_si.docx` with `MMM` at or below `NNN`.
#'   The initials of the supplement MAY differ. The supplement suffix is
#'   exactly `si`, so a file with another suffix is neither a main file nor a
#'   supplement. The rule reads `manuscript/manual/` only, so a draft in
#'   `manuscript/draft/` does not count. The rule reads only the main files of
#'   the newest manual version, so a manual from before the project had a
#'   supplement passes. A project without a supplement turns the rule off with
#'   `rules: manual_has_supplement: off` in `pbn.yml`.
#' - `manual_si_has_main` (FAIL): a supplement
#'   `manuscript/manual/vNNN_mKK_<INITIALS>_si.docx` has no main file
#'   `manuscript/manual/vNNN_mKK_<INITIALS>.docx` with the same version and the
#'   same initials. The detail names the main file to add.
#' - `fake_data_names` (FAIL): in `results/vNNN/<scenario>/output/`, the
#'   name of a file of fake values does not start with `fake_data_`. The rule
#'   also fails any other file with such a name. `fake` of the stamp of
#'   `blocks.qs2` decides, or else `fake` of the manifest. Without both, each
#'   scenario but `real` is fake. The files of a [writeit::external()] hold no
#'   value, so they need no prefix. The copies in `manuscript/built/` do not
#'   count.
#' - `no_local_copy_of_pbn_function` (FAIL): a top-level assignment in a
#'   `vNNN_functions/*.R` file defines a function with the name of a pbn
#'   export. The one exception is `get_data`: a project MAY name its data
#'   function `get_data(scenario, sim)`, and a run script calls the export
#'   as `pbn::get_data()`.
#' - `loc_per_file` (FAIL): an `.R` file has more than `limit` code lines, as
#'   counted by [org::loc_per_file()]. The house `limit` is 1000. The rule
#'   reads each `.R` file of the project but `vNNN_one_file.R`.
#' - `cyclomatic_complexity` (FAIL): a function scores above `limit` in
#'   [cyclocomp::cyclocomp()]. The house `limit` is 15, the limit of the lint
#'   gate of the house packages. The rule reads the `.R` files of
#'   `loc_per_file`. It scores each
#'   function that a top-level assignment defines, and each function in a
#'   `list()` of a top-level assignment, as `<list>$<name>`. A function
#'   inside a function counts toward the outer function. Top-level code that
#'   is not a function gets no score. The rule parses each file and runs no
#'   code of it. It skips a file that R cannot parse, which `loc_per_file`
#'   fails. The detail gives the file, the function and its score. A path
#'   under `allow` allows each function of one file.
#' - `comment_share` (WARN): in `vNNN_run.R` or an `.R` file at the top of
#'   `vNNN_functions/`, the share of comment lines is more than `limit`. The
#'   share is the comment lines divided by the lines that are not blank. The
#'   house `limit` is 0.25, so a file of 20 such lines MAY have 5 comment
#'   lines. The parse data decides what is a comment, so a `#` in a string
#'   does not count. A line with code and a comment after it is a comment
#'   line. A section marker is not a comment line. A section marker is a
#'   comment with text and then four or more `=` or `-` at its end, as in
#'   `# PART 1 ====`. The rule skips a file that R cannot parse. The detail
#'   is
#'   `<file>: <n> of <m> lines that are not blank are comments, <share>, above the limit of <limit>`.
#'   An explanation of why the code is as it is goes into `README.md`, and
#'   what changed goes into `CHANGELOG.md`.
#' - `no_environment_variables` (FAIL): a run script or a file in a functions
#'   folder uses `Sys.getenv` or `Sys.setenv`.
#' - `no_cross_version_reads` (FAIL): a string constant of `vNNN_run.R` or of
#'   an `.R` file at the top of `vNNN_functions/` names another version or the
#'   folder `adhoc/`. The rule splits each string at `/` and `\`. A string
#'   fails when one of its parts is one of these:
#'   - `vMMM`, with `MMM` other than `NNN`, as in `read_results("v001")` in
#'     `v002_run.R`.
#'   - `vMMM_` and an item of the layout: `run.R`, `functions`, `results`,
#'     `cache_gitexclude`, `test`, `check_functions.R`, `one_file.R` or
#'     `frozen.md5`. An example is `"../v001_functions/get_data.R"`.
#'   - `adhoc`, as in `"adhoc/helpers.R"`.
#'
#'   These pass:
#'   - the version of the file and its items, and a comment.
#'   - a column name such as `"v001_age"`, and `"v1"` and `"v10"`.
#'   - a part with more words, such as `"an adhoc analysis of v001"`.
#'   - a string that `paste0()` or `sprintf()` builds. The rule misses it.
#'
#'   A column or a level with the name `v001` fails, so allow its file in
#'   `pbn.yml`. The rule skips a file that R cannot parse, and a string of
#'   more than 1000 bytes. The detail is
#'   `<file>:<line>: "<the string, cut at 40 characters>" names vMMM`, or
#'   `names adhoc/`.
#' - `no_local_assign` (FAIL): an `.R` file uses a construct of `forbid` at
#'   any depth. The house `forbid` holds all seven constructs: `local()`,
#'   `assign()`, `delayedAssign()`, `assignInNamespace()`,
#'   `assignInMyNamespace()`, `<<-` and `->>`. Each of these creates or changes an
#'   object in a place other than the line where it stands. The rule reads
#'   the `.R` files of `loc_per_file`, parses each file and runs no code of
#'   it. A call with the prefix of its own package, `base::` or `utils::`,
#'   counts. A call of the same name from another package passes. A variable or an argument named `local` or `assign`
#'   passes, and so do `<-`, `->`, `=` and `:=`. The rule skips a file that R
#'   cannot parse. The detail gives the file, the line and the construct. A
#'   path under `allow` allows each finding of one file.
#' - `no_escape_hatches` (WARN): `vNNN_run.R` or an `.R` file at the top of
#'   `vNNN_functions/` calls `suppressWarnings()`, `suppressMessages()`,
#'   `try()`, `tryCatch()` or `withCallingHandlers()`, at any depth. Each of
#'   these can hide a warning or an error of the run. A call with the prefix
#'   `base::` counts. A call of the same name from another package passes. So
#'   do a word in a comment or a string, and a variable or an argument named
#'   `try`.
#'   The rule skips a file that R cannot parse. The detail gives the file,
#'   the line and the call. A path under `allow` allows each finding of one
#'   file. Give the reason in a comment in `pbn.yml`.
#' - `no_absolute_paths` (FAIL): a string constant of an `.R` file of
#'   `loc_per_file` is an absolute path, or a path starts from a string
#'   constant. The rule reads the strings from the
#'   parse data, so a comment does not count. The arguments of a call
#'   `pbn::initialize_project()` are exempt, because a project declares its
#'   paths there, also `one_file_home` and `one_file_folders`. A string is an absolute path when it
#'   starts with one of these:
#'   - `/`, a name of letters, digits, `.`, `_` or `-` that starts with a
#'     letter or `_`, and `/` again, as in `"/home/a/x.csv"` or `"/data/"`.
#'   - `~/` or `~\`, the home folder.
#'   - a drive letter, `:` and `/` or `\`, as in `"C:/x"`, `"C:\\x"` or
#'     `"N:/durable/x"`.
#'   - `\\` and a letter or a digit, the start of a UNC path such as
#'     `"\\\\server\\share"`.
#'
#'   These strings pass:
#'   - `"/"` and `"~"`.
#'   - the regular expressions `"^/"`, `"/$"` and `"/.*$"`.
#'   - a URL such as `"https://a.org/b"`.
#'   - the formats `"%s/%s"` and `"%Y/%m/%d"`, and the fraction `"1/2"`.
#'   - the formula `"y ~ x"`, and `"/month"`.
#'   - the relative paths `"data/x.csv"`, `"./x"` and `"../x"`. A path with
#'     `..` leaves the project folder, and it passes too.
#'   - a path with one name and no second `/`, such as `"/data"`, and a
#'     string of more than 1000 bytes. The rule misses these.
#'
#'   The rule also fails a call of `file.path()`, `base::file.path()` or
#'   `fs::path()` whose first argument is a string constant, for example
#'   `file.path("data", "x.csv")` or `file.path("/", "data")`. A path that
#'   starts from a constant is absolute, or it depends on the working
#'   directory. A path to data starts from `pbn::folder()`. A path for output
#'   starts from the folder that pbn gives the function, such as `dir` of
#'   [make_outputs()]. A call whose first argument is a name or a
#'   call passes, for example `file.path(dir, "fig2.png")` or
#'   `file.path(tempdir(), "x")`. A path that `paste0()` or `sprintf()`
#'   builds stays outside the rule.
#'
#'   The detail is `<file>:<line>: "<the string, cut at 40 characters>"`, or
#'   `<file>:<line>: file.path("<the first argument, cut at 40
#'   characters>", ...)`. A path under `allow` allows each finding of one
#'   file.
#' - `no_plot_title` (FAIL): an `.R` file of `loc_per_file` gives a figure
#'   a title. A figure has no title, no subtitle and no caption, because its
#'   legend belongs in the manuscript. The rule fails each of these:
#'   - a call `ggtitle()` with a value of its first argument `label`.
#'   - an argument `title` of `labs()`.
#'   - an argument `title` of `plot_annotation()`, by name or as its first
#'     argument.
#'   - an assignment to `<x>$labels$title`.
#'
#'   A call MAY have the prefix `ggplot2::` for `ggtitle()` and `labs()`, and
#'   `patchwork::` for `plot_annotation()`. A call of the same name from
#'   another package passes. R matches the arguments of a call as it does
#'   in a run: by name, by a part of a name and by position. These pass:
#'   - the value `NULL`, as in `labs(title = NULL)`, which removes the title.
#'   - the other arguments, as in `labs(x = "Age", colour = "Group", tag = "A")`
#'     and `plot_annotation(tag_levels = "A")`.
#'   - a theme element, as in `theme(plot.title = element_text())`.
#'   - an argument `title` or `caption` of another function, as in
#'     `knitr::kable(d, caption = "x")`.
#'   - a call that R cannot match, as one with an argument that the function
#'     does not have, and a title that `do.call()` or a `...` passes. The
#'     rule misses these.
#'
#'   The rule parses each file and runs no code of it. It skips a file that
#'   R cannot parse. The detail is `<file>:<line>: <call>(<argument> = ...)`,
#'   for example `v001_functions/output.R:12: ggplot2::labs(title = ...)`, or
#'   `<file>:<line>: <target> <- ...`. A path under `allow` allows each
#'   finding of one file.
#' - `no_plot_subtitle` (FAIL): as `no_plot_title`, for a subtitle: the
#'   argument `subtitle` of `ggtitle()`, by name or as its second argument,
#'   the argument `subtitle` of `labs()` and of `plot_annotation()`, and an
#'   assignment to `<x>$labels$subtitle`.
#' - `no_plot_caption` (FAIL): as `no_plot_title`, for a caption: the
#'   argument `caption` of `labs()` and of `plot_annotation()`, and an
#'   assignment to `<x>$labels$caption`.
#' - `real_results_are_fake` (WARN): a file `results/vNNN/real/results.qs2`
#'   holds `manifest$fake` `TRUE`. Its run had
#'   `fake_real_data = TRUE` of [initialize_project()], so its numbers are
#'   not those of the real data. It passes when no such file is in the
#'   list of files. In a git repository, a real results file that git
#'   ignores is not in the list, so the rule does not see it.
#' - `real_folder_from_server` (FAIL): the newest run version is a one-file
#'   version, and its `results/vNNN/real/` holds a file or a folder other
#'   than `export_blocks.txt`, `blocks.qs2` and `session_info.txt`.
#'   [initialize_project()] says what a one-file version is. A person saves the pages of [export_blocks()] on the
#'   server as `export_blocks.txt`, and [import_blocks()] writes
#'   `blocks.qs2` from them. No other function of pbn writes `real/` in a
#'   one-file project on this computer: the run writes the scenario `"real"`
#'   to `results/vNNN/fake/`. The rule reads the disk, also when git ignores
#'   the files. It leaves out the files of an OS or an editor of the list
#'   of files. It passes the folder `output/` and the record `output.drawn.tsv`,
#'   which [make_outputs()] writes from the imported blocks.
#' - `unknown_path` (WARN): the house layout does not name a top-level file or
#'   folder. The layout names `vNNN_run.R`, `vNNN_functions/`, `results/`,
#'   `vNNN_cache_gitexclude/`, `vNNN_test/`, `vNNN_check_functions.R`,
#'   `vNNN_one_file.R`, `check_project.R` and `pbn.yml`, among others. It also
#'   names `vNNN_frozen.md5` of [freeze_version()] and the folder
#'   `guidelines/`. A top-level dotfile and a top-level `*.Rproj` file are
#'   never unknown. In `results/`, the layout names only the folders
#'   `results/vNNN/`. The rule also reads the files
#'   directly in `results/vNNN/`. There it names the run log `run.md`, its errors file `run_errors_gitexclude.md` and the file
#'   `scenarios.csv` of [scenarios()], and no rule needs them. It reads no deeper, so it never
#'   warns on the folder `output/` that
#'   [make_outputs()] writes in `results/vNNN/<scenario>/`, or on the folder
#'   `sims_gitexclude/` that [save_results()] writes there.
#'
#' The R parser, not a regular expression, finds the calls, the assignments
#' and the symbols.
#'
#' `vNNN_one_file.R` at the top level is the file of [to_one_file()]. It holds
#' the paths of a server by design, and pbn writes it. So `loc_per_file`,
#' `cyclomatic_complexity`, `no_local_assign`, `no_absolute_paths`,
#' `no_plot_title`, `no_plot_subtitle` and `no_plot_caption` do not read it,
#' and no rule takes it for a run script. Put it in git: it is what
#' ran on the server.
#'
#' @section The file pbn.yml:
#' Each project MUST have the file `pbn.yml` in its top folder `path`. pbn
#' reads no other file. A file `pbn.yaml` stops `check_project()` with the
#' advice to rename it. The smallest `pbn.yml` is one line:
#'
#' ```yaml
#' extends: house_2026_12_12
#' ```
#'
#' The key `extends` names the house rule set. pbn has one set, the file
#' `house_2026_12_12.yml` in its folder `rules/`. To read it, run
#' `readLines(system.file("rules", "house_2026_12_12.yml", package = "pbn"))`.
#' A project whose `pbn.yml` names another set stops, and the error names the
#' one set.
#'
#' The set gives each rule one of three levels:
#' - `fail`: a finding is FAIL, and `check_project.R` ends with status 1.
#' - `warn`: a finding is WARN.
#' - `off`: the rule does not run, and its one line is OFF.
#'
#' The parameters of the rules are `limit` of `loc_per_file`, `limit` of
#' `cyclomatic_complexity`, `limit` of `comment_share` and `forbid` of
#' `no_local_assign`. The list of the rules above gives their house values.
#'
#' The key `rules` MAY change the level of a rule, a parameter, or both. A
#' change merges into the entry of the set. So `cyclomatic_complexity:
#' {limit: 25}` keeps the level `fail`. The short form `lower_case_names:
#' warn` changes the level only. `forbid` MAY list fewer constructs than the
#' house set.
#'
#' The key `allow` MAY list paths for each rule, relative to `path`. A path
#' allows the findings with that path and the findings of each path under
#' it. So the folder `adhoc` allows `adhoc/Notes.txt` and
#' `adhoc/Old/Data.csv`, but not `adhoc2/x.R`. A final `/` changes nothing:
#' `adhoc` and `adhoc/` are the same entry. pbn does not look on the disk
#' for a file or a folder of that name. An allowed finding is WARN, with
#' `(allowed)` before its fix. A path that matches no finding is a WARN of the
#' rule `allow`.
#'
#' Four rules are locked: `results_contract`, `gitexclude_not_tracked`,
#' `fake_data_names` and `no_nonum_outputs`. The first two keep data for each
#' person out of git. The third keeps the output of fake data apart from the
#' output of real data. The fourth fails each output name and sheet name that
#' starts with `nonum_`. `pbn.yml` cannot set a locked rule to `warn` or
#' `off`, and cannot allow a path for it. It cannot name a rule of
#' the checks of a results file either.
#'
#' The key `ignore` MAY list folders at the top level, such as `archive/`,
#' that no rule reads: their files give no finding, not even a WARN. Use it
#' for old work that nothing runs. A final `/` changes nothing. An entry MUST
#' be one folder at the top level that the house layout does not name, so it
#' cannot be `manuscript/`, `background/`, `adhoc/`, `guidelines/` or a folder
#' of a version. A folder that does not exist is no error. The locked rules
#' still read an ignored folder, so a tracked file with `gitexclude` in its
#' name fails there too. The first line of the report counts the ignored
#' folders.
#'
#' This `pbn.yml` changes two rules, allows three paths and ignores one
#' folder:
#'
#' ```yaml
#' extends: house_2026_12_12
#' rules:
#'   cyclomatic_complexity: {limit: 25}
#'   unknown_path: off
#' allow:
#'   lower_case_names: [adhoc/Old_notes.txt, adhoc/Drafts/]
#'   no_local_assign:
#'     - adhoc/explore.R
#' ignore: [archive/]
#' ```
#'
#' `check_project()` and [initialize_project()] stop before any rule runs on
#' each of these, with a message that names the key:
#' - there is no `pbn.yml`. The message gives the one line to write.
#' - there is a file `pbn.yaml`, or a file `pbn_allow.txt`. For
#'   `pbn_allow.txt`, the message gives its lines as the YAML of the key
#'   `allow`.
#' - `pbn.yml` is not valid YAML. This includes a key that is there twice and
#'   a tab. The message holds the message of the yaml package.
#' - there is no key `extends`, or it names another set than the one of pbn.
#'   The message names that set.
#' - a key other than `extends`, `rules`, `allow` and `ignore`.
#' - a name that is not a rule. The message names the nearest rule.
#' - a parameter that the rule does not have.
#' - a level other than `fail`, `warn` and `off`.
#' - a `limit` that is not a whole number of 1 or more. For
#'   `comment_share`, a `limit` that is not a number from 0 to 1.
#' - a construct in `forbid` that the rule does not know, or an empty
#'   `forbid`. To turn the rule off, set its level to `off`.
#' - a value under `allow` that is not a path, for example `off`. YAML reads
#'   `off`, `yes` and `no` as booleans, so a path with such a name needs
#'   quotes.
#' - a change or an allowed path of a locked rule.
#' - an entry of `ignore` that is not one folder at the top level, is a name
#'   of the house layout, is there twice, or is a file.
#' @return Invisibly, a data.frame of the findings with the columns `rule`,
#'   `status`, `path` and `detail`.
#' @examples
#' home <- file.path(tempdir(), "pbn_check_example")
#' dir.create(file.path(home, "v001_functions"), recursive = TRUE)
#' writeLines("extends: house_2026_12_12", file.path(home, "pbn.yml"))
#' writeLines(
#'   c(
#'     'pbn::initialize_project(version = "v001", home = ".", folders = c(main = "x"))',
#'     'scenarios <- pbn::scenarios(CFG)',
#'     'pbn::make_outputs(scenarios)'
#'   ),
#'   file.path(home, "v001_run.R")
#' )
#' writeLines(
#'   "Before you write code, run `Rscript -e 'pbn::rules()'`.",
#'   file.path(home, "AGENTS.md")
#' )
#' writeLines("# A fake project", file.path(home, "README.md"))
#' writeLines(c("# Changelog", "", "## v001"), file.path(home, "CHANGELOG.md"))
#' pbn::check_project(home)
#'
#' unlink(home, recursive = TRUE)
#' @family checks
#' @export
check_project <- function(path = ".") {
  lines <- project_report(path)
  cat(lines, sep = "\n")
  if (!interactive() && attr(lines, "counts")[["FAIL"]] > 0) {
    quit(save = "no", status = 1)
  }
  return(invisible(attr(lines, "findings")))
}

# The lines that check_project() prints: the line of the rules, one line for
# each finding and the count line. The findings and the counts are the
# attributes `findings` and `counts`.
project_report <- function(path, rules = read_rules(path)) {
  findings <- project_findings(path, rules)
  lines <- trimws(
    paste0(findings$status, "  ", findings$rule, "  ", findings$detail),
    which = "right"
  )
  counts <- vapply(
    c("PASS", "WARN", "FAIL", "OFF"),
    function(s) return(sum(findings$status == s)),
    integer(1)
  )
  out <- c(
    rules_line(rules),
    lines,
    paste0(counts, " ", names(counts), collapse = ", ")
  )
  attr(out, "findings") <- findings
  attr(out, "counts") <- counts
  return(out)
}

# The findings of every rule, at the level of the rules of the project and
# after the section allow of pbn.yml. check_project() prints these, and the
# tests read them without the quit(). `rules` is the value of read_rules().
project_findings <- function(path, rules = read_rules(path)) {
  if (!dir.exists(path)) {
    stop("The project folder does not exist: ", path, call. = FALSE)
  }
  # The rules share the values of once_per_check() until this call ends.
  before <- check_values$now
  on.exit(check_values$now <- before, add = TRUE)
  check_values$now <- new.env(parent = emptyenv())
  defs <- project_rules()
  out <- list()
  for (rule in names(defs)) {
    out[[rule]] <- rule_findings(
      path,
      rule,
      defs[[rule]],
      rules$rules[[rule]]
    )
  }
  findings <- apply_allow(bind_rows(out), rules)
  fixes <- c(
    vapply(defs, function(d) return(d[[3]]), character(1)),
    allow = "remove the entry from pbn.yml"
  )
  return(add_fix(findings, fixes))
}

# The findings with the fix of their rule at the end of the detail of each
# WARN and FAIL, as "<detail>. Fix: <fix>.". `fixes` is the fix of each rule,
# named by the rule. A file that R cannot parse gets the fix of parse_fix. A
# version that frozen_versions_unchanged needs frozen gets the fix of
# frozen_missing_fix(), with its version. A manual file that the section of
# CHANGELOG.md does not name gets the fix of changelog_manual_fix.
add_fix <- function(findings, fixes) {
  open <- findings$status %in% c("WARN", "FAIL")
  detail <- sub("(?<!\\.)\\.$", "", findings$detail[open], perl = TRUE)
  fix <- unname(fixes[findings$rule[open]])
  fix[grepl(": R cannot parse it( \\(allowed\\))?$", detail)] <- parse_fix
  unfrozen <- findings$rule[open] == "frozen_versions_unchanged" &
    grepl(frozen_missing_pattern, detail)
  fix[unfrozen] <- vapply(
    detail[unfrozen],
    frozen_missing_fix,
    character(1),
    USE.NAMES = FALSE
  )
  unnamed <- findings$rule[open] == "readme_and_changelog" &
    startsWith(detail, changelog_manual_detail)
  fix[unnamed] <- changelog_manual_fix
  findings$detail[open] <- paste0(detail, ". Fix: ", fix, ".", recycle0 = TRUE)
  return(findings)
}

# The text of what the rule with the definition `def` of project_rules()
# needs, for the entry `entry` of the rules of the project.
rule_needs <- function(def, entry) {
  if (!is.function(def[[2]])) {
    return(def[[2]])
  }
  return(def[[2]](entry))
}

# The fix of a finding on a file that R cannot parse, for each rule.
parse_fix <- "correct the syntax of the file"

# The findings of the rule `rule` with the definition `def` of
# project_rules() and the entry `entry` of the rules of the project. A rule
# that is off gives one OFF row. Each finding of a rule that runs gets the
# level of the rule as its status.
rule_findings <- function(path, rule, def, entry) {
  if (identical(entry$level, "off")) {
    return(project_row(rule, "OFF", "", "off in pbn.yml"))
  }
  args <- c(list(path), entry[setdiff(names(entry), c("level", "locked"))])
  found <- do.call(def[[1]], args)
  if (nrow(found) == 0) {
    pass <- rule_needs(def, entry)
    return(project_row(rule, "PASS", "", pass))
  }
  open <- found$status != "PASS"
  found$status[open] <- toupper(entry$level)
  return(found)
}

# The findings after the section allow of pbn.yml. An allowed finding is a
# WARN with "(allowed)" at the end. An entry that matches no finding is a
# WARN of the rule allow.
apply_allow <- function(findings, rules) {
  allow <- rules$allow
  if (nrow(allow) == 0) {
    return(findings)
  }
  open <- !findings$status %in% c("PASS", "OFF")
  # covers[i, j]: the entry j covers the finding i, because the finding has
  # the path of the entry or a path under it.
  covers <- vapply(
    seq_len(nrow(allow)),
    function(j) {
      return(
        open &
          findings$rule == allow$rule[j] &
          (findings$path == allow$path[j] |
            startsWith(findings$path, paste0(allow$path[j], "/")))
      )
    },
    logical(nrow(findings))
  )
  covers <- matrix(covers, nrow = nrow(findings), ncol = nrow(allow))
  allowed <- rowSums(covers) > 0
  findings$status[allowed] <- "WARN"
  findings$detail[allowed] <- paste(findings$detail[allowed], "(allowed)")
  stale <- allow[colSums(covers) == 0, , drop = FALSE]
  off <- vapply(
    stale$rule,
    function(r) return(identical(rules$rules[[r]]$level, "off")),
    logical(1)
  )
  return(rbind(
    findings,
    project_row(
      "allow",
      "WARN",
      rep(rules_file, nrow(stale)),
      paste0(
        "pbn.yml: the entry allow: ",
        stale$rule,
        ": ",
        stale$written,
        " matches no finding",
        ifelse(off, ", because the rule is off", ""),
        recycle0 = TRUE
      )
    )
  ))
}
