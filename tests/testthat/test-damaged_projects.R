# check_all() on a complete project, and one damage for each rule that left pbn for writeit
# or checkit. Each damage gives a finding of the rule that replaces it, at the level that
# the rule had in pbn or at a stricter one.

# One damage: `old`, the rule of pbn that failed it; `new`, the rule that fails it now;
# `path`, the path of the finding; and `damage`, a function of the project folder. `status`
# is the level of the rule.
damaged <- function(old, new, path, damage, status = "FAIL") {
  return(list(
    old = old,
    new = new,
    path = path,
    damage = damage,
    status = status
  ))
}

# The damage that writes `lines` to v001_functions/extra.R.
extra_code <- function(rule, ..., status = "FAIL") {
  lines <- c(...)
  return(damaged(
    rule,
    rule,
    "v001_functions/extra.R",
    function(home) return(write_lines(home, "v001_functions/extra.R", lines)),
    status
  ))
}

# Replaces `from` with `to` in the file `rel` of `home`.
change_text <- function(home, rel, from, to) {
  file <- file.path(home, rel)
  lines <- readLines(file)
  changed <- sub(from, to, lines, fixed = TRUE)
  stopifnot(!identical(lines, changed))
  return(writeLines(changed, file))
}

# Copies the Word file `from` of the draft to manuscript/manual/`to`.
hand_edit <- function(home, from, to) {
  manual <- file.path(home, "manuscript/manual")
  dir.create(manual, showWarnings = FALSE)
  return(file.copy(
    file.path(home, complete_draft, from),
    file.path(manual, to)
  ))
}

# Changes the object of the results file `rel` of `home` with the function `change`.
change_results <- function(home, rel, change) {
  file <- file.path(home, rel)
  return(qs2::qs_save(change(qs2::qs_read(file)), file))
}

# Commits each file of `home` that git does not ignore.
commit_all <- function(home) {
  git_in(home, "init", "-q")
  git_in(home, "add", "-A")
  who <- c("-c", "user.name=pbn", "-c", "user.email=test@example.org")
  return(git_in(
    home,
    who,
    "-c",
    "commit.gpgsign=false",
    "commit",
    "-q",
    "-m",
    "a"
  ))
}

real_results <- "results/v001/real/results.qs2"
known_results <- "results/v001/known/results.qs2"
sim_2 <- "results/v001/known_3/sims_gitexclude/sim_0002.qs2"
manuscript_qmd <- file.path(complete_draft, "resources/manuscript.qmd")

damages <- list(
  # checkit
  damaged(
    "lower_case_names",
    "lower_case_names",
    "adhoc/Notes.txt",
    function(home) {
      return(write_lines(home, "adhoc/Notes.txt", "x"))
    }
  ),
  damaged(
    "frozen_versions_unchanged",
    "frozen_versions_unchanged",
    "v001_functions/data_raw.R",
    function(home) {
      freeze_version("v001", home)
      return(change_text(
        home,
        "v001_functions/data_raw.R",
        "each = 5",
        "each = 6"
      ))
    }
  ),
  damaged(
    "changelog_with_code",
    "changelog_with_code",
    "v001_run.R",
    function(home) {
      commit_all(home)
      return(cat(
        "x <- 1\n",
        file = file.path(home, "v001_run.R"),
        append = TRUE
      ))
    },
    status = "WARN"
  ),
  damaged(
    "gitexclude_not_tracked",
    "gitexclude_not_tracked",
    sim_2,
    function(home) {
      commit_all(home)
      return(git_in(home, "add", "-f", sim_2))
    }
  ),
  extra_code("loc_per_file", paste0("x", 1:1001, " <- 1")),
  extra_code("cyclomatic_complexity", branchy_lines("f", 16)),
  extra_code("comment_share", "# a", "# b", "x <- 1", status = "WARN"),
  extra_code("no_environment_variables", "x <- Sys.getenv(\"HOME\")"),
  extra_code("no_local_assign", "f <- function() x <<- 1"),
  extra_code("no_escape_hatches", "x <- try(1)", status = "WARN"),
  extra_code("no_absolute_paths", "x <- \"/home/a/x.csv\""),
  # writeit: the results
  damaged("results_contract", "results_contract", real_results, function(home) {
    return(change_results(home, real_results, function(x) {
      x$people <- seq_len(x$manifest$n_rows_data)
      return(x)
    }))
  }),
  damaged(
    "results_contract, one simulation",
    "results_contract",
    sim_2,
    function(home) {
      return(change_results(home, sim_2, function(x) {
        x$people <- seq_len(x$manifest$n_rows_data)
        return(x)
      }))
    }
  ),
  damaged(
    "results_contract, the parts of pbn",
    "results_pbn",
    sim_2,
    function(home) {
      return(change_results(home, sim_2, function(x) {
        x$exclusions$n_after <- x$exclusions$n_after + 1
        return(x)
      }))
    }
  ),
  damaged("results_current", "results_current", real_results, function(home) {
    return(change_text(
      home,
      "v001_functions/data_raw.R",
      "each = 5",
      "each = 6"
    ))
  }),
  damaged(
    "results_current, the run script",
    "results_pbn",
    real_results,
    function(home) {
      return(cat(
        "x <- 1\n",
        file = file.path(home, "v001_run.R"),
        append = TRUE
      ))
    }
  ),
  damaged(
    "results_current, a new file",
    "results_pbn",
    real_results,
    function(home) {
      return(write_lines(home, "v001_functions/.extra.R", "x <- 1"))
    }
  ),
  damaged(
    "results_current, a lost file",
    "results_pbn",
    known_results,
    function(home) {
      return(file.remove(file.path(home, "v001_functions/data_clean.R")))
    }
  ),
  # writeit: the names and the versions of the manuscript
  damaged(
    "manual_manuscript_names",
    "draft_names",
    "manuscript/manual/v001_AB.docx",
    function(home) return(hand_edit(home, "manuscript.docx", "v001_AB.docx"))
  ),
  damaged(
    "draft_manuscript_names",
    "lower_case_names",
    "manuscript/draft/Draft.docx",
    function(home) return(write_lines(home, "manuscript/draft/Draft.docx", "x"))
  ),
  damaged(
    "built_has_run",
    "results_contract",
    "results/v002/real/results.qs2",
    function(home) {
      file.rename(
        file.path(home, complete_draft),
        file.path(home, "manuscript/built/v002_m01")
      )
      # The draft without a record of its values, so the scenario is real.
      return(file.remove(file.path(
        home,
        "manuscript/built/v002_m01/resources/rendered.tsv"
      )))
    }
  ),
  damaged(
    "manual_not_ahead",
    "display_numbering",
    "results/v002/real/output",
    function(home) {
      hand_edit(home, "manuscript.docx", "v002_m01_AB.docx")
      return(hand_edit(home, "supplement.docx", "v002_m01_AB_si.docx"))
    }
  ),
  damaged(
    "manual_has_supplement",
    "display_numbering",
    "results/v001/real/output/tables.xlsx",
    function(home) {
      return(hand_edit(home, "manuscript.docx", "v001_m02_AB.docx"))
    }
  ),
  damaged(
    "manual_si_has_main",
    "limitations_heading",
    "manuscript/manual/v001_m02_AB_si.docx",
    function(home) {
      return(hand_edit(home, "supplement.docx", "v001_m02_AB_si.docx"))
    }
  ),
  # writeit: the plots
  extra_code("no_plot_title", "x <- ggplot2::ggtitle(\"a\")"),
  extra_code("no_plot_subtitle", "x <- ggplot2::labs(subtitle = \"a\")"),
  extra_code("no_plot_caption", "x <- ggplot2::labs(caption = \"a\")"),
  # writeit: the rules that left pbn in phase 3
  damaged(
    "blocks_list",
    "blocks_list",
    "v001_functions/extra.R",
    function(home) {
      return(write_lines(
        home,
        "v001_functions/extra.R",
        "x <- function(r) effect(r)"
      ))
    }
  ),
  extra_code("blocks_list", "blocks <- list()"),
  damaged(
    "built_layout",
    "built_layout",
    file.path(complete_draft, "notes.txt"),
    function(home) {
      return(write_lines(home, file.path(complete_draft, "notes.txt"), "x"))
    }
  ),
  damaged(
    "built_outputs_current",
    "built_outputs_current",
    file.path(complete_draft, "fig_1_effect.png"),
    function(home) {
      return(write_lines(
        home,
        file.path(complete_draft, "fig_1_effect.png"),
        "x"
      ))
    }
  ),
  damaged(
    "built_reads_own_version",
    "built_reads_own_version",
    manuscript_qmd,
    function(home) {
      return(change_text(home, manuscript_qmd, "v001/real", "v009/real"))
    }
  ),
  damaged(
    "display_numbering",
    "display_numbering",
    "results/v001/real/output/extra.png",
    function(home) {
      return(write_lines(home, "results/v001/real/output/extra.png", "x"))
    }
  ),
  damaged(
    "figures_drawn",
    "drawings_current",
    "results/v001/real/output/fig_1_effect.png",
    function(home) {
      return(file.remove(file.path(
        home,
        "results/v001/real/output/fig_1_effect.png"
      )))
    }
  ),
  damaged(
    "figures_drawn, an old drawing",
    "drawings_current",
    "results/v001/known/output/fake_data_fig_1_effect.png",
    function(home) {
      return(change_text(
        home,
        "manuscript/blocks.R",
        "geom_point()",
        "geom_line()"
      ))
    }
  ),
  damaged(
    "figures_from_blocks",
    "drawings_current",
    "results/v001/real/output/fig_2_other.png",
    function(home) {
      return(write_lines(home, "results/v001/real/output/fig_2_other.png", "x"))
    }
  ),
  damaged(
    "figures_from_blocks, an image of the draft",
    "image_paths",
    manuscript_qmd,
    function(home) {
      from <- file.path(home, complete_draft, "fig_1_effect.png")
      file.copy(from, file.path(home, complete_draft, "resources/old.png"))
      change_text(home, manuscript_qmd, "../fig_1_effect.png", "old.png")
      return(run_in_project(
        home,
        sprintf(
          paste0(
            "writeit::render_built(\"%s\", \"manuscript/blocks.R\", ",
            "\"results/v001/real/blocks.qs2\", \"results/v001/real/output\", ",
            "\"manuscript/formatters.R\")"
          ),
          complete_draft
        )
      ))
    }
  ),
  damaged(
    "guidelines_covered",
    "guidelines_covered",
    "guidelines/guide.yml",
    function(home) {
      return(cat(
        "  - item: \"2b\"",
        "    section: Results",
        "    topic: More",
        "    kind: result",
        "    text: Give more",
        file = file.path(home, "guidelines/guide.yml"),
        append = TRUE,
        sep = "\n"
      ))
    },
    status = "WARN"
  ),
  damaged(
    "guidelines_valid",
    "guidelines_valid",
    "guidelines/guide.yml",
    function(home) {
      return(change_text(
        home,
        "guidelines/guide.yml",
        "kind: result",
        "kind: other"
      ))
    }
  ),
  damaged(
    "manuscript_reads_real",
    "real_values_used",
    complete_draft,
    function(home) return(render_draft(home, "known"))
  ),
  damaged(
    "manuscript_reads_real, a call of read_results()",
    "built_reads_source",
    file.path(complete_draft, "resources/numbers.R"),
    function(home) {
      return(write_lines(
        home,
        file.path(complete_draft, "resources/numbers.R"),
        "r <- pbn::read_results(\"v001\", scenario = \"known\")"
      ))
    }
  )
)

# The 22 rules that left pbn in this version, and the 10 that left it with the results.
left_rules <- c(
  "lower_case_names",
  "frozen_versions_unchanged",
  "changelog_with_code",
  "results_contract",
  "results_current",
  "gitexclude_not_tracked",
  "manual_manuscript_names",
  "draft_manuscript_names",
  "built_has_run",
  "manual_not_ahead",
  "manual_has_supplement",
  "manual_si_has_main",
  "loc_per_file",
  "cyclomatic_complexity",
  "comment_share",
  "no_environment_variables",
  "no_local_assign",
  "no_escape_hatches",
  "no_absolute_paths",
  "no_plot_title",
  "no_plot_subtitle",
  "no_plot_caption",
  "blocks_list",
  "built_layout",
  "built_outputs_current",
  "built_reads_own_version",
  "display_numbering",
  "figures_drawn",
  "figures_from_blocks",
  "guidelines_covered",
  "guidelines_valid",
  "manuscript_reads_real"
)

test_that("each rule that left pbn has a damage below", {
  old <- vapply(damages, function(d) return(d$old), character(1))
  expect_setequal(sub(",.*$", "", old), left_rules)
  # None of them that writeit or checkit does not define is still a rule.
  new <- vapply(damages, function(d) return(d$new), character(1))
  expect_true(all(new %in% names(all_rules())))
  expect_identical(intersect(left_rules, names(pbn_rules())), character(0))
})

test_that("check_all() passes a complete project with no other SKIP than those of the pages and of the draft before, and each damage gives a finding of the rule that replaces the rule of pbn", {
  complete <- complete_project()
  # checkit does not quit R after a FAIL.
  local_mocked_bindings(
    quit_r = function(status) return(invisible(NULL)),
    .package = "checkit"
  )
  utils::capture.output(found <- check_all(complete))
  expect_identical(found$rule, names(all_rules()))
  # One draft has no draft before it, and the rules on the pages need LibreOffice.
  open <- found[found$status != "PASS", ]
  expect_identical(
    open$rule,
    c(
      if (!has_page_programs()) c("word_pages", "word_pages_font"),
      "pointers_kept"
    )
  )
  expect_identical(unique(open$status), "SKIP")
  has_git <- nzchar(Sys.which("git"))
  for (d in damages) {
    if (
      !has_git && d$old %in% c("changelog_with_code", "gitexclude_not_tracked")
    ) {
      next
    }
    home <- copy_project(complete)
    d$damage(home)
    utils::capture.output(found <- check_all(home))
    expect_true(
      any(
        found$rule == d$new & found$status == d$status & found$path == d$path
      ),
      label = paste0("a ", d$status, " of ", d$new, " for ", d$old)
    )
  }
})

test_that("a clone of a complete project has the real results only, and passes check_all()", {
  skip_if_not(nzchar(Sys.which("git")), "git is not on the PATH")
  home <- complete_project()
  versions <- file.path("results/v001", c("known", "known_3", "real"))
  expect_true(all(dir.exists(file.path(home, versions))))
  commit_all(home)
  clone <- file.path(dirname(home), "clone")
  # The md5 values are those of the bytes, so git changes no line end.
  system2(
    "git",
    c("-c", "core.autocrlf=false", "clone", "-q", shQuote(home), shQuote(clone))
  )
  expect_setequal(
    list.files(file.path(clone, "results/v001")),
    c("real", "run.md", "scenarios.csv")
  )
  expect_setequal(
    list.files(file.path(clone, "results/v001/real"), recursive = TRUE),
    list.files(file.path(home, "results/v001/real"), recursive = TRUE)
  )
  expect_identical(open_findings(project_findings(clone)), character(0))
})

test_that("check_all() fails a draft whose record names no valid values or no valid fake mark", {
  home <- complete_project()
  record <- file.path(home, complete_draft, "resources/rendered.tsv")
  lines <- readLines(record)
  damages <- list(
    "values without a tab" = c("^values\t.*$", "values"),
    "values empty" = c("^values\t.*$", "values\t"),
    "values cut off" = c("^(values\t.*)\\.qs2$", "\\1"),
    "fake cut off" = c("^fake\tFALSE$", "fake\tFAL")
  )
  for (k in names(damages)) {
    changed <- sub(damages[[k]][1], damages[[k]][2], lines)
    expect_identical(sum(changed != lines), 1L)
    writeLines(changed, record)
    found <- project_findings(home)
    failed <- found$rule[found$status == "FAIL" & found$path == complete_draft]
    expect_true(
      all(c("draft_current", "real_values_used") %in% failed),
      label = k
    )
  }
})
