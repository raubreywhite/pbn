# AGENTS.md

Before you write code, run `Rscript -e 'pbn::rules()'`. It prints the rules this project is checked against.

This project uses the R package pbn. Read its manual before you change code: https://www.rwhite.no/pbn/articles/pbn.md.

Run `pbn::verify("vNN")` on the newest version before you change anything, so you know which findings were there before you. Run it again before you report, until the verdict is PASS. Each finding names its fix.

## What a person decides

- The fake scenarios and their expected values. An agent proposes them, and they count after a person confirms them. A later change to an expected value in an `expect_` function, or a new or a removed fake scenario, goes to that person.
- A change to `pbn.yml`.
- When to freeze a version, and when to start a new one.
- Whether a PASS without the scenario `real` is enough. Such a PASS covers the fake scenarios only.
- The content of `vNN_results/real/`: the real results that come back from the server, and nothing else. In a one-file project, that is `export_blocks.txt`, which a person saves, and the `blocks.qs2` and `session_info.txt` that `pbn::import_blocks()` writes from it.
- A change to a file that is already in `manuscript/manual/`. A hand edit is a new file `manuscript/manual/v(NN+1)_<INITIALS>.docx`, where NN is the version it starts from and INITIALS are those of the person responsible.

## Notes

- In a one-file project, the run on this computer writes the scenario `real` to `vNN_results/fake/`. A one-file project is one whose `vNN_run.R` gives `one_file_home` to `pbn::initialize_project()`.
- `fake/` stands in for the real results, and its numbers are fake. It is not one of the fake scenarios, which have planted effects.
- An agent saves its own draft as `manuscript/draft/vNN_<INITIALS>.docx`, and its supporting information as `manuscript/draft/vNN_<INITIALS>_si.docx`. NN is the version it starts from. A draft is outside the version counter.
- `manuscript/built/vNN/` holds the `.docx` files and the copies of `pbn::copy_outputs()` at its top, and the sources that `pbn::render_built()` renders in `resources/`.
