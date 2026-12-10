# Render the built manuscript of a version

`render_built()` renders each `.qmd` file of
`manuscript/built/<version>/resources/` with Quarto. It then moves each
`.docx` file that the render wrote to `manuscript/built/<version>/`, so
the top of that folder holds only what a reader opens.

## Usage

``` r
render_built(version, home = ".")
```

## Arguments

- version:

  The version, such as `"v02"`.

- home:

  The top folder of the project. The default `"."` is the working
  directory.

## Value

The paths of the moved `.docx` files, invisibly.

## Details

`render_built()` runs `quarto render <file>` for each `.qmd` file, in
name order, with `resources/` as the working directory. Quarto names the
output after the input. So after the render of `<stem>.qmd`,
`render_built()` moves `resources/<stem>.docx` to the top when it
exists, over a file of the same name. A `.docx` file without a `.qmd`
file of the same stem never moves, such as `reference.docx` or the Word
lock files `~$*`. The rendered `.md` files and the other outputs stay in
`resources/`.

The layout of `manuscript/built/<version>/` is then:

- at the top: the `.docx` files, the copies of
  [`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md)
  and the folder `resources/`.

- in `resources/`: everything else, such as the `.qmd` and `.md` files,
  `_setup.R`, `references.bib`, `reference.docx` and notes.

The rule `built_layout` of
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
fails another file at the top.
[`make_checklists()`](https://www.rwhite.no/pbn/reference/make_checklists.md)
reads each `<stem>.md` of `resources/` that has a `<stem>.qmd`.

`render_built()` stops when `resources/` is missing or holds no `.qmd`
file, and when `quarto` is not on the `PATH`. It also stops when a
render ends with a status other than 0. The `.docx` file of that render
does not move, and the files after it do not render.

## See also

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md),
[`table_sheet()`](https://www.rwhite.no/pbn/reference/table_sheet.md)

## Examples

``` r
if (FALSE) { # nzchar(Sys.which("quarto"))
home <- tempfile()
res <- file.path(home, "manuscript", "built", "v01", "resources")
dir.create(res, recursive = TRUE)
writeLines(
  c("---", "format: docx", "---", "", "A paper."),
  file.path(res, "paper.qmd")
)
render_built("v01", home = home)
list.files(file.path(home, "manuscript", "built", "v01"))
unlink(home, recursive = TRUE)
}
```
