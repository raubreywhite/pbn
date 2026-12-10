# Declare the table of a block

`table_sheet()` declares that the formatted value of one
[`block()`](https://www.rwhite.no/pbn/reference/block.md) is a table of
the manuscript. Give it as the argument `table` of
[`block()`](https://www.rwhite.no/pbn/reference/block.md).

## Usage

``` r
table_sheet(name)
```

## Arguments

- name:

  The name of the sheet of `tables.xlsx`, as the rule
  `display_numbering` of
  [`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
  needs it: `tab_N`, `tab_sN` or `tab_edN`.

## Value

An object of the class `pbn_table`: a list with `name`.

## Details

A block table is the way to take a table off a server, such as TSD, as
numbers, as [`figure()`](https://www.rwhite.no/pbn/reference/figure.md)
does for a figure.
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
on the server and
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md)
on this computer write the formatted value of the block, the value of
its formatter, as the sheet `name` of `tables.xlsx` in the output
folder. The formatter MUST return a data.frame. They add the sheet to
the `tables.xlsx` of the output function when there is one, and
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
stops on a sheet of the same name.

In `blocks.R`, `name` MUST be one string in the call, so that
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
reads it without running code.

## See also

[`block()`](https://www.rwhite.no/pbn/reference/block.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md).

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`render_built()`](https://www.rwhite.no/pbn/reference/render_built.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md)
