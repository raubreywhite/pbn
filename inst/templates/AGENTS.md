# AGENTS.md

Before you write code, run `Rscript -e 'pbn::rules()'`, and before you report, run `Rscript -e 'pbn::check_all()'`. The first prints the rules, and the second checks them. Each finding names its fix.

This project uses the R package pbn. Read its manual before you change code: https://www.rwhite.no/pbn/articles/pbn.md.

Run `pbn::verify("vNNN")` on the newest version before you change anything, so you know which findings were there before you. Run it again after a change of the analysis, until the verdict is PASS. `pbn::verify()` ends with the check of `pbn::check_all()`.

## What a person decides

- The fake scenarios and their expected values. An agent proposes them, and they count after a person confirms them. A later change to an expected value in an `expect_` function, or a new or a removed fake scenario, goes to that person.
- A change to `pbn.yml`.
- When to freeze a version, and when to start a new one.
- Whether a PASS without the scenario `real` is enough. Such a PASS covers the fake scenarios only.
- The content of `results/vNNN/real/`: the real results that come back from the server, and nothing else. In a one-file project, that is `export_blocks.txt`, which a person saves, and the `blocks.qs2` and `session_info.txt` that `pbn::import_blocks()` writes from it.
- A change to `manuscript/display.md`, the display plan.
- A change to a file that is already in `manuscript/manual/`. An edit of the draft `manuscript/built/vNNN_mKK/` is a new file `manuscript/manual/vNNN_mKK_<INITIALS>.docx`, where INITIALS are those of the person who edited it.

## Notes

- In a one-file project, the run on this computer writes the scenario `real` to `results/vNNN/fake/`. A one-file project is one whose `vNNN_run.R` gives `one_file_home` to `pbn::initialize_project()`.
- `fake/` stands in for the real results, and its numbers are fake. It is not one of the fake scenarios, which have planted effects.
- `vNNN_functions/` holds the analysis only. `manuscript/blocks.R` holds each figure and each table of the paper, and `manuscript/formatters.R` the formatters. In `blocks.R`, a definition that only the drawings use has a name that starts with `draw_`.
- After a change in `manuscript/`, run `pbn::make_outputs()`. After a change in `vNNN_functions/` or `vNNN_run.R`, run `vNNN_run.R`.
- To change the number of a figure or a table, run no analysis:
  1. Change the number in `manuscript/blocks.R`.
  2. Run `pbn::make_outputs()`.
  3. Correct the numbers in the `.qmd` files of the draft, also in the captions, and render the draft again.
- Each draft and each version has a section in `CHANGELOG.md`: `## vNNN_mKK` and `## vNNN`. An old version goes to `archive/`.
- `manuscript/built/vNNN_mKK/` is one draft. Put its `.qmd` files in `resources/`, and build it with `writeit::render_built()`. The article of writeit tells how: https://www.rwhite.no/writeit/articles/writing-a-manuscript.html.
