# Draw a causal diagram (DAG) as rounded boxes and arrows

`plot_dag()` draws the assumptions of a causal model as rounded boxes,
arrows and one legend of the kinds of box. A DAG carries no estimates,
so for arrows with estimates use
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md).

## Usage

``` r
plot_dag(
  nodes,
  edges,
  kinds = c(main = "Exposure, mediator, outcome", adjusted = "Adjusted for", not_adjusted
    = "Not adjusted for", unmeasured = "Unmeasured"),
  box_width = 1.15,
  box_height = 0.42,
  corner = 0.1,
  text_size = 4,
  xlim = NULL,
  ylim = NULL,
  arrow_length = 8,
  arrow_linewidth = 0.5,
  base_size = 13
)
```

## Arguments

- nodes:

  A data.frame with one row for each box. The column `id` is a unique
  name, `x` and `y` are the centre of the box, `label` is its text and
  `kind` is one of `names(kinds)`. The optional column `h` is the half
  height of each box, and replaces `box_height` for that box.

- edges:

  A data.frame with one row for each arrow. The columns `from` and `to`
  are values of `nodes$id`. A column `label` gives an error. Zero rows
  draw the boxes and the legend with no arrow.

- kinds:

  A named vector of legend labels, in legend order. Each name MUST be
  one of the four house kinds:

  - `main`, with the fill `#EAF1F8`.

  - `adjusted`, with the fill `grey80`.

  - `not_adjusted`, with a white fill.

  - `unmeasured`, with a white fill and a dashed border.

- box_width:

  The half width of a box, in the units of `x`.

- box_height:

  The half height of a box, in the units of `y`.

- corner:

  The radius of the round corner of a box.

- text_size:

  The size of the box text in mm, as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).

- xlim, ylim:

  The limits of the plot. `NULL` gives the range of the boxes plus 0.2
  on each side.

- arrow_length:

  The length of an arrowhead in points.

- arrow_linewidth:

  The line width of an arrow.

- base_size:

  The base size of
  [`ggplot2::theme_void()`](https://ggplot2.tidyverse.org/reference/ggtheme.html).

## Value

A ggplot.

## Details

Each arrow runs on the line between two box centres, from the edge of
one box to the edge of the other. The two boxes of an arrow MUST NOT
overlap or touch. Each `nodes$id` MUST be unique, and each `x` and `y`
MUST be a number. An arrow from an `unmeasured` node is dashed. The
legend at the bottom shows the fill and the border of each kind that
`nodes$kind` uses, in the order of `kinds`.

## See also

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`render_built()`](https://www.rwhite.no/pbn/reference/render_built.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md),
[`table_sheet()`](https://www.rwhite.no/pbn/reference/table_sheet.md)

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  nodes <- data.frame(
    id = c("a", "m", "y"),
    x = c(0, 2.5, 5),
    y = c(0, 1.5, 0),
    label = c("Exposure", "Mediator", "Outcome"),
    kind = "main"
  )
  edges <- data.frame(from = c("a", "m", "a"), to = c("m", "y", "y"))
  q <- plot_dag(nodes, edges)
}
```
