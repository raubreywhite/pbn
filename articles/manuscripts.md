# Manuscripts in a pbn project

**FAKE DATA**

This article is for the person who turns the results into a paper. It
uses the project of [Get started with
pbn](https://www.rwhite.no/pbn/articles/pbn.md) after the first run.
`home` is the folder of that project, and `root` is the folder above it.
`new_home` is the project of [“Creating a
project”](https://www.rwhite.no/pbn/articles/pbn.html#creating-a-project).

## The figures and the tables

`manuscript/blocks.R` declares each figure and each table of the paper,
and each number of its text. It assigns one list `blocks`. Each element
is a
[`writeit::block()`](https://www.rwhite.no/writeit/reference/block.html),
from the package [writeit](https://www.rwhite.no/writeit/). Its first
argument is a function of the results that returns a data.frame of raw
numbers:

``` r
draw_outcome <- function(x) {
  return(
    ggplot2::ggplot(x, ggplot2::aes(x = group, y = pct)) +
      ggplot2::geom_col(width = 0.6, fill = "grey40") +
      ggplot2::expand_limits(y = 0) +
      ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.01))) +
      ggplot2::labs(x = "Group", y = "With the outcome (%)") +
      ggplot2::theme_classic(base_size = 13)
  )
}

blocks <- list(
  outcome = writeit::block(
    function(results) {
      t1 <- results$table1
      t1 <- t1[t1$var == "outcome" & t1$grp != "All", ]
      return(data.frame(group = t1$grp, pct = t1$pct))
    },
    figure = writeit::figure("fig_1_outcome", draw_outcome, width = 5, height = 4, formats = "png")
  ),
  characteristics = writeit::block(
    function(results) {
      t1 <- results$table1
      return(data.frame(
        variable = t1$var, group = t1$grp, n = t1$n,
        events = t1$events, pct = t1$pct, mean = t1$mean, sd = t1$sd
      ))
    },
    format = "table1_cells",
    table = writeit::table_sheet("tab_1_characteristics")
  ),
  exclusions = writeit::block(
    function(results) {
      e <- results$exclusions
      return(data.frame(n = e$n_after[nrow(e)], total = e$n_before[1]))
    },
    format = "n_pct"
  ),
  odds_ratio = writeit::block(
    function(results) {
      m <- results$models
      return(data.frame(est = exp(m$estimate), lo = exp(m$lower), hi = exp(m$upper)))
    },
    format = "or_90"
  )
)
```

`format` names the function that turns the numbers into text. writeit
has house formatters such as `n_pct`. A project formatter goes in
`manuscript/formatters.R`. This project needs two, because the house
formatter `ci` prints a 95% interval and `CFG$level` is 0.9:

``` r
table1_cells <- function(x) {
  value <- ifelse(
    is.na(x$events),
    sprintf("%.1f (%.1f)", x$mean, x$sd),
    sprintf("%.0f (%.1f%%)", x$events, x$pct)
  )
  return(data.frame(variable = x$variable, group = x$group, n = sprintf("%.0f", x$n), value = value))
}

or_90 <- function(x) {
  return(sprintf(
    "Odds ratio of group b against a, adjusted for x: %.2f (90%% CI %.2f to %.2f)",
    x$est, x$lo, x$hi
  ))
}
```

These rules apply to `blocks.R`:

- A definition that only the drawings use MUST have a name that starts
  with `draw_`. A change of it makes the figures old and no number.
- A block function MUST name the package of each function that it calls.
  It MAY call the functions and the constants of `v001_functions/`, such
  as `CFG`.
- A block reads one results file, `results.qs2`, and never the kinds of
  `gitexclude`. A block of a scenario with more than 1 simulation reads
  simulation 1.
- A block MUST work on the results of each fake scenario too, because
  each run makes the blocks of each scenario.

[`?writeit::block`](https://www.rwhite.no/writeit/reference/block.html)
and
[`?writeit::blocks_stamp`](https://www.rwhite.no/writeit/reference/blocks_stamp.html)
give the whole shape of the file.

## The results

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
wrote one results object for each scenario and simulation. Each scenario
has one `results.qs2`, and `blocks.qs2` with the raw values of the
blocks. A fake scenario also has `check.csv`, the table of its
assertions. For more than 1 simulation, `results.qs2` holds the
simulations stacked. The results of each simulation are in
`sims_gitexclude/`. git tracks `real/`, `run.md` and `scenarios.csv`,
and no result of a fake scenario. `run.md` shows the assertions of the
last run in a clone too. Here `sim_<kkkk>` stands for the 140
simulations:

``` r
files <- list.files(file.path(home, "results/v001"), recursive = TRUE)
unique(sub("sim_[0-9]{4}", "sim_<kkkk>", files))
#>  [1] "confounded/blocks.qs2"                               
#>  [2] "confounded/check.csv"                                
#>  [3] "confounded/results_gitexclude.qs2"                   
#>  [4] "confounded/results.qs2"                              
#>  [5] "confounded/sims_gitexclude/sim_<kkkk>_gitexclude.qs2"
#>  [6] "confounded/sims_gitexclude/sim_<kkkk>.qs2"           
#>  [7] "fake/blocks.qs2"                                     
#>  [8] "fake/output.drawn.tsv"                               
#>  [9] "fake/output/fake_data_data_behind_figures.xlsx"      
#> [10] "fake/output/fake_data_fig_1_outcome.png"             
#> [11] "fake/output/fake_data_tables.xlsx"                   
#> [12] "fake/results_gitexclude.qs2"                         
#> [13] "fake/results.qs2"                                    
#> [14] "known/blocks.qs2"                                    
#> [15] "known/check.csv"                                     
#> [16] "known/output.drawn.tsv"                              
#> [17] "known/output/fake_data_data_behind_figures.xlsx"     
#> [18] "known/output/fake_data_fig_1_outcome.png"            
#> [19] "known/output/fake_data_tables.xlsx"                  
#> [20] "known/results_gitexclude.qs2"                        
#> [21] "known/results.qs2"                                   
#> [22] "null/blocks.qs2"                                     
#> [23] "null/check.csv"                                      
#> [24] "null/results_gitexclude.qs2"                         
#> [25] "null/results.qs2"                                    
#> [26] "null/sims_gitexclude/sim_<kkkk>_gitexclude.qs2"      
#> [27] "null/sims_gitexclude/sim_<kkkk>.qs2"                 
#> [28] "run.md"                                              
#> [29] "scenarios.csv"
```

This project is a one-file project: `v001_run.R` gives `one_file_home`,
see [“Running on an air-gapped
server”](https://www.rwhite.no/pbn/articles/air-gapped-server.md). So
the scenario `real` of this computer is in `results/v001/fake/`, and its
manifest has `fake = TRUE`. `results/v001/real/` holds only the real
results that come back from the server. Only
[`pbn::import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md)
writes there, see [“Running on an air-gapped
server”](https://www.rwhite.no/pbn/articles/air-gapped-server.md). In a
project that is not one-file, `real` is in `results/v001/real/`.
[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md),
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
and
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
find the folder themselves.

`fake/` stands in for the real results. It is not one of the fake
scenarios, which have planted effects and an `expect_` function, so
[`pbn::scenarios()`](https://www.rwhite.no/pbn/reference/scenarios.md)
refuses the name `fake`.

A results object is a named list. The first element is `manifest`, and
the second is `exclusions`, the exclusion table of the cohort. Then
comes one element for each analysis kind. The data.frames of one kind
are row-bound, with the extra dimension `adjust` as the first column.
[`?save_results`](https://www.rwhite.no/pbn/reference/save_results.md)
gives the rules.

``` r
res <- pbn::read_results("v001", home = home)
names(res)
#> [1] "manifest"   "exclusions" "table1"     "models"     "predicted"
res$exclusions
#>   data            step n_before n_excluded n_after
#> 1    d missing outcome      400         12     388
res$models
#>   adjust    term estimate        se     lower     upper
#> 1      x group b 0.560694 0.2267864 0.1876635 0.9337245
```

[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
reads the real results by default. With `scenario`, it reads the results
of a fake scenario, and with `sim` one simulation from
`sims_gitexclude/`. A clone of the repository has no such file, so
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
with `sim` then stops and says how to make the file. The stacked results
of `confounded` have a first column `sim`:

``` r
confounded <- pbn::read_results("v001", scenario = "confounded", home = home)
head(confounded$models, 3)
#>   sim adjust    term  estimate        se      lower     upper
#> 1   1      x group b 0.6138863 0.2640282  0.1795986 1.0481741
#> 2   2      x group b 0.1540285 0.2794747 -0.3056665 0.6137234
#> 3   3      x group b 0.6156965 0.2775615  0.1591484 1.0722446
```

[`writeit::write_results()`](https://www.rwhite.no/writeit/reference/write_results.html)
writes each results file with its manifest, which records where the
results come from. It holds the date, the scenario and the simulation.
It also holds the versions of R and of the packages of this R session
and of the workers. `fake` is `TRUE` for each fake scenario, and for
real results from fake real data. `source_md5` holds the md5 of each
file in `v001_functions/`. No file of `manuscript/` is there, so a
change of a figure keeps the results current. `run_script_md5` holds the
md5 of `v001_run.R` without the paths of the server and the two
commented lines. So a run script that gains them keeps its results
current.
[`?initialize_project`](https://www.rwhite.no/pbn/reference/initialize_project.md)
gives the rule. For the real data, `data_files` holds the name, the
size, the modification time and the md5 of each data file. The name is
`<folder>/<path in the folder>`, for example `main/d.csv`. It never
holds the path of a folder. So the same files in another place give the
same results, when the copy keeps the modification times. A copy with
new times looks like changed data, and the cache computes the data
again. For a fake scenario, `fake_md5` holds the md5 of the code of the
data steps and of each function of `v001_functions/` that they call.
`n_rows_data` holds the number of rows of the data after the exclusions.

``` r
str(res$manifest[c("scenario", "sim", "sims", "data_files", "n_rows_data", "n_rows_before_exclusions", "analyses")])
#> List of 7
#>  $ scenario                : chr "real"
#>  $ sim                     : int 1
#>  $ sims                    : int 1
#>  $ data_files              :'data.frame':    1 obs. of  4 variables:
#>   ..$ file : chr "main/d.csv"
#>   ..$ size : num 4266
#>   ..$ mtime: num 1.8e+09
#>   ..$ md5  : chr "179004ea822c9ea08e7772775a477930"
#>  $ n_rows_data             : Named int 388
#>   ..- attr(*, "names")= chr "d"
#>  $ n_rows_before_exclusions: Named int 400
#>   ..- attr(*, "names")= chr "d"
#>  $ analyses                :'data.frame':    3 obs. of  3 variables:
#>   ..$ analysis: chr [1:3] "table1" "models" "predicted"
#>   ..$ control : logi [1:3] FALSE FALSE FALSE
#>   ..$ file    : chr [1:3] "results.qs2" "results.qs2" "results_gitexclude.qs2"
```

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
checks each results object with
[`writeit::check_results()`](https://www.rwhite.no/writeit/reference/check_results.html)
and with the rules of pbn on the manifest before it writes anything. It
stops on a fitted model or a function in the results. It also stops on a
table with one row for each row of the data, before or after the
exclusions. That check compares sizes only, so check the small groups by
hand. A copy of the data with one row less passes.

### Results with data for each person

The real results file goes to git, so it MUST NOT hold one row for each
person. Some results do: fitted models, the imputations, or the
predicted risk of `predict_risk()`.
`save_results(gitexclude = "predicted")` writes that kind to
`results_gitexclude.qs2`, beside `results.qs2`, and to
`sim_<kkkk>_gitexclude.qs2` for each simulation. The line `*gitexclude*`
of `.gitignore` keeps that file out of git.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
reads both files and returns one list:

``` r
list.files(file.path(home, "results/v001", "fake"))
#> [1] "blocks.qs2"             "output"                 "output.drawn.tsv"      
#> [4] "results_gitexclude.qs2" "results.qs2"
nrow(res$predicted)
#> [1] 388
```

A coauthor who clones the repository has no `results_gitexclude.qs2`.
[`read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
then returns the other elements, with one warning:

``` r
private <- file.path(home, "results/v001", "fake", "results_gitexclude.qs2")
file.rename(private, file.path(root, "kept.qs2"))
#> [1] TRUE
names(pbn::read_results("v001", home = home))
#> Warning: The manifest names the analysis kinds predicted in
#> /tmp/Rtmpt8B2JY/pbn_get_started/project/results/v001/fake/results_gitexclude.qs2,
#> and that file is missing, for example in a clone of the repository.
#> read_results() returns the other elements.
#> [1] "manifest"   "exclusions" "table1"     "models"
file.rename(file.path(root, "kept.qs2"), private)
#> [1] TRUE
```

[`save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
and [`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) do
not check what the kinds in `gitexclude` hold, so `predicted` passes the
check of the rows of the data.
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) checks
only that `results_gitexclude.qs2` holds the kinds that the manifest
names. The rule `gitexclude_not_tracked` fails when git tracks a path
with `gitexclude` in its name.

## The output

`pbn::make_outputs(scenarios)` draws the blocks of `real` and of each
fake scenario with `output = TRUE`, with
[`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html).
The files go to `results/v001/<scenario>/output/`:

- `fig_1_outcome.png`, the figure of the block `outcome`.
- `data_behind_figures.xlsx`, with the raw numbers of each figure as one
  sheet.
- `tables.xlsx`, with the formatted value of each
  [`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html)
  as one sheet.

The name of each file of fake values starts with `fake_data_`, and each
such figure has the label “FAKE DATA”. This project is one-file, so on
this computer `real` is fake real data, and its files have the prefix
too:

``` r
files <- list.files(file.path(home, "results/v001"), recursive = TRUE)
grep("output/", files, value = TRUE)
#> [1] "fake/output/fake_data_data_behind_figures.xlsx" 
#> [2] "fake/output/fake_data_fig_1_outcome.png"        
#> [3] "fake/output/fake_data_tables.xlsx"              
#> [4] "known/output/fake_data_data_behind_figures.xlsx"
#> [5] "known/output/fake_data_fig_1_outcome.png"       
#> [6] "known/output/fake_data_tables.xlsx"
```

This is the figure of `known`:

![](manuscripts_files/figure-html/fake_data_fig_1_outcome.png)

After a change in `manuscript/`, call
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
without an argument in the project folder. It sources `v001_functions/`
again and draws again, without a run of the analysis. Here the bars get
another colour:

``` r
blocks_file <- file.path(home, "manuscript", "blocks.R")
results_file <- file.path(home, "results/v001", "fake", "results.qs2")
before <- tools::md5sum(c(results_file, png))
writeLines(sub("grey40", "steelblue", readLines(blocks_file), fixed = TRUE), blocks_file)
drawn <- withr::with_dir(home, pbn::make_outputs())
#> pbn: the output of the scenario "real" is in results/v001/fake/output/: 3 files.
#> pbn: the output of the scenario "known" is in results/v001/known/output/: 3 files.
tools::md5sum(c(results_file, png)) == before
#>                         /tmp/Rtmpt8B2JY/pbn_get_started/project/results/v001/fake/results.qs2 
#>                                                                                          TRUE 
#> /tmp/Rtmpt8B2JY/pbn_get_started/project/results/v001/known/output/fake_data_fig_1_outcome.png 
#>                                                                                         FALSE
```

The results file is the same, and the figure is new.
[`make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
also makes the raw values again when the code of a block changed. It
stops when a file of `v001_functions/` changed after the run, because
the results are then old.

To change the number of a figure or a table, run no analysis:

1.  Change the number in `manuscript/blocks.R`, in
    [`writeit::figure()`](https://www.rwhite.no/writeit/reference/figure.html)
    or
    [`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html).
    Keep the name after the number, such as `effect` in `tab_1_effect`.
2.  Run
    [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md).
3.  Correct the numbers in the `.qmd` files of the draft, also in the
    captions, and render the draft again.

The name shows which table it is. So after two tables swap their
numbers, a call of `word_table()` with an old name stops, and does not
show the other table.

The rule `fake_displays` fails a version whose blocks declare a figure
or a table when no scenario with fake data has output. Give one fake
scenario `output = TRUE`. The output in `fake/` of a one-file project
counts too.

The rule `fake_data_names` fails a file of fake values without the
prefix, and a file with the prefix in another folder. The locked rule
`no_nonum_outputs` fails each output name and each sheet name that
starts with `nonum_`.

## Manuscripts

pbn gives the results and the blocks, and
[writeit](https://www.rwhite.no/writeit/) builds the paper from them.
Its articles tell how: [Writing a
manuscript](https://www.rwhite.no/writeit/articles/writing-a-manuscript.html)
holds the rules and links to the others. In a pbn project, `pbn.yml`,
[`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
and
[`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
take the place of `writeit.yml`,
[`writeit::check_all()`](https://www.rwhite.no/writeit/reference/check_all.html)
and
[`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html)
in those articles. In the `manuscript.qmd` of [Set up the files of a
manuscript](https://www.rwhite.no/writeit/articles/set-up-the-files.html),
the first chunk holds the two paths once. Change
`../../../../results/v001/blocks.qs2` there to
`../../../../results/v001/real/blocks.qs2`, and use the block names of
the project’s own `manuscript/blocks.R`. Here `v001` is the version of
the analysis, and `blocks_file` stays as it is.

A draft is the folder `manuscript/built/vNNN_mKK/`: the version of the
analysis, and the number of the draft. Its `.qmd` files go in
`resources/`. The main file is `manuscript.qmd`: it gets double line
spacing and line numbers in Word, and no other file does. The `.qmd`
files take each number from the blocks, for example in inline R code.
[`writeit::txt()`](https://www.rwhite.no/writeit/reference/txt.html)
formats one cell of a block:

``` r
writeit::txt(
  "exclusions",
  path = file.path(home, "results/v001", "fake", "blocks.qs2"),
  blocks_file = file.path(home, "manuscript", "blocks.R")
)
#> [1] "388 (97.0%)"
```

When the formatter of your own block returns more than one column,
`txt()` also needs the name of the column, such as `col = "value"`.

[`writeit::word_table()`](https://www.rwhite.no/writeit/reference/word_table.html)
writes each table of the draft, in an R chunk of its own. It takes the
name of a
[`writeit::table_sheet()`](https://www.rwhite.no/writeit/reference/table_sheet.html),
and each column of the formatted value MUST be text. In Word it gives a
finished table, and here a Markdown table of the same cells:

``` r
writeit::word_table(
  "tab_1_characteristics",
  caption = "**Table 1.** The outcome and x in each group.",
  group = "variable",
  path = file.path(home, "results/v001", "fake", "blocks.qs2"),
  blocks_file = file.path(home, "manuscript", "blocks.R")
)
```

**Table 1.** The outcome and x in each group.

| variable | group |   n |       value |
|:---------|:------|----:|------------:|
| outcome  | All   | 388 | 113 (29.1%) |
| outcome  | a     | 196 |  46 (23.5%) |
| outcome  | b     | 192 |  67 (34.9%) |
| x        | All   | 368 |  49.7 (9.8) |
| x        | a     | 188 |  50.0 (9.9) |
| x        | b     | 180 |  49.4 (9.7) |

The chunks here read `fake/` of this article. In the draft, write
`path = values_file, blocks_file = blocks_file`, the names of its first
chunk.

`render_built()` stops on a table from
[`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html) and on a
table that you type in Markdown.

A document that reads fake values starts with the line **FAKE DATA**.
This vignette starts with it, because the chunks above read fake values.

[`writeit::render_built()`](https://www.rwhite.no/writeit/reference/render_built.html)
copies the output into the draft, and renders each `.qmd` file:

``` r
writeit::render_built(
  "manuscript/built/v001_m01",
  blocks_file = "manuscript/blocks.R",
  blocks_values = "results/v001/real/blocks.qs2",
  output = "results/v001/real/output"
)
```

[`writeit::make_checklists()`](https://www.rwhite.no/writeit/reference/make_checklists.html)
takes the same folder, `blocks_file` and `blocks_values` as
`render_built()`, so also the `real/` path.

After
[`pbn::import_blocks()`](https://www.rwhite.no/pbn/reference/export_blocks.md),
the draft and `make_checklists()` also take `blocks_only = TRUE`, see
[“The draft on imported
blocks”](https://www.rwhite.no/pbn/articles/air-gapped-server.html#the-draft-on-imported-blocks).

A coauthor returns the edited draft as
`manuscript/manual/v001_m01_<INITIALS>.docx`, with the initials in upper
case. A second file of the same edit, such as the supporting
information, adds one word: `v001_m01_<INITIALS>_si.docx`. These rules
read the two folders, and
[`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints
the others:

- `draft_names` fails a Word file in `manuscript/manual/` with another
  name.
- `draft_current` fails the newest draft when the values, the code of
  the blocks or a file of the draft changed after its render.
- `real_values_used` fails a draft with fake values when the real values
  of its version are there.
- `display_numbering` fails a figure or a table of the output that the
  manuscript does not name, and the reverse.
- `display_names` fails a table whose headers or rows are out of the
  order that `pbn.yml` lists, such as
  `display_names: {names: {groups: [Unexposed, Exposed]}}` under
  `rules`. Without a list it finds nothing.
- `pointers_kept` compares the newest draft with the draft before. It
  fails a pointer such as “Table S2” that now names another table in the
  same sentence.
- `word_pages` and `word_pages_font` read the pages of each Word file of
  the newest draft in LibreOffice. They find a number of a table that is
  split over lines, a word outside the margins, a blank page, and two
  displays that follow each other on one page. Without LibreOffice and
  poppler-utils on the `PATH`, both rules give SKIP.
- `readme_and_changelog` fails a draft without its section `## vNNN_mKK`
  in `CHANGELOG.md`, and a file in `manuscript/manual/` that neither
  `README.md` nor `CHANGELOG.md` names.

pbn has no tool that shows the tracked changes between two Word
manuscripts.

### The sections and the word limits of a draft

The `pbn.yml` of a new project lists the sections of the manuscript and
of the statistical analysis plan (SAP). This is the file that
[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
wrote in the section [“Creating a
project”](https://www.rwhite.no/pbn/articles/pbn.html#creating-a-project):

``` r
cat(readLines(file.path(new_home, "pbn.yml")), sep = "\n")
#> extends: pbn_2026_12_22
#> 
#> rules:
#>   # pbn::check_all() checks that each document of the newest draft has these sections, in
#>   # this order, each with text and at most `max` words. Headings do not count. The limits are
#>   # a start: change them for the journal. A line without `max` has no limit. `total: 5000`
#>   # beside the first `sections` of a document limits the sum of its sections.
#>   document_sections:
#>     documents:
#>       manuscript:
#>         sections:
#>           Abstract: {max: 250}
#>           Introduction: {max: 500}
#>           Methods:
#>             max: 1000
#>             sections:
#>               Study population:
#>               Statistical analysis:
#>           Results: {max: 1000}
#>           Discussion:
#>             max: 1200
#>             sections:
#>               Strengths and limitations:
#>       sap:
#>         sections:
#>           Background and objectives:
#>           Data sources:
#>           Study population:
#>           Exposure:
#>           Outcomes:
#>           Covariates:
#>           Statistical analysis:
#>             sections:
#>               Missing data:
#>               Subgroups:
#>               Sensitivity analyses:
```

The keys `manuscript` and `sap` are the names of `manuscript.qmd` and
`sap.qmd` without the extension. The rule `document_sections` of
[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) reads
the newest draft. It fails a listed section that is missing, is there
twice, has no text, is out of order or has more words than `max`.

- To change a limit, change the number after `max`. A section without
  `max` has no limit.
- To add a section, write its heading on a line of its own, at its place
  in the order. End the line with a colon.
- To remove a section, delete its line and the lines below it that
  belong to it. A section that the list does not name is allowed, and
  its words count for the section above it.

[`check_all()`](https://www.rwhite.no/pbn/reference/check_all.md) prints
one line with the number of words of each listed section, and its limit.
The words of a heading do not count. This is the line of a short made-up
draft:

    #> PASS  document_sections  manuscript: Abstract 4 of 250, Introduction 4 of 500, Methods 13 of 1000, Methods > Study population 6, Methods > Statistical analysis 7, Results 4 of 1000, Discussion 8 of 1200, Discussion > Strengths and limitations 5; no sap in the draft

Each FAIL line names a section and its fault. The first one of a
document also gives the counts.
[`?writeit::writeit_rules`](https://www.rwhite.no/writeit/reference/writeit_rules.html)
says which words count.
