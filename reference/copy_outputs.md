# Copy the real output of a version into its built manuscript folder

`copy_outputs()` copies each file of `<version>_results/real/output/`
into `manuscript/built/<version>/`, so the built manuscript is next to
its figures and tables. It also deletes each file there with an output
name that is not in the output folder now, so a removed figure does not
stay.

## Usage

``` r
copy_outputs(version, home = ".")
```

## Arguments

- version:

  The version, such as `"v01"`.

- home:

  The top folder of the project. The default `"."` is the working
  directory.

## Value

The paths of the copies in `manuscript/built/<version>/`, invisibly. It
creates that folder when it is missing. It stops when the output folder
is missing or holds no file. In a one-file version, see
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
only
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md)
writes that folder, after
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md).
There, without it, `copy_outputs()` prints the steps to run and returns
`character(0)` invisibly, so the run script on fake data ends.

## Details

Call it in `<version>_run.R` after
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
A manuscript in `manuscript/built/<version>/` then reads a figure such
as `fig_1_gap.png` from its own folder. The rule `built_outputs_current`
of
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
fails a run script without the call, and a copy that is missing,
different or stale.

An output name is a name that the rule `display_numbering` allows in an
output folder: `fig_N_<name>`, `fig_sN_<name>`, `fig_edN_<name>`,
`tables.xlsx`, `data_behind_figures.xlsx`, `<key>_<name>_external.txt`
and `nonum_<name>`. From the set `house_2026_12_12`, the rule
`no_nonum_outputs` fails each output `nonum_<name>`. `copy_outputs()`
still copies it. `copy_outputs()` deletes no file with another name,
such as `manuscript.qmd`. A file with an output name in
`manuscript/built/<version>/` belongs to `copy_outputs()`: do not put
one there by hand.

## See also

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`render_built()`](https://www.rwhite.no/pbn/reference/render_built.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md),
[`table_sheet()`](https://www.rwhite.no/pbn/reference/table_sheet.md)

## Examples

``` r
home <- tempfile()
dir.create(file.path(home, "v01_results", "real", "output"), recursive = TRUE)
writeLines("x", file.path(home, "v01_results", "real", "output", "nonum_n.txt"))
copy_outputs("v01", home = home)
list.files(file.path(home, "manuscript", "built", "v01"))
#> [1] "nonum_n.txt"
unlink(home, recursive = TRUE)
```
