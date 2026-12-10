# Draw a fitted path diagram as rounded boxes and labelled arrows

`plot_path_model()` draws a fitted path model: one rounded box for each
variable, and one arrow with its estimate for each path. For a causal
diagram with no estimates, use
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md).

## Usage

``` r
plot_path_model(
  nodes,
  edges,
  box_width = 0.85,
  box_height = 0.32,
  corner = 0.1,
  text_size = 4.4,
  label_size = 3.6,
  xlim = NULL,
  ylim = NULL,
  arrow_length = 9,
  arrow_linewidth = 0.6,
  base_size = 13
)
```

## Arguments

- nodes:

  A data.frame with one row for each box. The column `id` is a unique
  name, `x` and `y` are the centre of the box and `label` is its text.
  The optional column `h` is the half height of each box, and replaces
  `box_height` for that box.

- edges:

  A data.frame with one row for each arrow. The columns `from` and `to`
  are values of `nodes$id`. The column `label` is the estimate of the
  arrow, and MUST NOT be NA or empty. The optional columns `label_x` and
  `label_y` give the position of the text, and `hjust` and `vjust` its
  justification. Without them, the text is centred on the midpoint of
  the arrow. With the optional column `title`, ggtext draws the title in
  bold on the first line and `label` below it. A title can hold
  markdown, and a `&`, `<` or `*` in `label` prints as itself. An NA or
  blank title gives no title line.

- box_width:

  The half width of a box, in the units of `x`.

- box_height:

  The half height of a box, in the units of `y`.

- corner:

  The radius of the round corner of a box.

- text_size:

  The size of the box text in mm, as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).

- label_size:

  The size of the arrow text in mm, as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).

- xlim, ylim:

  The limits of the plot. `NULL` gives the range of the boxes plus 0.2
  on each side. An arrow text outside the limits is cut.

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
MUST be a number. Each box has the fill `#EAF1F8`, and the figure has no
legend.

## See also

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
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
    label = c("Exposure", "Mediator", "Outcome")
  )
  edges <- data.frame(
    from = c("a", "m", "a"),
    to = c("m", "y", "y"),
    label = c("0.50 (0.10 to 0.90)", "0.20 (0.05 to 0.35)", "0.10")
  )
  q <- plot_path_model(nodes, edges, ylim = c(-0.8, 2.2))
}
```
