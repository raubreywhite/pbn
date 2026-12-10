# Draw a table of numbers under a figure with the same x scale

`panel_numbers()` draws a table of numbers as a ggplot, with a full
outline on each cell. Put it under a figure with the same `xlim` with
patchwork, so each column of the table stands under its x position.

## Usage

``` r
panel_numbers(d, xlim, header, corner, size, label_width = 150, base_size = 14)
```

## Arguments

- d:

  A data.frame with one row for each cell. The column `x` is the column
  of the cell, an integer from 1. The column `row` is its row, a factor
  with the bottom row as its first level. The column `label` is the text
  of the cell.

- xlim:

  The limits of the x scale, as in the figure above the table.

- header:

  The text of the header row, one string for each column of `d$x`, so
  `length(header)` MUST be `max(d$x)`.

- corner:

  The text of the cell left of the header row, above the row labels.

- size:

  The size of the text in mm, as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).
  For a text size in points, give `points / ggplot2::.pt`.

- label_width:

  The width in points of the column of row labels. It stands left of the
  panel, in the space of the y axis.

- base_size:

  The base size of
  [`ggplot2::theme_void()`](https://ggplot2.tidyverse.org/reference/ggtheme.html).

## Value

A ggplot.

## See also

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`render_built()`](https://www.rwhite.no/pbn/reference/render_built.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md),
[`table_sheet()`](https://www.rwhite.no/pbn/reference/table_sheet.md)

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  d <- data.frame(
    x = rep(1:3, times = 2),
    row = factor(rep(c("B", "A"), each = 3), levels = c("B", "A")),
    label = c("n = 10", "n = 12", "n = 9", "n = 20", "n = 18", "n = 21")
  )
  q <- panel_numbers(
    d,
    xlim = c(0.5, 3.5),
    header = c("Week 1", "Week 2", "Week 3"),
    corner = "Group",
    size = 10 / ggplot2::.pt
  )
}
```
