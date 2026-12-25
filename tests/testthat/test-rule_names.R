# The rules of the three packages: their names, and a project that fails each rule of pbn.

# The rules that check_all() runs, in order: those of pbn, of writeit and of checkit.
pbn_names <- c(
  "run_script_initialises",
  "version_items_complete",
  "unknown_path",
  "no_cross_version_reads",
  "no_local_copy_of_pbn_function",
  "agents_points_to_rules",
  "pbn_yml_committed",
  "readme_and_changelog",
  "results_pbn",
  "data_file_times",
  "scenario_checks",
  "estimates_checked",
  "fake_displays",
  "fake_data_names",
  "real_results_are_fake",
  "real_folder_from_server",
  "built_reads_source",
  "no_nonum_outputs"
)

writeit_names <- c(
  "results_contract",
  "results_current",
  "blocks_list",
  "check_blocks",
  "built_layout",
  "built_outputs_current",
  "draft_current",
  "drawings_current",
  "image_paths",
  "word_pages",
  "word_pages_font",
  "real_values_used",
  "draft_is_real",
  "built_reads_own_version",
  "draft_names",
  "display_numbering",
  "display_names",
  "guidelines_valid",
  "guidelines_covered",
  "methods_no_results",
  "limitations_heading",
  "document_sections",
  "no_plot_title",
  "no_plot_subtitle",
  "no_plot_caption",
  "no_em_dash",
  "no_list_lines",
  "no_internal_names",
  "cross_references_found",
  "pointers_kept",
  "display_text_length"
)

checkit_names <- c(
  "rule_set_pinned",
  "lower_case_names",
  "frozen_versions_unchanged",
  "changelog_with_code",
  "gitexclude_not_tracked",
  "loc_per_file",
  "cyclomatic_complexity",
  "comment_share",
  "no_environment_variables",
  "no_local_assign",
  "no_escape_hatches",
  "no_absolute_paths"
)

test_that("the names of the rules of pbn, writeit and checkit are the expected ones, and none is in two packages", {
  expect_identical(names(pbn_rules()), pbn_names)
  expect_identical(names(writeit::writeit_rules()), writeit_names)
  expect_identical(names(checkit::general_rules()), checkit_names)
  every <- c(pbn_names, writeit_names, checkit_names)
  expect_identical(every[duplicated(every)], character(0))
  expect_identical(names(all_rules()), every)
})

test_that("inst/rules/ holds the one set, with every rule in the order of check_all(), and its levels and locks", {
  folder <- system.file("rules", package = "pbn")
  expect_identical(list.files(folder), paste0(pbn_set, ".yml"))
  set <- yaml::read_yaml(file.path(folder, paste0(pbn_set, ".yml")))
  expect_identical(setdiff(names(set), "packages"), names(all_rules()))
  expect_identical(names(set)[1], "packages")

  p <- local_project()
  capture.output(table <- rules(p$home))
  expect_identical(
    table$rule[table$level == "warn"],
    c(
      "unknown_path",
      "pbn_yml_committed",
      "data_file_times",
      "real_results_are_fake",
      "word_pages_font",
      "draft_is_real",
      "guidelines_covered",
      "display_text_length",
      "changelog_with_code",
      "comment_share",
      "no_escape_hatches"
    )
  )
  expect_identical(unique(table$level[table$level != "warn"]), "fail")
  locked <- vapply(
    set,
    function(x) return(is.list(x) && isTRUE(x$locked)),
    logical(1)
  )
  locked <- names(set)[locked]
  expect_setequal(
    locked,
    c(
      "results_pbn",
      "fake_data_names",
      "no_nonum_outputs",
      "results_contract",
      "gitexclude_not_tracked"
    )
  )
  reasons <- lapply(all_rules()[locked], function(r) return(r$locked_reason))
  expect_false(any(vapply(reasons, is.null, logical(1))))
})

test_that("the set names each parameter of each rule of writeit, and gives blocks_only to no rule", {
  set <- yaml::read_yaml(system.file(
    "rules",
    paste0(pbn_set, ".yml"),
    package = "pbn"
  ))
  theirs <- yaml::read_yaml(system.file(
    "rules/writeit_2026_12_22.yml",
    package = "writeit"
  ))
  for (rule in writeit_names) {
    expect_identical(names(set[[rule]]), names(theirs[[rule]]), info = rule)
    expect_false(isTRUE(as.list(set[[rule]])$blocks_only), info = rule)
  }
})

# The project of local_project() with the results and the output of the scenarios real and
# known, each valid and current.
project_with_results <- function(env = parent.frame()) {
  p <- local_project(env = env)
  write_blocks_file(
    p$home,
    Estimates = paste0(
      "writeit::block(function(results) return(results$estimates), ",
      "format = \"as_is\", table = writeit::table_sheet(\"tab_1_estimates\"))"
    )
  )
  real <- current_results(p$home)
  save_scenario(p$home, "real", real)
  save_scenario(p$home, "known", as_scenario(real, "known"))
  for (s in c("real", "known")) {
    folder <- file.path(p$home, "results/v001", s)
    writeit::draw_blocks(
      file.path(folder, "blocks.qs2"),
      file.path(p$home, "manuscript/blocks.R"),
      file.path(folder, "output"),
      home = p$home
    )
  }
  return(p)
}

test_that("each rule of pbn passes a project, and fails it after one damage", {
  p <- project_with_results()
  found <- project_findings(p$home)
  expect_identical(open_findings(found), character(0))
  for (rule in setdiff(names(pbn_rules()), "pbn_yml_committed")) {
    expect_rule_green(rule, found)
  }
  damage <- list(
    run_script_initialises = function(p) {
      return(write_lines(p$home, "v001_run.R", "x <- 1"))
    },
    version_items_complete = function(p) {
      return(write_lines(p$home, "v002_run.R", "x <- 1"))
    },
    unknown_path = function(p) return(write_lines(p$home, "notes.txt", "x")),
    no_cross_version_reads = function(p) {
      return(write_lines(p$home, "v001_functions/a.R", "x <- \"v002_run.R\""))
    },
    no_local_copy_of_pbn_function = function(p) {
      return(write_lines(
        p$home,
        "v001_functions/a.R",
        "folder <- function() 1"
      ))
    },
    agents_points_to_rules = function(p) {
      return(write_lines(
        p$home,
        "AGENTS.md",
        "Run `Rscript -e 'pbn::rules()'`."
      ))
    },
    readme_and_changelog = function(p) {
      return(file.remove(file.path(p$home, "README.md")))
    },
    results_pbn = function(p) {
      return(write_lines(p$home, "v001_functions/new.R", "x <- 1"))
    },
    data_file_times = function(p) {
      x <- current_results(p$home)
      x$manifest$data_files$mtime <- x$manifest$data_files$mtime - 60
      return(save_scenario(p$home, "real", x))
    },
    scenario_checks = function(p) {
      return(write_lines(
        p$home,
        "results/v001/known/check.csv",
        c("pass", "FALSE")
      ))
    },
    estimates_checked = function(p) {
      x <- as_scenario(current_results(p$home), "known")
      x$manifest$estimates_checked[["extra"]] <- "not_checked"
      return(save_scenario(p$home, "known", x))
    },
    fake_displays = function(p) {
      return(unlink(
        file.path(p$home, "results/v001/known/output"),
        recursive = TRUE
      ))
    },
    fake_data_names = function(p) {
      return(write_lines(p$home, "results/v001/known/output/fig_1_a.png", "x"))
    },
    real_results_are_fake = function(p) {
      x <- current_results(p$home)
      x$manifest$fake <- TRUE
      return(save_scenario(p$home, "real", x))
    },
    real_folder_from_server = make_one_file_script,
    built_reads_source = function(p) {
      return(write_lines(
        p$home,
        "manuscript/built/v001_m01/resources/a.R",
        "x <- pbn::read_results(\"v001\")"
      ))
    },
    no_nonum_outputs = function(p) {
      return(write_lines(p$home, "results/v001/real/output/nonum_a.csv", "x"))
    }
  )
  for (rule in names(damage)) {
    q <- project_with_results()
    damage[[rule]](q)
    warns <- c("unknown_path", "data_file_times", "real_results_are_fake")
    level <- if (rule %in% warns) {
      "warn"
    } else {
      "fail"
    }
    expect_rule_red(rule, project_findings(q$home), level = level)
  }

  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  q <- project_with_results()
  git_in(q$home, "init", "-q")
  expect_rule_red("pbn_yml_committed", project_findings(q$home), level = "warn")
  git_in(q$home, "add", "-A")
  who <- c("-c", "user.name=pbn", "-c", "user.email=test@example.org")
  git_in(q$home, who, "-c", "commit.gpgsign=false", "commit", "-q", "-m", "a")
  expect_rule_green("pbn_yml_committed", project_findings(q$home))
  checkit::expect_rules_covered(pbn_rules())
})

test_that("rules() prints one line for each of the 61 rules, with the level after pbn.yml, under the name of its package", {
  p <- local_project()
  write_pbn_yml(
    p$home,
    "rules:",
    "  comment_share: off",
    "  loc_per_file: {level: warn, limit: 800}"
  )
  out <- capture.output(table <- rules(p$home))
  expect_identical(
    out[1],
    "Rules: pbn_2026_12_22, 2 overrides, 0 allowed paths (pbn.yml)"
  )
  expect_identical(
    grep("^Rules of", out, value = TRUE),
    c("Rules of pbn:", "Rules of writeit:", "Rules of checkit:")
  )
  lines <- paste0(table$rule, " (", toupper(table$level), "): ", table$needs)
  expect_identical(
    setdiff(out, c(lines, "", grep("^Rules", out, value = TRUE))),
    character(0)
  )
  expect_true(all(lines %in% out))
  expect_length(lines, 61)
  expect_identical(table$rule, names(all_rules()))
  expect_identical(
    table$package,
    rep(c("pbn", "writeit", "checkit"), c(18, 31, 12))
  )
  expect_true(any(startsWith(out, "comment_share (OFF)")))
  expect_true(any(startsWith(
    out,
    "loc_per_file (WARN): no .R file has more than 800 code lines"
  )))
})

test_that("agents_points_to_rules needs the whole line with pbn::rules() and pbn::check_all(), also across a line break", {
  p <- local_project()
  status <- function(...) {
    write_lines(p$home, "AGENTS.md", c(...))
    return(rule_findings(p$home, "agents_points_to_rules")$status)
  }
  expect_identical(
    status("# Agents", "", sub("run ", "run\n  ", agents_line)),
    "PASS"
  )
  expect_identical(
    status("Before you write code, run `Rscript -e 'pbn::rules()'`."),
    "FAIL"
  )
  expect_identical(status(sub("check_all", "verify", agents_line)), "FAIL")
  expect_identical(status(tolower(agents_line)), "FAIL")
  file.remove(file.path(p$home, "AGENTS.md"))
  expect_identical(
    rule_findings(p$home, "agents_points_to_rules")$detail,
    with_fix("agents_points_to_rules", "AGENTS.md: there is no file")
  )
})
