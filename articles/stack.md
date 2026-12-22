# The packages: checkit, writeit, pbn and swereg

Four R packages take a study from its data to its paper. pbn and swereg
each run an analysis, and a project uses the one that fits its design.
checkit and writeit are below both.

| Package | What it does | What it gives a project | Use it when |
|----|----|----|----|
| [checkit](https://www.rwhite.no/checkit/) | Checks a folder of files against named rules. | The runner of the rules, the general rules on code and files, and the freeze of a version. | A package or a project needs rules that code enforces. |
| [writeit](https://www.rwhite.no/writeit/) | Defines the files between an analysis and its paper. | `results.qs2` with its manifest, `blocks.qs2` with its stamp, the figures, the tables, and the draft in Word. | The numbers of a paper come from R. |
| [pbn](https://www.rwhite.no/pbn/) | Runs one analysis on the real data and on fake data with expected values. | The layout, the run script, the scenarios, the run log, and the route through a server without a network. | One team analyses its data, and an AI agent writes code. |
| [swereg](https://github.com/papadopoulos-lab/swereg) | Builds and analyses cohorts from Swedish registers. | The data of each person over time, and target trial emulations of many exposures and outcomes. | The study uses the Swedish registers and emulates target trials. |

## How a pbn project uses them

A project loads pbn, and pbn calls the packages below it:

1.  [`pbn::save_results()`](https://www.rwhite.no/pbn/reference/save_results.md)
    writes each results file with
    [`writeit::write_results()`](https://www.rwhite.no/writeit/reference/write_results.html),
    and the raw numbers of the paper with
    [`writeit::make_blocks()`](https://www.rwhite.no/writeit/reference/make_blocks.html).
2.  [`pbn::make_outputs()`](https://www.rwhite.no/pbn/reference/make_outputs.md)
    draws the figures and the tables with
    [`writeit::draw_blocks()`](https://www.rwhite.no/writeit/reference/draw_blocks.html).
3.  [`writeit::render_built()`](https://www.rwhite.no/writeit/reference/render_built.html)
    renders the draft. The project calls it itself.
4.  [`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
    runs the rules of pbn, of writeit and of checkit in one call of
    [`checkit::check_folder()`](https://www.rwhite.no/checkit/reference/check_folder.html).
5.  [`pbn::freeze_version()`](https://www.rwhite.no/pbn/reference/freeze_version.md)
    records the files of a version with
    [`checkit::freeze()`](https://www.rwhite.no/checkit/reference/freeze.html).

swereg writes its results file with
[`writeit::write_results()`](https://www.rwhite.no/writeit/reference/write_results.html)
too.

Each rule is in one package only. A rule on any folder of code is in
checkit. A rule on results, blocks or manuscripts is in writeit. A rule
on versions, scenarios or the run is in pbn.
[`pbn::rules()`](https://www.rwhite.no/pbn/reference/rules.md) prints
them all, under the name of their package.

## Where to start

- For a new analysis project, read [Get started with
  pbn](https://www.rwhite.no/pbn/articles/pbn.md).
- For a paper from existing results, read [Writing a
  manuscript](https://www.rwhite.no/writeit/articles/writing-a-manuscript.html).
