# CLAUDE.md

Rules for agents that work in this repository.

## This repository is public

- Use fake data only, in tests, examples, documentation and commit messages.
- Do not write the name of a study, a coauthor, a data file or a variable from a real project.

## Nothing is kept for an old format

Record every change in `NEWS.md`. pbn has one rule set in `inst/rules/`, and a project whose `pbn.yml` names another set stops with a message that names it. pbn keeps no old set and no code path for one.

## Every check is proved in both directions

Each rule of pbn that `check_all()` runs and each check of a results file has one test with an input that must fail and one with an input that must pass. Tests that start a new R session need the package installed: run them with the package in a throwaway library.

## The manual in the package

After a change of `vignettes/pbn.Rmd`, install pbn and run `Rscript dev/make_docs.R`. It writes `inst/docs/pbn.md`, which pbn copies into each project. The test that compares the two runs in the repository only, and not in `R CMD check`.

## Licensing

This package is `MIT + file LICENSE`. `LICENSE` holds exactly two lines, `YEAR:` and `COPYRIGHT HOLDER:`. `DESCRIPTION` `Authors@R` names the same holder with `role = "cph"`. The copyright holder is Richard Aubrey White.
