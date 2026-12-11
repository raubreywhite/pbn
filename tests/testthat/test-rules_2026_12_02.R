# The set house_2026_12_02: the rules pbn_yml_committed,
# draft_manuscript_names, built_layout and real_folder_from_server, the
# change of readme_and_changelog, and the layout of render_built() with the
# sources in manuscript/built/vNN/resources/. The projects of
# house_2026_12_01 and older sets see none of it.

# A synthetic project of local_project() on the set `set`, without the
# manual manuscript that manual_not_ahead fails, and with the AGENTS.md and
# the calls of copy_outputs() of house_2026_12_01.
local_project_1202 <- function(env = parent.frame(), set = "house_2026_12_02") {
  p <- local_project(env = env)
  write_lines(p$home, "pbn.yml", paste0("extends: ", set))
  unlink(file.path(p$home, "manuscript", "manual", "v01_AB.docx"))
  meet_house_2026_12_01(p$home)
  return(p)
}

built_1202 <- "manuscript/built/v01"
resources_1202 <- "manuscript/built/v01/resources"

# The status, the path and the detail of each row of the rule `rule`.
rule_rows <- function(home, rule) {
  found <- project_findings(home)
  out <- found[found$rule == rule, c("status", "path", "detail")]
  rownames(out) <- NULL
  return(out)
}

# The PASS row of the rule `rule`, with the text of project_rules().
registry_pass <- function(rule) {
  return(data.frame(
    status = "PASS",
    path = "",
    detail = project_rules()[[rule]][[2]]
  ))
}

# One FAIL row of the rule `rule` on the path `f` with the detail `detail`
# after "<f>: ", with the fix of the rule.
fail_row <- function(rule, f, detail) {
  return(data.frame(
    status = "FAIL",
    path = f,
    detail = with_fix(rule, paste0(f, ": ", detail))
  ))
}

# Makes the project in `home` a git repository with one commit of each file
# but those of `leave_out`.
git_commit_1202 <- function(home, leave_out = character(0)) {
  git_in(home, "init", "-q")
  git_in(home, "add", "-A")
  if (length(leave_out) > 0) {
    git_in(home, "rm", "-q", "--cached", leave_out)
  }
  git_in(
    home,
    "-c",
    "user.name=pbn",
    "-c",
    "user.email=test@example.org",
    "-c",
    "commit.gpgsign=false",
    "commit",
    "-q",
    "-m",
    "first"
  )
  return(invisible(home))
}

# Makes v01 of the project `p` a one-file version: the call
# pbn::initialize_project() of v01_run.R gives the paths of the server.
make_one_file_1202 <- function(p) {
  file <- file.path(p$home, "v01_run.R")
  lines <- readLines(file)
  i <- init_line(lines)
  lines[i] <- sub(
    "\\)\\)$",
    "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))",
    lines[i]
  )
  writeLines(lines, file)
  return(invisible(p))
}

# The project of local_project_1202() in the layout of render_built(): the
# real output and its copies, manuscript.docx at the top, and the sources
# in resources/. _setup.R reads the real results of v01, and manuscript.md
# cites Figure 1 and Table 1 of the output.
resources_project <- function(env = parent.frame(), set = "house_2026_12_02") {
  p <- local_project_1202(env = env, set = set)
  home <- p$home
  out <- "v01_results/real/output"
  write_lines(home, file.path(out, "fig_1_flow_external.txt"), "flow")
  write_lines(home, file.path(out, "tab_1_cohort_external.txt"), "cohort")
  copy_outputs("v01", home = home)
  write_lines(home, file.path(built_1202, "manuscript.docx"), "")
  write_lines(
    home,
    file.path(resources_1202, "_setup.R"),
    "res <- pbn::read_results(\"v01\")"
  )
  write_lines(
    home,
    file.path(resources_1202, "manuscript.qmd"),
    c(
      "---",
      "title: A paper",
      "---",
      "",
      "```{r}",
      "source(\"_setup.R\")",
      "```",
      "",
      "Figure 1 shows the flow, and Table 1 the cohort."
    )
  )
  write_lines(
    home,
    file.path(resources_1202, "manuscript.md"),
    c("# A paper", "", "Figure 1 shows the flow, and Table 1 the cohort.")
  )
  write_lines(home, file.path(resources_1202, "references.bib"), "")
  write_lines(home, file.path(resources_1202, "reference.docx"), "")
  return(p)
}

# The rules that read manuscript/built/, and the code rules, that the
# project of resources_project() passes with a PASS row.
resources_rules <- c(
  "manuscript_reads_real",
  "built_reads_own_version",
  "built_reads_source",
  "built_outputs_current",
  "built_layout",
  "display_numbering",
  "guidelines_covered",
  "loc_per_file",
  "cyclomatic_complexity",
  "no_absolute_paths",
  "no_local_assign"
)

test_that("house_2026_12_02 is house_2026_12_01 with the four new rules, and a new pbn.yml names it", {
  old <- read_house_set("house_2026_12_01")
  new <- read_house_set("house_2026_12_02")
  expect_identical(new[names(old)], old)
  expect_identical(setdiff(names(new), names(old)), rules_2026_12_02)
  expect_identical(
    names(new),
    setdiff(
      names(project_rules()),
      c(rules_2026_12_03, rules_2026_12_10, rules_2026_12_12)
    )
  )
  expect_identical(
    vapply(new[rules_2026_12_02], function(r) return(r$level), character(1)),
    c(
      pbn_yml_committed = "warn",
      draft_manuscript_names = "fail",
      built_layout = "fail",
      real_folder_from_server = "fail"
    )
  )
  expect_false(any(vapply(
    new[rules_2026_12_02],
    function(r) return(r$locked),
    logical(1)
  )))
  expect_identical(starter_line(), "extends: house_2026_12_12")
  expect_identical(create_project_set, "house_2026_12_11")
  expect_identical(new_exports[["render_built"]], "house_2026_12_02")
  shown <- utils::capture.output(table <- rules(local_project_1202()$home))
  expect_true(all(rules_2026_12_02 %in% table$rule))
  expect_true(all(
    paste0(rules_2026_12_02, " (", c("WARN", rep("FAIL", 3)), ")") %in% shown
  ))
})

test_that("a project of house_2026_12_01 gives no line of the four new rules, and its readme_and_changelog reads no manual file name", {
  p <- resources_project(set = "house_2026_12_01")
  write_lines(p$home, file.path(built_1202, "notes.md"), "x")
  write_lines(p$home, "manuscript/draft/notes.md", "x")
  write_lines(p$home, "manuscript/manual/v00_AB.docx", "")
  found <- project_findings(p$home)
  expect_false(any(rules_2026_12_02 %in% found$rule))
  expect_identical(
    rule_rows(p$home, "readme_and_changelog"),
    data.frame(
      status = "FAIL",
      path = "CHANGELOG.md",
      detail = with_fix(
        "readme_and_changelog",
        "CHANGELOG.md: no section \"## v00\""
      )
    )
  )
})

test_that("built_layout fails each file at the top of the newest built folder that is not a .docx, an output copy or resources/, and names the fix", {
  p <- resources_project()
  write_lines(p$home, file.path(built_1202, "manuscript.qmd"), "# Paper")
  write_lines(p$home, file.path(built_1202, "reference.docx"), "")
  write_lines(p$home, file.path(built_1202, "notes/a.txt"), "x")
  found <- project_findings(p$home)
  expect_rule_red("built_layout", found)
  why <- paste(
    "the top of manuscript/built/v01/ holds only the .docx files, the",
    "copies of pbn::copy_outputs() and the folder resources/"
  )
  expect_identical(
    rule_rows(p$home, "built_layout"),
    rbind(
      fail_row("built_layout", file.path(built_1202, "manuscript.qmd"), why),
      fail_row("built_layout", file.path(built_1202, "notes"), why),
      fail_row("built_layout", file.path(built_1202, "reference.docx"), why)
    )
  )
  expect_match(
    found$detail[found$rule == "built_layout"][1],
    "Fix: move it to resources/ in the same folder",
    fixed = TRUE
  )
})

test_that("built_layout passes the .docx files, the output copies, resources/ and a Word lock file, and reads the newest run version only", {
  p <- resources_project()
  write_lines(p$home, file.path(built_1202, "supplement.docx"), "")
  write_lines(p$home, file.path(built_1202, "~$nuscript.docx"), "")
  # v00 is not a run version, so built_layout does not read its folder.
  write_lines(p$home, "manuscript/built/v00/x.qmd", "# Old")
  found <- project_findings(p$home)
  expect_rule_green("built_layout", found)
  expect_identical(
    rule_rows(p$home, "built_layout"),
    registry_pass("built_layout")
  )
  unlink(file.path(p$home, "manuscript", "built"), recursive = TRUE)
  expect_identical(
    rule_rows(p$home, "built_layout"),
    registry_pass("built_layout")
  )
})

test_that("pbn_yml_committed passes outside git, and in git when pbn.yml has no uncommitted change", {
  p <- local_project_1202()
  expect_identical(
    rule_rows(p$home, "pbn_yml_committed"),
    data.frame(
      status = "PASS",
      path = "",
      detail = "the project is not a git repository, so nothing to compare"
    )
  )
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  git_commit_1202(p$home)
  found <- project_findings(p$home)
  expect_rule_green("pbn_yml_committed", found)
  expect_identical(
    rule_rows(p$home, "pbn_yml_committed"),
    data.frame(
      status = "PASS",
      path = "",
      detail = "pbn.yml has no uncommitted change"
    )
  )
})

test_that("pbn_yml_committed warns on a change to pbn.yml after the last commit, and on a pbn.yml that git does not track", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- local_project_1202()
  git_commit_1202(p$home)
  write_lines(
    p$home,
    "pbn.yml",
    c("extends: house_2026_12_02", "rules:", "  comment_share: off")
  )
  found <- project_findings(p$home)
  expect_rule_red("pbn_yml_committed", found, "warn")
  expect_identical(
    rule_rows(p$home, "pbn_yml_committed"),
    data.frame(
      status = "WARN",
      path = "pbn.yml",
      detail = with_fix(
        "pbn_yml_committed",
        "pbn.yml: changed since the last commit (git status: M)"
      )
    )
  )
  q <- local_project_1202()
  git_commit_1202(q$home, leave_out = "pbn.yml")
  expect_identical(
    rule_rows(q$home, "pbn_yml_committed")$detail,
    with_fix(
      "pbn_yml_committed",
      "pbn.yml: changed since the last commit (git status: ??)"
    )
  )
})

test_that("draft_manuscript_names fails a .docx file at any depth under manuscript/draft/ without the name of a manual manuscript, and no other file", {
  p <- local_project_1202()
  write_lines(p$home, "manuscript/draft/v02_AB.docx", "")
  write_lines(p$home, "manuscript/draft/Draft.docx", "")
  write_lines(p$home, "manuscript/draft/old/notes.docx", "")
  write_lines(p$home, "manuscript/draft/paper.qmd", "# Paper")
  write_lines(p$home, "manuscript/draft/_setup.R", "x <- 1")
  found <- project_findings(p$home)
  expect_rule_red("draft_manuscript_names", found)
  why <- paste(
    "the name of a Word draft must be vNN_<INITIALS>.docx or",
    "vNN_<INITIALS>_<suffix>.docx"
  )
  expect_identical(
    rule_rows(p$home, "draft_manuscript_names"),
    rbind(
      fail_row("draft_manuscript_names", "manuscript/draft/Draft.docx", why),
      fail_row("draft_manuscript_names", "manuscript/draft/old/notes.docx", why)
    )
  )
  expect_match(
    found$detail[found$rule == "draft_manuscript_names"][1],
    "Fix: rename the Word draft to vNN_<INITIALS>.docx",
    fixed = TRUE
  )
})

test_that("draft_manuscript_names passes the Word drafts vNN_<INITIALS>.docx and vNN_<INITIALS>_si.docx, and the .qmd, .md and _setup.R of a manuscript on fake numbers", {
  p <- local_project_1202()
  write_lines(p$home, "manuscript/draft/v02_AB.docx", "")
  write_lines(p$home, "manuscript/draft/v02_AB_si.docx", "")
  write_lines(p$home, "manuscript/draft/paper.qmd", "# Paper")
  write_lines(p$home, "manuscript/draft/paper.md", "# Paper")
  write_lines(p$home, "manuscript/draft/_setup.R", "x <- 1")
  write_lines(p$home, "manuscript/draft/fake/paper.qmd", "# Paper")
  found <- project_findings(p$home)
  expect_rule_green("draft_manuscript_names", found)
  expect_identical(
    rule_rows(p$home, "draft_manuscript_names"),
    registry_pass("draft_manuscript_names")
  )
  expect_identical(
    registry_pass("draft_manuscript_names")$detail,
    paste(
      "every .docx file under manuscript/draft/ is named vNN_<INITIALS>.docx",
      "or vNN_<INITIALS>_<suffix>.docx"
    )
  )
})

test_that("real_folder_from_server fails each file and folder of real/ in a one-file version but export_blocks.txt, blocks.qs2 and session_info.txt", {
  p <- local_project_1202()
  make_one_file_1202(p)
  real <- "v01_results/real"
  write_lines(p$home, file.path(real, "export_blocks.txt"), "pages")
  write_lines(p$home, file.path(real, "blocks.qs2"), "x")
  write_lines(p$home, file.path(real, "output", "fig_1_x.png"), "png")
  qs2::qs_save(valid_results(), file.path(p$home, real, "results.qs2"))
  found <- project_findings(p$home)
  expect_rule_red("real_folder_from_server", found)
  why <- paste(
    "v01 is a one-file version, so v01_results/real/ holds only",
    "export_blocks.txt, blocks.qs2 and session_info.txt, which come back",
    "from the server"
  )
  expect_identical(
    rule_rows(p$home, "real_folder_from_server"),
    rbind(
      fail_row("real_folder_from_server", file.path(real, "output"), why),
      fail_row("real_folder_from_server", file.path(real, "results.qs2"), why)
    )
  )
})

test_that("real_folder_from_server passes export_blocks.txt, blocks.qs2 and session_info.txt in a one-file version, and reads no other version", {
  p <- local_project_1202()
  make_one_file_1202(p)
  real <- "v01_results/real"
  write_lines(p$home, file.path(real, "export_blocks.txt"), "pages")
  write_lines(p$home, file.path(real, "blocks.qs2"), "x")
  write_lines(p$home, file.path(real, "session_info.txt"), "x")
  write_lines(p$home, file.path(real, ".DS_Store"), "x")
  found <- project_findings(p$home)
  expect_rule_green("real_folder_from_server", found)
  expect_identical(
    rule_rows(p$home, "real_folder_from_server"),
    registry_pass("real_folder_from_server")
  )
  # In a version that is not one-file, real/ holds the real results.
  q <- local_project_1202()
  dir.create(file.path(q$home, real), recursive = TRUE)
  qs2::qs_save(valid_results(), file.path(q$home, real, "results.qs2"))
  expect_identical(
    rule_rows(q$home, "real_folder_from_server"),
    registry_pass("real_folder_from_server")
  )
})

test_that("from house_2026_12_02 readme_and_changelog fails a manual file that the section of its version does not name", {
  p <- local_project(env = environment())
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_02")
  meet_house_2026_12_01(p$home)
  write_lines(p$home, "manuscript/manual/v01_AB_si.docx", "")
  # The section ## v02 names v01_AB.docx, and the section ## v01 does not.
  write_lines(
    p$home,
    "CHANGELOG.md",
    c(
      "# Changelog",
      "",
      "## v02",
      "",
      "- v01_AB.docx and v01_AB_si.docx.",
      "",
      "## v01",
      "",
      "- First version."
    )
  )
  found <- project_findings(p$home)
  expect_rule_red("readme_and_changelog", found)
  fix <- paste(
    "name the file in the section ## vNN of CHANGELOG.md, with what the",
    "hand edit changed"
  )
  expect_identical(
    rule_rows(p$home, "readme_and_changelog"),
    data.frame(
      status = "FAIL",
      path = "CHANGELOG.md",
      detail = with_fix(
        "readme_and_changelog",
        paste0(
          "CHANGELOG.md: the section \"## v01\" does not name ",
          c(
            "manuscript/manual/v01_AB.docx",
            "manuscript/manual/v01_AB_si.docx"
          )
        ),
        fix = fix
      )
    )
  )
  # The same project on house_2026_12_01 passes as before.
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_01")
  expect_identical(
    rule_rows(p$home, "readme_and_changelog"),
    registry_pass("readme_and_changelog")
  )
})

test_that("from house_2026_12_02 readme_and_changelog passes when the section of each version names its manual files", {
  p <- local_project(env = environment())
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_02")
  meet_house_2026_12_01(p$home)
  write_lines(
    p$home,
    "CHANGELOG.md",
    c("# Changelog", "", "## v01", "", "- v01_AB.docx: the edits of AB.")
  )
  found <- project_findings(p$home)
  expect_rule_green("readme_and_changelog", found)
  expect_identical(
    rule_rows(p$home, "readme_and_changelog")$detail,
    paste(
      "README.md and CHANGELOG.md exist, CHANGELOG.md has a section ## vNN",
      "for every version, and the section ## vNN names every",
      "manuscript/manual/vNN_<INITIALS>.docx"
    )
  )
})

test_that("from house_2026_12_02 readme_and_changelog needs the whole file name: a longer name does not name it, and quotes, brackets and a full stop do", {
  p <- local_project(env = environment())
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_02")
  meet_house_2026_12_01(p$home)
  status_for <- function(line) {
    write_lines(
      p$home,
      "CHANGELOG.md",
      c("# Changelog", "", "## v01", "", line)
    )
    return(rule_rows(p$home, "readme_and_changelog")$status)
  }
  for (line in c("- v01_AB.docx.bak: a copy.", "- xv01_AB.docx: other.")) {
    expect_identical(status_for(line), "FAIL", label = line)
  }
  expect_rule_red("readme_and_changelog", project_findings(p$home))
  for (line in c(
    "- `v01_AB.docx`: the edits of AB.",
    "- The edits of AB (v01_AB.docx).",
    "- AB edited v01_AB.docx."
  )) {
    expect_identical(status_for(line), "PASS", label = line)
  }
  expect_rule_green("readme_and_changelog", project_findings(p$home))
})

test_that("a project with its sources in resources/ passes every rule, and each rule that reads manuscript/built/ and the code has a PASS row", {
  p <- resources_project()
  found <- project_findings(p$home)
  expect_identical(failed_rules(found), character(0))
  expect_identical(found$rule[found$status == "WARN"], character(0))
  for (rule in resources_rules) {
    expect_identical(
      found$status[found$rule == rule],
      "PASS",
      label = rule
    )
  }
  # display_numbering reads resources/manuscript.md and its citations.
  expect_identical(
    found$detail[found$rule == "display_numbering"],
    paste0(
      "every output name and sheet name has a number or nonum_, the ",
      "manuscript cites each series in the order 1, 2, 3, and its items ",
      "are the numbered items of v01_results/real/output/"
    )
  )
  # house_2026_12_01 does not read resources/manuscript.md.
  write_lines(p$home, "pbn.yml", "extends: house_2026_12_01")
  expect_identical(
    rule_rows(p$home, "display_numbering")$detail,
    paste(
      "every output name and sheet name has a number or nonum_, and there",
      "is no manuscript to match"
    )
  )
})

test_that("in resources/, a read_results() of another version, an absolute path and a citation of a missing figure each fail their rule", {
  p <- resources_project()
  setup <- file.path(resources_1202, "_setup.R")
  write_lines(
    p$home,
    setup,
    c("res <- pbn::read_results(\"v00\")", "x <- \"/home/a/x.csv\"")
  )
  write_lines(
    p$home,
    file.path(resources_1202, "manuscript.md"),
    c("# A paper", "", "Figure 1, Figure 2 and Table 1.")
  )
  found <- project_findings(p$home)
  expect_identical(
    found$path[found$rule == "built_reads_own_version"],
    setup
  )
  expect_match(
    found$detail[found$rule == "built_reads_own_version"],
    "reads only the version \"v01\", and these calls do not: pbn::read_results(\"v00\")",
    fixed = TRUE
  )
  expect_identical(found$path[found$rule == "no_absolute_paths"], setup)
  expect_identical(
    found$status[found$rule == "display_numbering"],
    "FAIL"
  )
  expect_true(any(grepl(
    "fig_2",
    found$detail[found$rule == "display_numbering"],
    fixed = TRUE
  )))
  expect_identical(
    sort(failed_rules(found)),
    c("built_reads_own_version", "display_numbering", "no_absolute_paths")
  )
})

# From pbn 2026.12.20: a note in resources/, a file <stem>.md without a
# file <stem>.qmd, is not part of the manuscript of display_numbering.

test_that("in resources/, a note DISPLAY.md that cites Figure 1 does not make display_numbering pass when the manuscript does not cite it", {
  p <- resources_project()
  write_lines(
    p$home,
    file.path(resources_1202, "manuscript.md"),
    c("# A paper", "", "Table 1 shows the cohort.")
  )
  write_lines(
    p$home,
    file.path(resources_1202, "DISPLAY.md"),
    c("# Display", "", "Figure 1 shows the flow, and Table 1 the cohort.")
  )
  f <- "v01_results/real/output/fig_1_flow_external.txt"
  expect_identical(
    rule_rows(p$home, "display_numbering"),
    fail_row(
      "display_numbering",
      f,
      paste0(
        "Figure 1 of the output is not in the manuscript ",
        "manuscript/built/v01/resources/manuscript.md"
      )
    )
  )
  expect_rule_red("display_numbering", project_findings(p$home))
})

test_that("in resources/, a note that cites a figure the output does not have leaves display_numbering green", {
  p <- resources_project()
  write_lines(
    p$home,
    file.path(resources_1202, "DISPLAY.md"),
    c("# Display", "", "Figure 3 and Table 5 come later.")
  )
  write_lines(
    p$home,
    file.path(resources_1202, "note.md"),
    c("# Note to the author", "", "Figure 2 is new.")
  )
  expect_identical(rule_rows(p$home, "display_numbering")$status, "PASS")
  expect_rule_green("display_numbering", project_findings(p$home))
})

# Writes guidelines/mini.yml in `home` with one entry of the kind `kind`
# and the extra lines `extra`.
write_mini_1202 <- function(home, kind, extra) {
  return(write_lines(
    home,
    "guidelines/mini.yml",
    c(
      "id: mini",
      "title: MINI",
      "items:",
      "  - item: \"1\"",
      "    section: Methods",
      "    topic: Causal model",
      paste0("    kind: ", kind),
      paste0("    ", extra),
      "    text: \"Show the assumed causal model\""
    )
  ))
}

test_that("from house_2026_12_02, guidelines_valid passes reported_in of one string on a prose and an author item", {
  p <- local_project_1202()
  for (kind in c("prose", "author")) {
    write_mini_1202(
      p$home,
      kind,
      "reported_in: \"Methods, Statistical analysis; Figure S1\""
    )
    expect_identical(
      rule_rows(p$home, "guidelines_valid")$status,
      "PASS",
      label = kind
    )
  }
  expect_rule_green("guidelines_valid", project_findings(p$home))
})

test_that("from house_2026_12_02, guidelines_valid fails reported_in on a result item, with not_applicable, and of another type than one string", {
  p <- local_project_1202()
  detail <- function(problem) {
    return(fail_row(
      "guidelines_valid",
      "guidelines/mini.yml",
      paste0("item 1: ", problem)
    ))
  }
  write_mini_1202(p$home, "result", "reported_in: \"Results\"")
  expect_identical(
    rule_rows(p$home, "guidelines_valid"),
    detail(paste(
      "it has the key reported_in, and the location of a result item comes",
      "from its blocks"
    ))
  )
  expect_rule_red("guidelines_valid", project_findings(p$home))
  write_mini_1202(
    p$home,
    "prose",
    c("reported_in: \"Methods\"", "not_applicable: \"no model\"")
  )
  expect_identical(
    rule_rows(p$home, "guidelines_valid"),
    detail("it has both the keys not_applicable and reported_in")
  )
  expect_rule_red("guidelines_valid", project_findings(p$home))
  for (bad in c("reported_in: 3", "reported_in: \"\"", "reported_in:")) {
    write_mini_1202(p$home, "prose", bad)
    expect_identical(
      rule_rows(p$home, "guidelines_valid"),
      detail("the key reported_in is not one string"),
      label = bad
    )
  }
  write_mini_1202(p$home, "prose", "reported_in: [Methods, Results]")
  expect_identical(
    rule_rows(p$home, "guidelines_valid"),
    detail("the key reported_in is not one string")
  )
})

test_that("under house_2026_12_01, guidelines_valid fails reported_in on a prose item as an unknown key, as before", {
  p <- local_project_1202(set = "house_2026_12_01")
  write_mini_1202(p$home, "prose", "reported_in: \"Methods\"")
  expect_identical(
    rule_rows(p$home, "guidelines_valid"),
    fail_row(
      "guidelines_valid",
      "guidelines/mini.yml",
      "item 1: the key reported_in is not a key of an item"
    )
  )
})
