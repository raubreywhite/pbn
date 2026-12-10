# Declare the figure of a block

`figure()` declares a figure that is drawn from the raw value of one
[`block()`](https://www.rwhite.no/pbn/reference/block.md) only. Give it
as the argument `figure` of
[`block()`](https://www.rwhite.no/pbn/reference/block.md).

## Usage

``` r
figure(name, fn, width = 7, height = 5, formats = "pdf")
```

## Arguments

- name:

  The name of the figure, as the rule `display_numbering` of
  [`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
  needs it: `fig_N_<name>`, `fig_sN_<name>` or `fig_edN_<name>`, with
  lower-case letters, digits and `_` only, at most 31 characters. The
  file of the figure is `<name>.pdf`, and its sheet of
  `data_behind_figures.xlsx` is `<name>`.

- fn:

  A function of the raw value of the block, a data.frame. It returns a
  ggplot or a patchwork.

- width, height:

  The size of the figure in inches.

- formats:

  The files of the figure: `"pdf"`, `"png"` or both. A PNG has 300 dots
  per inch, for a document such as a Word file that cannot hold a PDF.
  The default is `"pdf"`.

## Value

An object of the class `pbn_figure`: a list with `name`, `fn`, `width`,
`height` and `formats`.

## Details

A block figure is the way to take a figure off a server, such as TSD,
where only aggregate numbers leave. The server runs the file of
[`to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md),
and
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
draws the figure there.
[`export_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
takes the raw value of the block off the server as text. On this
computer,
[`import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
reads the text into `blocks.qs2`, and
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md)
draws the same figure from it, with the same function. So no screenshot
is needed, and a new style of the figure needs no new run on the server.

`fn` MUST draw from its argument only, not from `results` or from a
file. Like a block function, it MUST name the package of each function
that it calls, for example
[`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html).

A figure of the data of each person, such as a density or a histogram,
becomes a block figure when the block returns counts, for example from
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md). A
figure that cannot be drawn from a block value stays a figure of the
output function of
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
The rule `figures_from_blocks` of the set `house_2026_12_03` warns on
such a figure, and `allow:` of `pbn.yml` lists it by its path.

In `blocks.R`, `name` MUST be one string in the call, so that
[`check_project()`](https://www.rwhite.no/pbn/reference/check_project.md)
reads it without running code:

    blocks <- list(
      "Figure 1" = pbn::block(
        function(results) results$estimates,
        format = "ci",
        figure = pbn::figure("fig_1_estimates", function(x) {
          ggplot2::ggplot(x, ggplot2::aes(x = term, y = est)) +
            ggplot2::geom_point()
        })
      )
    )

## See also

[`block()`](https://www.rwhite.no/pbn/reference/block.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`vignette("pbn")`](https://www.rwhite.no/pbn/articles/pbn.md), section
"Running on an air-gapped server".

Other output:
[`bin_counts()`](https://www.rwhite.no/pbn/reference/bin_counts.md),
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
[`make_figures()`](https://www.rwhite.no/pbn/reference/make_figures.md),
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md),
[`panel_numbers()`](https://www.rwhite.no/pbn/reference/panel_numbers.md),
[`plot_dag()`](https://www.rwhite.no/pbn/reference/plot_dag.md),
[`plot_path_model()`](https://www.rwhite.no/pbn/reference/plot_path_model.md),
[`render_built()`](https://www.rwhite.no/pbn/reference/render_built.md),
[`stamp_fake()`](https://www.rwhite.no/pbn/reference/stamp_fake.md),
[`table_sheet()`](https://www.rwhite.no/pbn/reference/table_sheet.md)
