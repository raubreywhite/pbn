# Check the file of to_one_file() on this computer

`check_one_file()` runs the file `<version>_one_file.R` of the project
in a new R session, on copies of the folders of the project. It prints
PASS when the real results and their blocks are those of the project,
and else stops with the first difference.

## Usage

``` r
check_one_file(...)
```

## Arguments

- ...:

  Nothing. A call with an argument stops. `check_one_file()` takes the
  version and the paths of the server from the last
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  of this R session.

## Value

Invisibly, `TRUE`. It stops when the check does not pass.

## Details

Run the project as normal first, so that `results/<version>/real/` holds
its real results. In a one-file project, that folder is
`results/<version>/fake/`, see the section The folder fake/ of
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
The run of the file writes `real/` of its temporary project folder, as
on the server. Write the file with
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md),
and call
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
again in this R session, with `one_file_home` and `one_file_folders`.

`check_one_file()` then does these steps:

1.  It makes the lines of
    [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
    in memory, with the code of the project and the paths of the server
    of the last
    [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
    It compares them with `<version>_one_file.R` in the project, line by
    line. This R session is the one source of the paths, so a change of
    `one_file_home` in the run script also makes the file older. Only
    the line of the header with the version of pbn and the date does not
    count. When a line differs, the file is older than the code of the
    project. The error gives the number of the first line that differs
    and the line in both files, each cut to 80 characters. It says to
    run
    [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
    again. A file of an older pbn, with the argument `one_file`, also
    stops here, and the text says so. A project without such a file
    stops too.

2.  Without real results, it stops here. So the file of a project MAY be
    checked for ASCII, for a parse and for a left-out function before
    the first full run.

3.  It compares `source_md5` and `run_script_md5` of the manifest of the
    real results with the md5 of the files of the project now. When they
    differ, the results of the project are older than its code. The
    error names the changed files and says to run `<version>_run.R`
    again. It runs nothing.

4.  It reads `manifest$failed_fake_checks` of the real results. When it
    names a fake scenario with a failed assertion, the error gives the
    scenario and its `check.csv`, as
    [`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
    does. It runs nothing.

5.  It reads the `blocks.qs2` of the real results with
    [`writeit::read_blocks()`](https://www.rwhite.no/writeit/reference/read_blocks.html),
    which stops on values that are older than the results or the code.
    It also stops when no block in `manuscript/blocks.R` has a value.

6.  It makes a temporary folder with an empty project folder, and a copy
    of each folder of the project with all its files. The empty project
    folder stands for the server, where there is no functions folder and
    no `pbn.yml`.

7.  It writes a copy of the file of the project to the temporary folder.
    In the copy, each line with a path of the server gets the temporary
    path. These are the lines where
    [`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
    with the temporary paths writes another line. It runs the copy with
    `Rscript` in a new R session. So the check runs the file that goes
    into git.

8.  It compares `results.qs2` and `results_gitexclude.qs2` of the real
    results of the run with those of the project, element by element.

9.  It compares the two `blocks.qs2`. The names of the blocks in both
    MUST be those of the blocks with a value in `manuscript/blocks.R`.
    When the two results are identical, the raw values of the blocks
    MUST be identical too. When the results differ within the tolerance
    below, the raw values have the same tolerance. The stamps MUST be
    identical, see
    [`writeit::blocks_stamp()`](https://www.rwhite.no/writeit/reference/blocks_stamp.html).

The values of eight fields of the manifest MAY differ, and the
comparison ignores them:

- `run_date`, the date of the run.

- `packages`, the loaded packages, because the new R session loads other
  packages than the R session of the normal run.

- `writer$version`, the version of writeit that wrote the file.

- `pbn_version`, the version of pbn that made the results.

- the column `from_cache` of `data_cache`, because the copy has no
  cache.

- the column `cache_key` of `data_cache`, because the key holds the
  version of pbn. It says which cache file belongs to the results.

- `fake`, because the file never runs on fake real data. See
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).

- `failed_fake_checks`, because the file runs no fake scenario. Step 4
  checks it on the real results of the project.

`pbn_version` and `cache_key` MUST be there in both results, so a file
without one of them stops the check.

The comparison of the stamps ignores the same values, and `results_md5`,
because the two results files differ in these fields.

Three things have no field of their own, and are compared only through
the results: the kind of random number generator, see
[`RNGkind()`](https://rdrr.io/r/base/Random.html), a value of `CFG` from
outside the project, such as an environment variable, and the body of a
data function from another package.

Every other element MUST be the same, also `source_md5` and
`data_files`. Two doubles are the same when they differ by at most 1e-6
of the larger absolute value, or by at most `sqrt(.Machine$double.eps)`,
about 1.5e-8, the tolerance of
[`all.equal()`](https://rdrr.io/r/base/all.equal.html), which counts
near zero. The same model in two R sessions MAY differ in the last
digits, and an iterative fit such as `lme4::lmer()` MAY differ in the
eighth digit, because it stops at its own convergence tolerance. No
printed number shows it. Every other value MUST be identical, also a
double with a class, such as a `Date` or a `POSIXct`. The attributes
MUST be identical too, in any order. So the results do not depend on the
place of the project and of its folders. The copies keep the
modification times of the files, with `file.copy(copy.date = TRUE)`.
That is why `data_files` agrees. A copy with new times looks like
changed data. The times are whole seconds, so a copy that loses a part
of a second, as on Windows, still agrees.

The line of the PASS says that the results and the raw values are
identical, or gives the largest relative difference of each. It is the
difference of two doubles over the larger absolute value, so it can be
large for values near zero.

Each difference and each earlier fault is an error, whose message starts
with `FAIL: `. When the run of the file stops, the message gives the
exit status and the last 20 lines of the output of the run. On PASS,
`check_one_file()` deletes the temporary folder. After a fault of the
run, it keeps it, and the message names the folder with the file and the
output of its run.

The check copies each folder, so it needs the disk space of the real
data once more. These are its limits:

- It cannot check what differs on the server, for example the versions
  of R and of the packages there.

- It runs the file with `Rscript`, and on the server a person pastes it
  into an interactive R session. So it does not cover code that depends
  on [`interactive()`](https://rdrr.io/r/base/interactive.html).

- The cache does not see a data file that changed in place and kept its
  size and its modification time.

## See also

[`vignette("air-gapped-server")`](https://www.rwhite.no/pbn/articles/air-gapped-server.md),
"Running on an air-gapped server".

Other one file:
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
[`show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md),
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
