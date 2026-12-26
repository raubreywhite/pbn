# Running on an air-gapped server

**FAKE DATA**

This article is for the person who runs the real data on a server
without a network. It uses the project of [Get started with
pbn](https://www.rwhite.no/pbn/articles/pbn.md) after the changes of
[Change, verify and
freeze](https://www.rwhite.no/pbn/articles/change-verify-freeze.md).
`home` is the folder of that project.

## Running on an air-gapped server

Some real data stays on a server without a network, and the numbers
leave it only as screenshots. pbn runs the scenario `real` there from
one file that you paste into R.

### The one file

The arguments `one_file_home` and `one_file_folders` of
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
in `v001_run.R` declare the paths on the server. `# pbn::to_one_file()`
and `# pbn::check_one_file()` are comments, so a normal run of
`v001_run.R` does not write or check the file. To write the file, run
the first call of the script and then
[`pbn::to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
at the console. It takes no argument, and it writes `v001_one_file.R` in
the project folder. It needs no results, so you MAY write and read the
file before the first full run:

``` r
withr::with_dir(home, pbn::to_one_file())
#> pbn: wrote v001_one_file.R in the project folder /tmp/RtmpNubTsf/pbn_get_started/project: 394 lines, 16106 bytes, the longest line 155 characters.
```

The file starts with a header and the call of
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
with the paths of the server:

``` r
one <- readLines(file.path(home, "v001_one_file.R"))
cat(one[seq_len(grep("^pbn::initialize_project\\(", one) + 9)], sep = "\n")
#> # v001_one_file.R: the run of the real data of the project project, version v001,
#> # as one file for a computer without the project folder.
#> #
#> # pbn 2027.1.16 generated it on 2026-12-26 from the project folder project.
#> # Do not edit: change the project and generate again with pbn::to_one_file().
#> #
#> # The md5 of each file in this file, as pbn computes it for the manifest:
#> #   v001_run.R                    4bf6fecdb513dbefdadc425137f80423
#> #   v001_functions/_cfg.R         58b5572c834365fe2b79bb90201b69b9
#> #   v001_functions/analyses.R     5326dbb9f8aae1cf418c61686b57d737
#> #   v001_functions/data_clean.R   05702c83dc7972393f11275792fcd099
#> #   v001_functions/data_cohort.R  43f29990f101d5b44ac3ca2a747bdd51
#> #   v001_functions/data_impute.R  cf52bd2ea5cb08bf488bcd317fc93668
#> #   v001_functions/data_raw.R     a0bcded80d0a493790c98cf81a1e9ce3
#> #   v001_functions/expect.R       61d9ce05a9bc6213239cde2e5afcec80
#> #   v001_functions/fit_models.R   77e6eb88f5e839b88dbe0673d5306688
#> #   manuscript/blocks.R           38bb604832eb42b2ad5e8fe608141b1b
#> #   manuscript/formatters.R       9c1e8d63513c37123f1b0c6cf56e3db1
#> #
#> # Paste the whole file into R on the server, and run it from the top to
#> # the end. pbn writes the results to N:/durable/project/results/v001/.
#> #
#> # Workers: pbn::run_plan() below runs with workers = 2.
#> # To change the number of workers, change that argument.
#> 
#> setwd("N:/durable/project")
#> 
#> pbn::initialize_project(
#>   version = "v001",
#>   home = "N:/durable/project",
#>   folders = c(
#>     main = "N:/durable/data"
#>   ),
#>   generated = list(
#>     project = "project",
#>     source_md5 = c(
#>       "v001_functions/_cfg.R" = "58b5572c834365fe2b79bb90201b69b9",
```

In the file, the paths of the server are `home` and `folders`, and the
call has no `one_file_home` and no `one_file_folders`. The argument
`generated` holds the code of each `.R` file of `v001_functions/`: the
analysis, and then the assertion files. So the server needs no functions
folder and no `pbn.yml`. This code has no `expect_known()`,
`expect_null()` and `expect_confounded()`, because the file runs the
scenario `real` only.

`generated` also holds a copy of each file of `v001_functions/`, of
`manuscript/blocks.R` and of `manuscript/formatters.R`, with its md5.
The file writes the copies byte by byte into a temporary folder on the
server. It stops there at once when an md5 differs. So the server makes
the blocks from the same files as this computer.

The file ends with the run script, where `pbn::scenarios(CFG)` became
`pbn::scenarios(CFG, only = "real")`, and with the folder of the
results:

``` r
cat(utils::tail(one, 16), sep = "\n")
#>   raw = data_raw,
#>   clean = data_clean,
#>   cohort = data_cohort,
#>   after_cohort = data_impute,
#>   cache = TRUE
#> )
#> pbn::add_analyses(p, scenarios, name = "table1", fn = make_table1)
#> pbn::add_analyses(p, scenarios, name = "models", fn = fit_models, adjust = "x")
#> pbn::add_analyses(p, scenarios, name = "crude", fn = fit_models, adjust = "none", control = TRUE)
#> pbn::add_analyses(p, scenarios, name = "predicted", fn = predict_risk)
#> r <- pbn::run_plan(p, workers = 2)
#> pbn::save_results(r, p, scenarios, gitexclude = "predicted")
#> pbn::make_outputs(scenarios)
#> 
#> # ---- The end of the run ----
#> # The real results are in N:/durable/project/results/v001/real/.
```

The file is ASCII with LF line ends, because it goes through a
clipboard. A label MAY hold a character that is not ASCII, such as the
sign greater than or equal. pbn writes it in the file as its escape,
here `"\u2265"`, and the code of the file is
[`identical()`](https://rdrr.io/r/base/identical.html) to the code of
the project. A name that is not ASCII stops
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md).
So does the path of the project folder or of the data on this computer
in one of the files, also in a comment. Put the file in git: it is what
ran on the server.
[`?to_one_file`](https://www.rwhite.no/pbn/reference/to_one_file.md)
gives the rules.

### The local proof

[`pbn::check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
first compares `v001_one_file.R` in the project with what
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
writes now, with the paths of the server of the last
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
When a line differs, it stops and says to run
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
again. So a change of `one_file_home` in `v001_run.R` also makes the
file older than the code. Then it runs the file of the project in a new
R session on this computer. The paths of the server become temporary
paths. The project folder there is an empty folder, and the folder
`main` is a copy that keeps the modification times. It compares the real
results of that run with those of the project, and the names, the raw
values and the stamps of the blocks. It prints PASS with the largest
difference, or stops with the first fault:

``` r
said <- utils::capture.output(pass <- withr::with_dir(home, pbn::check_one_file()))
```

    #> PASS: the file of pbn::to_one_file() gives the real results of the project, apart from manifest$run_date, manifest$packages, manifest$writer$version, manifest$pbn_version, manifest$data_cache$from_cache, manifest$data_cache$cache_key, manifest$fake and manifest$failed_fake_checks. It gives the names, the raw values and the stamps of 4 blocks too. The results and the raw values are identical.

Run it before you go to the server. It cannot find a difference of the
server itself, such as another version of R or of a package there. When
the code changed after the last run, it says that the results are older
than the code, and runs nothing. Without real results, it stops after
the comparison of the file.

On a computer without the real data, the folders MAY hold fake files in
the formats of the real data. The code that reads the real data then
runs there. pbn labels the real results as fake real data in the run
log, the output and the blocks. A one-file project gets these labels
from `one_file_home`, and its call MUST NOT give
`fake_real_data = TRUE`. A project that is not one-file says so in the
run script of that computer:

``` r
pbn::initialize_project(version = "v001", home = ".", folders = c(main = "../data"), fake_real_data = TRUE)
```

The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
never holds `fake_real_data`, and
[`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md)
leaves `fake` out of the comparison.
[`?initialize_project`](https://www.rwhite.no/pbn/reference/initialize_project.md)
gives the rules.

[`pbn::real_data_is_fake()`](https://www.rwhite.no/pbn/reference/real_data_is_fake.md)
returns `TRUE` on this computer and `FALSE` on the server, so `_cfg.R`
MAY use it to choose a setting. The argument
`packages_missing_ok = "qs"` of the call in `v001_run.R` lets a package
that only the server has be missing here. The file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
never holds `packages_missing_ok`, so the server needs each package.

### On the server

Copy `v001_one_file.R` into R on the server, and run it from the top to
the end. It writes `results/v001/real/results.qs2` and `blocks.qs2`
there, and draws the figures and the tables into
`results/v001/real/output/`.

Then print the blocks in the same R session, as the next sections show.
In a new R session, run the file up to the end of its call of
[`pbn::initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
first. That call writes the copies of the files again.

### The numbers on the screen

[`pbn::show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
prints the index of the blocks of the real results, and
`pbn::show_block(k)` one page of block `k`. A page has 35 rows. Start
the project in this R session with the first call of `v001_run.R`, as
you do at the console in the project folder:

``` r
withr::with_dir(home, pbn::initialize_project(
  version = "v001",
  home = ".",
  folders = c(main = "../data"),
  one_file_home = "N:/durable/project",
  one_file_folders = c(main = "N:/durable/data")
))
pbn::show_blocks()
#> pbn: 4 blocks of v001, from the real results of 2026-12-26:
#> FAKE REAL DATA
#>   1  outcome          2 rows, 1 page
#>   2  characteristics  6 rows, 1 page
#>   3  exclusions       1 row, 1 page
#>   4  odds_ratio       1 row, 1 page
#> Type pbn::show_block(k) for block k, and pbn::show_block(k, page = 2) for its page 2.
pbn::show_block("characteristics")
#> [2] characteristics
#> FAKE REAL DATA
#> page 1 of 1, rows 1 to 6 of 6
#> v001, run 2026-12-26
#> 
#>  variable group   n       value
#>   outcome   All 388 113 (29.1%)
#>   outcome     a 196  46 (23.5%)
#>   outcome     b 192  67 (34.9%)
#>         x   All 368  49.7 (9.8)
#>         x     a 188  50.0 (9.9)
#>         x     b 180  49.4 (9.7)
```

Each page has the line `v001, run <run date>`, so a screenshot shows its
version and its run date.
[`pbn::show_block()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
stops where
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
stops, and when the values are older than the results or the code of the
blocks.

### The numbers as text

[`pbn::export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
prints the raw value of each block as the R code of
[`dput()`](https://rdrr.io/r/base/dput.html), in pages of at most 35
lines. A number has up to 17 significant digits. Each page starts with a
header line. It gives the version, the run date, the export, the block,
the page and an md5 of the text of the page. The export is an md5 of the
text of all pages. So the pages of two exports do not mix, also on one
day. This computer has fake real data, so each header line also ends
with the token `fake`:

``` r
pages <- utils::capture.output(pbn::export_blocks())
cat(utils::head(pages, 6), sep = "\n")
#> pbn-blocks v001 run 2026-12-26 export 1ed97174 block 1/4 page 1/1 md5 231867b2 fake
#> list(outcome = structure(list(group = c("a", "b"), pct = c(23.469387755102041,
#> 34.895833333333336)), class = "data.frame", row.names = c(NA,
#> -2L)))
#> 
#> pbn-blocks v001 run 2026-12-26 export 1ed97174 block 2/4 page 1/1 md5 1329ae00 fake
```

On this computer, write the text of the screenshots into
`results/v001/real/export_blocks.txt`.
[`pbn::import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
checks the md5 of each page, and writes `results/v001/real/blocks.qs2`:

``` r
writeLines(pages, file.path(home, "results/v001", "real", "export_blocks.txt"))
pbn::import_blocks("v001", home = home)
#> pbn: wrote /tmp/RtmpNubTsf/pbn_get_started/project/results/v001/real/blocks.qs2 from 4 pages of 4 blocks, marked fake, and session_info.txt.
#> pbn: next, run pbn::make_outputs() in the project folder to draw the figures and the tables of the blocks.
```

It also writes `results/v001/real/session_info.txt`, from the pages of
the session information that
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
prints after the blocks. They hold the versions of R and of each loaded
package of the run, and the platform of the computer. They hold the md5
of each file of the code. They also hold a digest of all exported
values, and the stamp of writeit, which binds the values to their
results and their code.
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
compares the digest and writes the stamp into `blocks.qs2`. It stops on
a file without these pages.

[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
stops on a page with one wrong character, and the error names the block
and the page. It also stops on a missing page, and on a page of another
export. Import only the pages of
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
because
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
runs the file as R code.

#### Many pages: `hex = TRUE`

When a person or OCR reads the pages from the screen, type
`pbn::export_blocks(hex = TRUE)` on the server. It compresses the same
pages with xz and prints them as lines of hex, about one eighth of the
lines. The first line is a header line with the count of lines and the
md5 of all the hex. Each line of hex starts with its line number and a
checksum:

``` r
hex <- utils::capture.output(pbn::export_blocks(hex = TRUE))
cat(substr(utils::head(hex, 3), 1, 60), sep = "\n")
#> pbn-hex v001 run 2026-12-26 bytes 2068 lines 60 md5 d3cae1a2
#> 0001 11851 fd377a585a0000016922de36020021011c00000010cf58cce
#> 0002 19656 cfd8ba0e3f2b5c2b7239960caded720546ff0fa1b5baa8a70
```

1.  Take a screenshot of each screen of the lines, or read them with
    OCR.
2.  Save the text as `results/v001/real/export_blocks.txt`, the same
    file as for the pages.
3.  Run `pbn::import_blocks("v001")`. It finds the header line of the
    hex.

[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
maps the characters that OCR reads for a digit to that digit, such as O
to 0 and B to 8. It stops on a line with a wrong checksum or a missing
line, and the error names all of them. Read only those lines again from
the screen. A line read again MAY replace the bad line or go at the end
of the file. Then
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
checks the md5 of all the hex, decompresses the pages, and checks each
page as above:

``` r
writeLines(hex, file.path(home, "results/v001", "real", "export_blocks.txt"))
pbn::import_blocks("v001", home = home)
#> pbn: wrote /tmp/RtmpNubTsf/pbn_get_started/project/results/v001/real/blocks.qs2 from 4 pages of 4 blocks, marked fake, and session_info.txt.
#> pbn: next, run pbn::make_outputs() in the project folder to draw the figures and the tables of the blocks.
```

This computer ran the export, so the import gives the values of `fake/`
back. The comparison has a small tolerance, because R on a Mac with an
Apple processor can read a number with another last bit:

``` r
imported <- qs2::qs_read(file.path(home, "results/v001", "real", "blocks.qs2"))
exported <- qs2::qs_read(file.path(home, "results/v001", "fake", "blocks.qs2"))
all.equal(imported, exported, tolerance = 1e-14)
#> [1] TRUE
```

The stamp is the same, and it says that the values are fake:

``` r
identical(attr(imported, "writeit_blocks"), attr(exported, "writeit_blocks"))
#> [1] TRUE
attr(imported, "writeit_blocks")$fake
#> [1] TRUE
```

After an import,
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
also draws `results/v001/real/output/`, from the imported values. So a
new style of a figure needs no new run on the server.

In a one-file version, a draft reads `results/v001/real/blocks.qs2`.
After an import, the rule `built_reads_source` reads the text of the
files in `resources/` of the newest draft. It fails a draft that does
not name that file, that names another `.qs2` file, or that holds the
text `read_results`. It also fails a draft on imported fake values.

#### The draft on imported blocks

After an import, `results/v001/real/` holds `blocks.qs2` and no
`results.qs2`.
[`writeit::txt()`](https://www.rwhite.no/writeit/reference/txt.html),
[`writeit::word_table()`](https://www.rwhite.no/writeit/reference/word_table.html)
and
[`writeit::read_blocks()`](https://www.rwhite.no/writeit/reference/read_blocks.html)
then stop without `blocks_only = TRUE`.
[`writeit::make_checklists()`](https://www.rwhite.no/writeit/reference/make_checklists.html)
stops too, but only when it reads the value of a block whose `items`
name a checklist item.
[`writeit::render_built()`](https://www.rwhite.no/writeit/reference/render_built.html)
has no such argument and needs none.

Write the switch once, in the first chunk of each `.qmd` file:

``` r
#| include: false
values_file <- "../../../../results/v001/real/blocks.qs2"
blocks_file <- "../../../blocks.R"
blocks_only <- TRUE
number <- function(name, ...) {
  return(writeit::txt(name, ..., path = values_file, blocks_file = blocks_file, blocks_only = blocks_only))
}
paper_table <- function(name, ...) {
  return(writeit::word_table(name, ..., path = values_file, blocks_file = blocks_file, blocks_only = blocks_only))
}
```

The text then takes a number with `number("exclusions")`, and a chunk of
its own writes a table with
`paper_table("tab_1_characteristics", caption = "**Table 1.** The groups.")`.
Make the checklists after `render_built()`:

``` r
writeit::make_checklists(
  "manuscript/built/v001_m01",
  blocks_file = "manuscript/blocks.R",
  blocks_values = "results/v001/real/blocks.qs2",
  blocks_only = TRUE
)
```

Before the import, the same draft MAY read `fake/`. `blocks_only = TRUE`
works there too, and writeit still compares a `results.qs2` that is
there. After the import, run
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
and change these lines:

- In the first chunk of each `.qmd` file, `results/v001/fake/blocks.qs2`
  becomes `results/v001/real/blocks.qs2`.
- In the path of each figure, `../fake_data_fig_1_outcome.png` becomes
  `../fig_1_outcome.png`.
- In the calls of `render_built()` and `make_checklists()`,
  `results/v001/fake/` becomes `results/v001/real/`.

#### Big blocks

Each number of a block makes the pages longer. A grid of 2,400 rows with
one estimate in each row gave 58 pages of text, or 237 lines of hex.
[`pbn::show_blocks()`](https://www.rwhite.no/pbn/reference/show_blocks.md)
and
[`pbn::export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
print a line that starts with `Warning:` for each block with more than
`max_numbers` numbers, 1000 by default.
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
prints it before the first page, where
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
ignores it. Make such a block smaller in one of two ways:

- Return a coarser grid from the block function, for example 60 points
  of a curve in the place of 300.
- Give the block `digits`, for example
  `writeit::block(fn, format = "ci", digits = 4)`. writeit then rounds
  each double column of the raw value to 4 significant digits before it
  saves, prints, exports or draws it. Rounded numbers compress well, so
  `hex = TRUE` then prints fewer lines.

pbn does not check the numbers of a block for disclosure. A small count,
such as one person with an attribute, MAY leave the server. A
combination of attributes that identifies a person MUST NOT. The person
who exports the blocks judges the combinations.

A figure of the data of each person, such as a density, needs a block
that returns counts. `writeit::bin_counts(x, breaks)` gives the count
and the density of each bin.
