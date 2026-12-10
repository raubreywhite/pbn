# Draw the block figures of a version from its blocks

`make_figures()` draws each block figure, see
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md), from the
raw values that
[`read_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
returns, and writes the raw value of each such block as a sheet of
`data_behind_figures.xlsx`.

## Usage

``` r
make_figures(version = NULL, home = NULL)
```

## Arguments

- version:

  The version, for example `"v01"`. The default `NULL` is the version of
  the last
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  in this R session.

- home:

  The project folder. The default `NULL` is the folder of the last
  [`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
  in this R session.

## Value

Invisibly, the paths of the files that it wrote, relative to the project
folder. `character(0)` when no block has a figure.

## Details

Call it on this computer after
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
then call
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md).
It needs
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
of `version` in this R session, because the figures come from the
functions folder.

For real values it writes into `<version>_results/real/output/`. In a
one-file version, see
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
only `make_figures()` writes the folders `output/` and
`output_fake_data/` of `real/`, and it deletes both first. In another
project,
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
writes the folder, and `make_figures()` replaces only its own files and
sheets there.

Without `<version>_results/real/blocks.qs2`, or when that file is marked
fake, the values are fake.
[`read_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
then gives a warning, and `make_figures()` writes into
`output_fake_data/` beside the `blocks.qs2` that it read. Each name
there starts with `fake_data_`, and each figure carries the label "FAKE
DATA", as in
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).

The file of each figure is `<name>.pdf`, and `<name>.png` with
`formats = "png"` of
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md). When a
block figure stops, or does not return a ggplot, `make_figures()` stops,
and the error names the figure and the block.

## See also

[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
[`vignette("pbn")`](https://www.rwhite.no/pbn/articles/pbn.md).

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`render_built()`](https://www.rwhite.no/pbn/reference/render_built.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md),
[`table_sheet()`](https://www.rwhite.no/pbn/reference/table_sheet.md)
