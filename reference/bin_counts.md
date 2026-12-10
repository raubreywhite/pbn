# Count the values of each bin, for a block figure of the data of each person

`bin_counts()` turns a numeric vector, such as the values of each
person, into counts by bin. A block returns the counts, and its
[`figure()`](https://www.rwhite.no/pbn/reference/figure.md) draws them
as a histogram or a density. So the figure leaves a server as aggregate
numbers.

## Usage

``` r
bin_counts(x, breaks)
```

## Arguments

- x:

  A numeric vector. `NA` values are dropped.

- breaks:

  The limits of the bins, a sorted numeric vector of 2 or more distinct
  numbers.

## Value

A data.frame with one row for each bin, and the columns `lo`, `hi`, `n`
(integer) and `density`.

## Details

Each bin holds the values from its lower limit, and below its upper
limit. The last bin holds its upper limit too. `density` is the count
over the count of all values times the width of the bin, so the area of
the bins is 1. It stops when a value is outside the breaks.

`bin_counts()` does not hide or merge a small count. A count of one
person MAY leave the server. A combination of attributes that identifies
a person MUST NOT, and the person who exports the blocks judges that.

## See also

[`figure()`](https://www.rwhite.no/pbn/reference/figure.md).

Other output:
[`copy_outputs()`](https://www.rwhite.no/pbn/reference/copy_outputs.md),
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
bin_counts(c(1.2, 2.5, 2.7, 3.9), breaks = 1:4)
#>   lo hi n density
#> 1  1  2 1    0.25
#> 2  2  3 2    0.50
#> 3  3  4 1    0.25
```
