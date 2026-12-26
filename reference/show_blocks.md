# Show the numbers of the manuscript, one block at a time

`show_blocks()` prints the index of the blocks of the real results, and
`show_block()` prints one page of one block. They are for a screen whose
numbers leave a server only as a screenshot.

## Usage

``` r
show_blocks(version = NULL, home = NULL, max_numbers = 1000)

show_block(k, page = 1, rows = 35, version = NULL, home = NULL)
```

## Arguments

- version:

  The version, for example `"v001"`. The default `NULL` is the version
  of the last
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  in this R session.

- home:

  The project folder. The default `NULL` is the folder of the last
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  in this R session.

- max_numbers:

  The most numbers of the raw value of one block without a warning, a
  whole number from 1. A number is a cell of a numeric column.

- k:

  The block, by its number in the index or by its name.

- page:

  The page of the block, a whole number from 1.

- rows:

  The rows of one page, a whole number from 1. The default 35 fits one
  screenshot.

## Value

`show_blocks()`: invisibly, a data.frame with the columns `block`,
`name`, `rows`, `pages` and `error`. `show_block()`: invisibly, the
whole value that it shows.

## Details

The file `manuscript/blocks.R` of the project declares the blocks with
[`writeit::block()`](https://www.rwhite.no/writeit/reference/block.html),
and
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
writes their raw values to `results/<version>/<scenario>/blocks.qs2`.
Both functions read that file for the scenario `"real"` with
[`writeit::read_blocks()`](https://www.rwhite.no/writeit/reference/read_blocks.html).
So they stop when the results or the code of the values changed after
it. Then run
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
They also stop where
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
stops, so on results whose assertions did not pass.

They call the formatter of the block on the raw value, and print the
formatted value. A formatter is a function of `manuscript/formatters.R`
or one of
[`writeit::house_formatters()`](https://www.rwhite.no/writeit/reference/house_formatters.html),
and the first wins. They print the raw value of a block without
`format`, such as a block with only a figure. A block with only a
[`writeit::external()`](https://www.rwhite.no/writeit/reference/external.html)
has no value, so it is not in the index.

`show_blocks()` prints the number, the name, the rows and the pages of
each block. For a formatter that stops, it prints the error in the place
of the rows, and goes on. After the list, it prints a line that starts
with `Warning:` for each block whose raw value holds more than
`max_numbers` numbers. Many numbers give many pages of
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md).
Make such a block smaller with the argument `digits` of
[`writeit::block()`](https://www.rwhite.no/writeit/reference/block.html)
or a coarser grid.

`show_block()` prints these lines:

1.  the number and the name of the block,

2.  the page, for example `page 2 of 4, rows 36 to 70 of 140`,

3.  the version and the date of the real run, for example
    `v001, run 2026-11-26`,

4.  the rows of the page,

5.  a warning that names the block and the width of its widest line,
    only when a printed line of the page is more than 270 characters
    wide.

So a screenshot shows its version and its run date.

Real results MAY come from fake real data, see `fake_real_data` of
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md).
Then `show_block()` prints the line `FAKE REAL DATA` between the first
two lines. `show_blocks()` prints it under its first line.

`show_block()` stops on a formatter that stops, and the error names the
block. During the call, the option `width` is 270 and the row names are
off. No option of R or of data.table cuts a row or a column, and a wide
table wraps its columns. Both functions set the options back at the end
of the call.

## See also

[`vignette("air-gapped-server")`](https://www.rwhite.no/pbn/articles/air-gapped-server.md),
"Running on an air-gapped server".

Other one file:
[`check_one_file()`](https://www.rwhite.no/pbn/reference/check_one_file.md),
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
