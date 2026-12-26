# AGENTS.md

Before you write code, run `Rscript -e 'pbn::rules()'`, and before you report, run `Rscript -e 'pbn::check_all()'`. Each finding names its fix.

Before you change code, read the section of your task in the newest `docs/pbn-*/` or `docs/writeit-*/`. A person commits them after an update. Without them: https://www.rwhite.no/pbn/, https://www.rwhite.no/writeit/.

| Task | Section |
|---|---|
| Data, fake scenarios | `pbn-*/pbn.md`: "The data steps". `pbn-*/check-on-fake-data.md`: "Traps in simulated data" |
| Analyses, assertions | `pbn-*/pbn.md`: "The analyses and the controls". `pbn-*/check-on-fake-data.md`: "The checks" |
| Figures, tables | `pbn-*/manuscripts.md`: "The figures and the tables". `writeit-*/methods-results-and-displays.md`: "Displays" |
| Text | `writeit-*/writing-a-manuscript.md`: "The fixed rules". `writeit-*/prose-patterns.md`: "Prose patterns" |
| Drafts | `pbn-*/manuscripts.md`: "Manuscripts". `writeit-*/build-and-check-a-draft.md`: "Check the draft" |
| Server run | `pbn-*/air-gapped-server.md`: "Running on an air-gapped server" |

Before you start, run `git pull`. Then run `pbn::verify("vNNN")` on the newest version, so you know which findings were there before you. Run it again after a change of the analysis, until the verdict is PASS.

## What a person decides

- The fake scenarios and their expected values. An agent proposes them, and they count after a person confirms them. A later change to an expected value in an `expect_` function, or a new or a removed fake scenario, goes to that person.
- A change to `pbn.yml`, or to `manuscript/display.md`, the display plan.
- When to freeze a version, and when to start a new one.
- Whether a PASS without the scenario `real` is enough. Such a PASS covers the fake scenarios only.
- The content of `results/vNNN/real/`: the real results that come back from the server, and nothing else. In a one-file project, that is `export_blocks.txt`, which a person saves, and the `blocks.qs2` and `session_info.txt` that `pbn::import_blocks()` writes from it.
- A change to a file that is already in `manuscript/manual/`. An edit of the draft `manuscript/built/vNNN_mKK/` is a new file `manuscript/manual/vNNN_mKK_<INITIALS>.docx`, with the initials of the person who edited it.

## The fake scenarios

- Start with three: `known` (a planted effect), `null` (no effect), and one with the bias that the design must handle, such as `confounded`. Add a scenario only for a risk that these do not cover, such as missing data or a rare outcome. A descriptive study has no effect to plant: plant its shares and means.
- Take each expected value from the code that makes the fake data, never from the result of the analysis.
- Put each `expect_` function in `expect.R` or `expect_*.R` of `vNNN_functions/`. The analysis cannot see these files.
- Give each analysis kind an assertion on its estimate. A check of the rows, the names or the sign is not enough. A kind without one needs a written reason in `pbn.yml`.
- Set the limit before you see the result, for example four Monte Carlo standard errors. When an assertion fails, look for the fault. Do not widen the limit.
- Break the formula on purpose, such as two swapped groups or a wrong denominator, and see the assertion fail.
- Keep the fake data small enough for a run of minutes, and large enough to find the error that matters.
- Draw the figures and tables of one fake scenario: `output = TRUE` in `CFG$scenarios`.

## Data and files

- Never print, copy or commit a row of a person. Code reads the data folder only through `pbn::folder()`.
- Choose the file by tense: `README.md` holds the present, `CHANGELOG.md` the past, and GitHub issues the future. Write no `TODO.md`, `ROADMAP.md` or other list of work to do in a file.
- When a change makes a sentence of `README.md` false, correct it in the same commit.
- Each change to an R script gets an entry in `CHANGELOG.md`, in the section `## vNNN` of its version. Each draft has a section `## vNNN_mKK`.
- Never edit `archive/`, which holds the old versions, or a frozen draft.
- `vNNN_functions/` holds the analysis only. After a change there or in `vNNN_run.R`, run `vNNN_run.R`. When the real results come from a server, a change in `vNNN_functions/` makes them old, also a change of an `expect_` function. So does a change in `vNNN_run.R`, with the few exceptions of `?pbn::initialize_project`, section "The md5 of the run script". Ask a person first.
- In a one-file project, `vNNN_run.R` gives `one_file_home` to `pbn::initialize_project()`. The run on this computer then writes the scenario `real` to `results/vNNN/fake/`. Its numbers are fake, and it is not one of the fake scenarios.

## The manuscript

- `manuscript/blocks.R` holds each figure and each table of the paper, and `manuscript/formatters.R` the formatters. In `blocks.R`, a definition that only the drawings use has a name that starts with `draw_`. After a change in `manuscript/`, run `pbn::make_outputs()`.
- To change the number of a figure or a table, run no analysis:
  1. Change the number in `manuscript/blocks.R`.
  2. Run `pbn::make_outputs()`.
  3. Correct the numbers in the `.qmd` files of the draft, also in the captions, and render the draft again.
- Labels are identifiers: the manuscript quotes figure labels, legend titles, panel tags and table headers. To change one, change the code, the README and the text in one commit.
- `manuscript/built/vNNN_mKK/` is one draft. Put its `.qmd` files in `resources/`, and build it with `writeit::render_built()`.

## Settled, do not reopen

Write here each decision, who took it, and the date. Agents do not reopen it.
