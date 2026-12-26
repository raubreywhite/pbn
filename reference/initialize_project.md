# Start a project version

`initialize_project()` sets the paths of a project version and sources
its functions folder. It MUST be the first call in every `vNNN_run.R`.

## Usage

``` r
initialize_project(
  version,
  home,
  folders,
  env = .GlobalEnv,
  ...,
  fake_real_data = FALSE,
  one_file_home = NULL,
  one_file_folders = NULL,
  one_file_workers = NULL,
  generated = NULL,
  packages_missing_ok = character()
)
```

## Arguments

- version:

  The version, written as `"v"` and three digits, for example `"v001"`.

- home:

  The project folder. It holds `<version>_run.R`, `<version>_functions/`
  and the file of the rules `pbn.yml`.

- folders:

  The folders outside the project that the project reads, as a named
  character vector, for example
  `c(main = "../data", lookup = "../codes")`. One folder MAY have no
  name, and it then gets the name `main`. Each name MUST be a syntactic
  R name, once. A folder MAY be absent, for example on a computer
  without the real data. Only
  [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
  for the scenario `"real"` then stops.

- env:

  The environment that the functions folder is sourced into.

- ...:

  Nothing. A call with the removed argument `data_raw` stops, and the
  error says how to use `folders`. Each argument after `...` MUST be
  given with its full name.

- fake_real_data:

  `TRUE` when the folders of `folders` on this computer hold fake files
  in the formats of the real data, and `FALSE`, the default, otherwise.
  See the section Fake real data. A call with `one_file_home` MUST NOT
  give `fake_real_data = TRUE`, and it stops.

- one_file_home:

  The project folder on the server without a network, one string, for
  example `"N:/durable/project"`, or `NULL`, the default.
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes it into its file. See the sections Paths of the server and The
  folder fake/.

- one_file_folders:

  The folders of `folders` on the server, as a named character vector,
  or `NULL`, the default. It MUST name exactly the folders of `folders`.
  One folder MAY have no name on both sides, and it then gets the name
  `main`.

- one_file_workers:

  The number of workers of
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) on the
  server, one whole number of 1 or more, for example `1L`, or `NULL`,
  the default.
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes it as the argument `workers` of the one call
  [`pbn::run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
  of its file. The run script keeps its own `workers` for this computer.
  It needs `one_file_home`. See the section Paths of the server.

- generated:

  `NULL`. The file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  gives a value here. Do not write it by hand. See the section One file.

- packages_missing_ok:

  The packages that MAY be missing on this computer, as a character
  vector, for example `"qs"`. `initialize_project()` gives it to
  [`org::initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.html),
  whose check of the packages of the functions folder then leaves them
  out. The default
  [`character()`](https://rdrr.io/r/base/character.html) leaves out no
  package. The file of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  never gives it, so the server needs each package.

## Value

Invisibly, a list with `version`, `home`, `results` and `folders`.
`results` is the results folder, and `folders` the named paths of the
folders.

## Details

`initialize_project()` does these steps in this order:

1.  It reads the rules of
    [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
    from `home/pbn.yml`. It stops on each error of `pbn.yml` that stops
    [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md),
    also when the file is missing. It stops when an `.R` file at the top
    of `<version>_functions/` is a FAIL of the rule `loc_per_file`. The
    limit, the level and the section `allow` of `pbn.yml` act as in
    [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md).
    The error names each file with its count of code lines and the
    limit.

2.  It computes the md5 of `<version>_run.R` and of each file in
    `<version>_functions/`, before it sources them.
    [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
    stores those of the functions folder in `manifest$source_md5`, and
    that of the run script in `manifest$run_script_md5`. The section The
    md5 of the run script gives the text of the run script that the md5
    leaves out.

3.  It lists each file under each folder of `folders` that exists, at
    any depth, with its size and its modification time. This is the
    fingerprint of the data. This step reads no content of a data file,
    so a file of 60 GB costs what a small file costs.
    [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) adds
    the md5 of each file, which reads each file once.
    [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
    stores the fingerprint in `manifest$data_files` of the scenario
    `"real"`. A file that the run writes later is not in the list. The
    section The fingerprint of the data gives the rules.

4.  It calls
    [`org::initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.html)
    with `packages_missing_ok`, which checks the packages that the files
    of the functions folder name. pbn gives org no folder of `folders`,
    so
    [`org::project`](https://www.rwhite.no/org/reference/project.html)
    holds `home`, `computer_id` and `env` only. Before this step, it
    sets the value of
    [`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md),
    so the functions folder can read it.

5.  It sources each `.R` file directly in the functions folder, in the
    order of
    [`org::sort_for_sourcing()`](https://www.rwhite.no/org/reference/sort_for_sourcing.html):
    first the analysis into `env`, and then the assertion files. The
    section The assertion files gives the rules.

Project code finds a folder with
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md), for example
`file.path(pbn::folder("main"), "d.csv")`. Call
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md) inside a
function: a top-level call in a file of the functions folder runs before
`initialize_project()` sets the folders, and it stops.

`initialize_project()` drops a final `/` or `\` of `home` and of each
path of `folders`, `one_file_home` and `one_file_folders`. So
`"N:/durable/project/"` is `"N:/durable/project"`, and a path that pbn
builds from it never holds `//`. A root keeps its separator: `"N:/"` and
`"/"` stay as they are.

`initialize_project()` stops when the run script runs from another
folder than `home`. Such a script is a copy whose `home` is the full
path of the original, and it would write there. Write `home = "."`. The
paths of a server do not count. It does not see a copy that
[`source()`](https://rdrr.io/r/base/source.html) runs from a third
folder.

`initialize_project()`,
[`rules()`](https://www.rwhite.no/pbn/reference/rules.md) and
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
download the articles of pbn into the folder `docs/pbn-<version>/` of
the project, and those of writeit into `docs/writeit-<version>/`. They
come from the website in the field `URL` of each package. These rules
apply:

- pbn asks a website only when the installed version is newer than each
  folder of the package. It waits for at most 10 seconds for each file.
  After a failed connection, it asks no website again in the same R
  session.

- pbn writes nothing when a file of the website is missing, or when the
  website has another version than the installed one. One message says
  so, and the run goes on.

- These folders belong to pbn. After a download, it removes the older
  folders of the package with all their files. Every other file and
  folder in `docs/` stays.

- After a download, pbn also removes the file of an older pbn,
  `docs/pbn.md` or `docs/writing-a-manuscript.md`, when its first line
  names the version. While `AGENTS.md` names such a file, a message
  gives the new lines for it.

- A project in the temporary folder of the computer gets no articles.

Commit the folder `docs/` after an update, so coworkers get the
articles. The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
downloads nothing, and neither does a worker of
[`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md).

The results folder is `<home>/results/<version>`.
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
creates it. `initialize_project()` creates no folder, also no folder
with today's date. It stops when `<version>_functions/` does not exist.

`initialize_project()` reads no scenario, no simulation, no command-line
argument and no environment variable, and it sets no seed.
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
chooses the scenarios, and
[`add_data()`](https://www.rwhite.no/pbn/reference/add_data.md) and
[`add_analyses()`](https://www.rwhite.no/pbn/reference/add_analyses.md)
set the seeds.

## The assertion files

The files `expect.R` and `expect_*.R` directly in the functions folder
are the assertion files, and each other file belongs to the analysis.
pbn sources the assertion files into an environment below `env`. So an
assertion sees `CFG` and the functions of the analysis. The analysis,
also on a worker, does not see a function or a constant of an assertion
file: a use gives an error.
[`get_expect()`](https://www.rwhite.no/pbn/reference/get_expect.md)
returns one `expect_` function at the console.

`initialize_project()` stops in these cases:

- The top level of an assertion file holds other code than the
  assignment of a function or a constant. A constant MAY use a few
  functions, such as [`c()`](https://rdrr.io/r/base/c.html),
  [`list()`](https://rdrr.io/r/base/list.html) and
  [`log()`](https://rdrr.io/r/base/Log.html). The error gives the line.

- An assertion file and an analysis file define one name. The error
  names both files.

- The workspace already has an object with a name of an assertion file,
  for example after `source("v001_functions/expect.R")` by hand. The
  analysis could use it.

[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md) stops
when an analysis file defines `expect_<scenario>()`.

A second call in one R session first removes the objects that the last
call sourced into `env`. An object that a person assigned since then
stays.

The limits: an analysis that reads an assertion file itself, for example
with [`source()`](https://rdrr.io/r/base/source.html), sees it. A block
of `manuscript/blocks.R` sees the assertion files too. The md5 of each
assertion file is in `manifest$source_md5`, so a change of one makes the
results old.

## The fingerprint of the data

The fingerprint is a data.frame with one row for each file, sorted by
`file` in the C locale:

- `file`, the name `<folder name>/<path in the folder>` with `/`, for
  example `main/sub/d.csv`. It never holds the path of the folder.

- `size`, the size in bytes.

- `mtime`, the modification time in whole seconds since 1970-01-01 UTC,
  with the fraction of a second cut off. A copy of a file can lose part
  of that fraction, for example on Windows, and whole seconds stay the
  same.

- `md5`, the md5 of the bytes of the file.
  [`run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md) adds
  it for a run with the scenario `"real"`. It is `NA` for a file that R
  cannot read. The cache key does not hold it.

Hidden files count. A link to a file gives the size and the time of its
target, and [`list.files()`](https://rdrr.io/r/base/list.files.html)
follows a link to a folder. A broken link stops `initialize_project()`.
It also stops when a folder of `folders` is inside another or is the
same folder. It stops when a folder holds or is inside
`results/<version>/` or `<version>_cache_gitexclude/`, because pbn
writes there in each run. A folder elsewhere inside `home` is allowed.

The cache and
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) do not
see a file that changed in place, and kept its size and the second of
its modification time. A copy that does not keep the modification times
looks like changed data, so the cache computes the data again.
`file.copy(..., copy.date = TRUE)` keeps them.

## Fake real data

The real data of a project MAY be on a server only. Its folders on this
computer MAY then hold fake files in the formats of the real data. Then
the code that reads the real data runs here, and
[`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
has results to compare. In a project that is not one-file, give
`fake_real_data = TRUE` in the run script of such a computer. A one-file
project gets the same labels without it, see the section The folder
fake/. It is about the scenario `"real"` only:

- The manifest of the real results gets `fake = TRUE`. It is `FALSE`
  without the flag. A fake scenario always has `fake = TRUE`.

- The run log says that the scenario `real` ran on fake real data, in
  the sections Run and History. The sections Data and Exclusions name
  the scenario `real (fake real data)`.

- [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
  starts the name of each file of `"real"` with `fake_data_`, and puts
  the label "FAKE DATA" on each figure.

- [`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  and
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
  print `FAKE REAL DATA`.

The argument decides only what
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
writes into the manifest.
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
and [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
read `fake` from the manifest of the real results on the disk. So an R
session without the argument still marks such results, and an R session
with it never marks results from real data.

- The rule `real_results_are_fake` of
  [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  warns while such real results are on the disk.

[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
reads such results as usual. The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
never gives `fake_real_data`, because the server holds the real data.
Project code reads the flag with
[`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md).
`fake_real_data = TRUE` together with `generated` stops.

## The folder fake/

A one-file project is a project whose run script `<version>_run.R` gives
`one_file_home` in a top-level call `pbn::initialize_project()`. pbn
finds this from the parse of the run script, and evaluates nothing. In a
one-file project on this computer, the scenario `"real"` is in
`results/<version>/fake/`, and not in `results/<version>/real/`:

- [`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
  [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md),
  [`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
  [`show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md),
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  and [`verify()`](https://www.rwhite.no/pbn/reference/verify.md) read
  and write the scenario `"real"` in `fake/`. No function of pbn creates
  `real/` there.

- `real/` holds only the real results that come back from the server.

- `one_file_home` says that the data on this computer are fake. So pbn
  writes `fake = TRUE` into the manifest of `fake/`, and the labels of
  the section Fake real data apply. The call MUST NOT give
  `fake_real_data = TRUE`, and it stops.

`fake/` stands in for the real results. It is not one of the fake
scenarios of `CFG$scenarios`, which have planted effects and an
`expect_<scenario>()` function. So
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
refuses the name `fake`.

The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
calls `initialize_project()` without `one_file_home`, and the server has
no run script. So on the server the scenario `"real"` is in `real/`, as
in a project that is not one-file.

## Paths of the server

Give `one_file_home` and `one_file_folders` together, or neither. A
project that never goes to a server gives neither. The run script holds
the paths, and a commented line `# pbn::to_one_file()` follows the call:

    pbn::initialize_project(
      version = "v001",
      home = ".",
      folders = c(main = "../data"),
      one_file_home = "N:/durable/project",
      one_file_folders = c(main = "N:/durable/data")
    )
    # pbn::to_one_file()

A server MAY have fewer cores or less memory than this computer. Then
give `one_file_workers` too, for example `one_file_workers = 1L`. The
file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
then calls
[`pbn::run_plan()`](https://www.rwhite.no/pbn/reference/run_plan.md)
with that number of workers, and the run script keeps its own number for
this computer.

Write both values as literal strings: `one_file_home` as one string, and
`one_file_folders` as one string or as
[`c()`](https://rdrr.io/r/base/c.html) of strings. Only then does the
md5 of the run script leave them out, because a value that is code could
change the results. See the section The md5 of the run script.

The paths are text only. `initialize_project()` stops on one of the two
without the other, and on a folder of `folders` that `one_file_folders`
does not name, or the reverse. It checks no folder on the disk and uses
no path in the run. It drops a final `/` or `\` of each path, as the
section Details says, and changes nothing else. The paths never go into
the manifest, a cache key or the run log.

## The md5 of the run script

`manifest$run_script_md5` holds the md5 of `<version>_run.R` without the
text that cannot change the results and that a project adds for the
server:

- each argument `one_file_home`, `one_file_folders` and
  `one_file_workers` of a top-level call `pbn::initialize_project()`
  with a literal value, from the comma before its name to the end of its
  value. A literal value of `one_file_home` is one string constant. A
  literal value of `one_file_folders` is one string constant, or a call
  [`c()`](https://rdrr.io/r/base/c.html) whose arguments are each one
  string constant, with or without a name. A literal value of
  `one_file_workers` is one number constant, such as `1L` or `1`. pbn
  reads this from the parse data and evaluates nothing.

- each line that holds only a comment with a call of
  [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  or
  [`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
  without arguments, for example `# pbn::to_one_file()`, with its line
  end. The call MAY have `pbn::` and any spaces.

So the results of a run before such an edit stay current. A run script
without such text has the md5 of its bytes, as before. An argument
without a comma before it, for example the first argument of the call,
stays in the md5, and so does an argument with another value, for
example `paste0(base, "/a")`, a name or a block
[`{ }`](https://rdrr.io/r/base/Paren.html). Such a value counts as code:
its edit makes the results of an earlier run older than the code.
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
works with such a value too. The md5 of each other file is the md5 of
its bytes.

## One file

The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
calls `initialize_project()` with `generated`, a list with these
elements:

- `project`, the name of the project folder on the computer that made
  the file. The run log names the project with it.

- `source_md5`, the md5 of the run script and of each file of the
  functions folder on that computer. The manifest stores them.

- `code`, the code of the analysis files as one quoted block, in the
  order that pbn sources the files.

- `assertions`, the code of the assertion files in the same form,
  without the functions of the fake scenarios.

- `files`, a list with the md5 and the text of each file of the
  functions folder, of `manuscript/blocks.R` and of
  `manuscript/formatters.R`. A list without one of them stops.

With `generated`, `initialize_project()` reads no `pbn.yml`, needs no
functions folder, and checks no code lines. It evaluates `code` in `env`
and `assertions` in the environment below it. It writes `files` byte by
byte into a new temporary folder. It stops when an md5 is not that of
the project.
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
and
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
read the code of the blocks there. R deletes the folder at the end of
the R session. A use of the cache then does not check the `data_*.R`
files on the disk, because the code is in the file.

## See also

[`vignette("pbn")`](https://www.rwhite.no/pbn/articles/pbn.md), which
builds and runs a small fake project.

Other project setup:
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md),
[`folder()`](https://www.rwhite.no/pbn/reference/folder.md),
[`new_version()`](https://www.rwhite.no/pbn/reference/new_version.md),
[`real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md),
[`rules()`](https://www.rwhite.no/pbn/reference/rules.md),
[`scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)

## Examples

``` r
home <- file.path(tempdir(), "pbn_initialize_example")
dir.create(file.path(home, "v001_functions"), recursive = TRUE)
writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
writeLines(
  "CFG <- list(scenarios = data.frame(scenario = c('real', 'null'), sims = c(1, 3)))",
  file.path(home, "v001_functions", "_cfg.R")
)

env <- new.env()
p <- pbn::initialize_project(
  version = "v001",
  home = home,
  folders = c(main = file.path(home, "data")),
  env = env
)
p$results
#> [1] "/tmp/RtmpjZc4co/pbn_initialize_example/results/v001"
pbn::folder("main")
#> [1] "/tmp/RtmpjZc4co/pbn_initialize_example/data"
env$CFG$scenarios
#>   scenario sims
#> 1     real    1
#> 2     null    3

unlink(home, recursive = TRUE)
```
