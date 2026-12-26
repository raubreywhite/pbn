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

The manual is five articles in `vignettes/`: `pbn.Rmd`, `check-on-fake-data.Rmd`, `change-verify-freeze.Rmd`, `manuscripts.Rmd` and `air-gapped-server.Rmd`. Each has one topic and at most 2,500 words. The set-up chunk of an article runs the chunks of the sections before it, with `vignettes/_build_project.R`. No package ships the articles as files. pkgdown writes `articles/<name>.md` for each article on the website, and pbn downloads these files into `docs/pbn-<version>/` of a project when the version in `news/index.md` of the website is the installed one. So an article reaches a project with the next version. The tests use a small website on the local computer, and never the internet.

## Licensing

This package is `MIT + file LICENSE`. `LICENSE` holds exactly two lines, `YEAR:` and `COPYRIGHT HOLDER:`. `DESCRIPTION` `Authors@R` names the same holder with `role = "cph"`. The copyright holder is Richard Aubrey White.
