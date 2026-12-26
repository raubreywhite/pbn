# pbn

# pbn

**An R analysis framework built for AI agents.**

pbn (“paint by numbers”) is for analysis projects where an AI agent
writes code. The agent checks its own code with
[`pbn::verify()`](https://www.rwhite.no/pbn/reference/verify.md). Each
finding of a rule names its fix. pbn gives each project one layout and
rules that code enforces. The fake scenarios have expected values. They
run through the same code as the real data. A person confirms the
expected values.

## What pbn does

- **One way to do each thing.** One run script, up to four data steps,
  and [`pbn::folder()`](https://www.rwhite.no/pbn/reference/folder.md)
  for every path to the data.
- **Checks that name the fix.**
  [`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md)
  checks the project folder against the rules in `pbn.yml`. Checks
  between the data steps stop a run that breaks their contract, for
  example a step clean that drops rows. Each finding names the rule, the
  file and the fix.
- **Verification on fake data.** The real data is one scenario among
  fake ones with expected values. `expect_` functions check each fake
  scenario, and
  [`pbn::read_results()`](https://www.rwhite.no/pbn/reference/read_results.md)
  does not read the results of a fake scenario with a failed assertion.
  It also does not read the real results of a run that had a fake
  scenario with a failed assertion.
- **Records to review.** Each run writes `check.csv` with every
  assertion, a run log `run.md`, and a manifest with the md5 of the
  code. A person reviews these files as well as the changed lines.
- **An agent needs no real data.** It works on the code and the fake
  scenarios.
  [`pbn::to_one_file()`](https://www.rwhite.no/pbn/reference/to_one_file.md)
  writes the code of the analysis and of the blocks into one script, for
  a server without a network.

pbn runs on [checkit](https://www.rwhite.no/checkit/), which runs the
rules, and [writeit](https://www.rwhite.no/writeit/), which writes the
results, the figures and the paper. [The
packages](https://www.rwhite.no/pbn/articles/stack.html) says what each
one does.

## For an AI agent

Read <https://www.rwhite.no/pbn/articles/pbn.md> before you write or
change the run script of an analysis project. It is the first article of
the manual, in plain Markdown, and its first table names the article and
the section for each task. In a project, the newest `docs/pbn-*/` and
`docs/writeit-*/` hold each article of the two packages as one file. pbn
downloads them from the two websites, once for each version.
<https://www.rwhite.no/pbn/llms.txt> lists every other page.
[`pbn::create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
writes `AGENTS.md` from the template `inst/templates/AGENTS.md`. It
lists what to run before a report, and what a person decides.

## Installation

``` r
pak::pak("raubreywhite/pbn")
```

## Quick start

In an empty folder:

``` r
pbn::create_project(folders = c(main = "../data"))
pbn::verify("v001")
```

[`create_project()`](https://www.rwhite.no/pbn/reference/create_project.md)
writes a project at version v001 that passes
[`pbn::check_all()`](https://www.rwhite.no/pbn/reference/check_all.md).
Its run script runs the fake scenarios only, so `pbn::verify("v001")`
gives a PASS before code reads the real data. It stops, and writes
nothing, when one of its files exists. `pbn::new_version("v001")`
freezes v001 and starts v002.

pbn 2027.1.3 reads only projects in this layout. A project from an older
pbn needs pbn 2027.1.2 until its conversion.

## Start a new project with an agent

Copy this prompt to the agent. Fill in the folder and the study:

``` text
Set up a new R analysis project with the R package pbn, in this folder.
1. Read https://www.rwhite.no/pbn/articles/pbn.md, the first article of the manual of pbn, and the articles that its first table names for this work.
2. If pbn and cohort are not installed, install them with pak::pak(c("raubreywhite/pbn", "raubreywhite/cohort")).
3. Run pbn::create_project(folders = c(main = "<folder of the real data>")).
4. Do not open, copy or print the real data.
5. The study: <question, population, exposure, outcome>.
6. Replace the scenario `known`, `expect_known()` and `fit_risk_difference()` of the project with ones for this study. Write the data steps and the analyses. Write fake scenarios with expected values: one small scenario whose values a person can compute by hand, and for each estimate one fake scenario with many simulations (`sims`).
7. Keep `only` in the call `pbn::scenarios()` of v001_run.R until a person runs the real data.
8. Run pbn::verify("v001") until the verdict is PASS.
9. Then stop. List each fake scenario and its expected values, and wait for me to confirm them.
```

## Read next

- [Get started with pbn](https://www.rwhite.no/pbn/articles/pbn.html):
  the first article of the manual. It builds a small fake project file
  by file, and runs it. The manual has four more:
  - [Check an analysis on fake
    data](https://www.rwhite.no/pbn/articles/check-on-fake-data.html)
  - [Change, verify and
    freeze](https://www.rwhite.no/pbn/articles/change-verify-freeze.html)
  - [Manuscripts in a pbn
    project](https://www.rwhite.no/pbn/articles/manuscripts.html)
  - [Running on an air-gapped
    server](https://www.rwhite.no/pbn/articles/air-gapped-server.html)
- [pbn with AI agents](https://www.rwhite.no/pbn/articles/agents.html):
  the four layers of pbn, and three mistakes of an agent that pbn stops.
- [The packages](https://www.rwhite.no/pbn/articles/stack.html): what
  checkit, writeit, pbn and swereg each do.
- [Reference](https://www.rwhite.no/pbn/reference/index.html): every
  function. The help page of each function gives its rules.
