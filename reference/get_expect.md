# Get the assertions of one scenario at the console

`get_expect()` returns the function `expect_<scenario>()` of the
project. The functions of `expect.R` and `expect_*.R` are not in the
workspace, so this is the way to call one by hand.

## Usage

``` r
get_expect(scenario)
```

## Arguments

- scenario:

  The scenario, for example `"known"`.

## Value

The function.

## Details

Call
[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md)
first. After a change of an assertion file, call it again.

    expect <- pbn::get_expect("known")
    expect(pbn::read_results("v001", scenario = "known"))

The functions and the constants of the assertion files are in
`environment(expect)`.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
stops on results with a failed assertion. Read such results with
`qs2::qs_read("results/v001/known/results.qs2")`.

## See also

[`initialize_project()`](https://www.rwhite.no/pbn/reference/initialize_project.md),
section The assertion files.

Other checks of fake scenarios:
[`expect_biased()`](https://www.rwhite.no/pbn/reference/expect_biased.md),
[`expect_recovers()`](https://www.rwhite.no/pbn/reference/expect_recovers.md)
