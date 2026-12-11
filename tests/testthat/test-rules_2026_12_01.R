# The set house_2026_12_01: copy_outputs() and the rule
# built_outputs_current. The projects of house_2026_11_28 and older sets
# see none of it.

# A synthetic project of local_project() on the set `set`, without the
# manual manuscript that manual_not_ahead fails, and with the calls of
# make_outputs() and copy_outputs() at the end of v01_run.R.
local_project_1201 <- function(env = parent.frame(), set = "house_2026_12_01") {
  p <- local_project(env = env)
  write_lines(p$home, "pbn.yml", paste0("extends: ", set))
  unlink(file.path(p$home, "manuscript", "manual", "v01_AB.docx"))
  meet_house_2026_12_01(p$home)
  return(p)
}

out_1201 <- "v01_results/real/output"
built_1201 <- "manuscript/built/v01"

# The real output of v01: two external items and one nonum_ file.
write_outputs_1201 <- function(home) {
  write_lines(home, file.path(out_1201, "fig_1_flow_external.txt"), "flow")
  write_lines(home, file.path(out_1201, "tab_1_cohort_external.txt"), "cohort")
  write_lines(home, file.path(out_1201, "nonum_n.png"), "png")
  return(invisible(home))
}

# The status, the path and the detail of each row of built_outputs_current.
rows_1201 <- function(home) {
  found <- project_findings(home)
  out <- found[
    found$rule == "built_outputs_current",
    c("status", "path", "detail")
  ]
  rownames(out) <- NULL
  return(out)
}

built_outputs_pass <- paste(
  "the newest vNN_run.R calls pbn::copy_outputs(\"vNN\") after",
  "pbn::make_outputs(), every file of vNN_results/real/output/ has a",
  "copy of the same md5 in manuscript/built/vNN/, and no other file",
  "there has an output name"
)

pass_1201 <- data.frame(status = "PASS", path = "", detail = built_outputs_pass)

# One FAIL row of built_outputs_current on the file `f` with the detail
# `detail`, with its fix.
fail_1201 <- function(f, detail) {
  return(data.frame(
    status = "FAIL",
    path = f,
    detail = with_fix("built_outputs_current", paste0(f, detail))
  ))
}

test_that("house_2026_12_01 is house_2026_11_28 with built_outputs_current at fail, and a new pbn.yml names house_2026_12_02", {
  old <- read_house_set("house_2026_11_28")
  new <- read_house_set("house_2026_12_01")
  expect_identical(new[names(old)], old)
  expect_identical(setdiff(names(new), names(old)), rules_2026_12_01)
  expect_identical(
    names(new),
    setdiff(
      names(project_rules()),
      c(rules_2026_12_02, rules_2026_12_03, rules_2026_12_10, rules_2026_12_12)
    )
  )
  expect_identical(new$built_outputs_current$level, "fail")
  expect_identical(new$built_outputs_current$locked, FALSE)
  expect_identical(
    names(project_rules())[
      match("built_has_run", names(project_rules())) + 1
    ],
    "built_outputs_current"
  )
  expect_identical(starter_line(), "extends: house_2026_12_12")
  expect_identical(create_project_set, "house_2026_12_11")
  expect_identical(
    new_exports[c("copy_outputs", "panel_numbers")],
    c(copy_outputs = "house_2026_12_01", panel_numbers = "house_2026_12_01")
  )
})

test_that("copy_outputs copies the real output, deletes a stale output name, and leaves the other files alone", {
  p <- local_project_1201()
  write_outputs_1201(p$home)
  write_lines(p$home, file.path(built_1201, "manuscript.qmd"), "# Paper")
  write_lines(p$home, file.path(built_1201, "notes.txt"), "notes")
  write_lines(p$home, file.path(built_1201, "fig_2_gone.png"), "old")
  write_lines(p$home, file.path(built_1201, "fig_ed1_gone.png"), "old")
  write_lines(p$home, file.path(built_1201, "nonum_n.png"), "old png")
  qmd_md5 <- md5_of(file.path(p$home, built_1201, "manuscript.qmd"))

  copied <- withVisible(copy_outputs("v01", home = p$home))
  expect_false(copied$visible)
  expect_identical(
    copied$value,
    file.path(
      p$home,
      built_1201,
      c("fig_1_flow_external.txt", "nonum_n.png", "tab_1_cohort_external.txt")
    )
  )
  expect_identical(
    sort(list.files(file.path(p$home, built_1201)), method = "radix"),
    c(
      "fig_1_flow_external.txt",
      "manuscript.qmd",
      "nonum_n.png",
      "notes.txt",
      "tab_1_cohort_external.txt"
    )
  )
  for (f in c("fig_1_flow_external.txt", "nonum_n.png")) {
    expect_identical(
      md5_of(file.path(p$home, built_1201, f)),
      md5_of(file.path(p$home, out_1201, f)),
      info = f
    )
  }
  expect_identical(
    md5_of(file.path(p$home, built_1201, "manuscript.qmd")),
    qmd_md5
  )
})

test_that("copy_outputs creates the built folder, and stops without real output", {
  p <- local_project_1201()
  unlink(file.path(p$home, "manuscript", "built"), recursive = TRUE)
  expect_error(
    copy_outputs("v01", home = p$home),
    "There is no file in .*v01_results/real/output"
  )
  dir.create(file.path(p$home, out_1201), recursive = TRUE)
  expect_error(
    copy_outputs("v01", home = p$home),
    "There is no file in .*v01_results/real/output"
  )
  expect_false(dir.exists(file.path(p$home, built_1201)))
  write_outputs_1201(p$home)
  copy_outputs("v01", home = p$home)
  expect_identical(
    list.files(file.path(p$home, built_1201)),
    c("fig_1_flow_external.txt", "nonum_n.png", "tab_1_cohort_external.txt")
  )
  expect_error(copy_outputs("1", home = p$home), "MUST be one string vNN")
})

test_that("copy_outputs in a one-file version without real output says what to run, and copies nothing", {
  p <- local_project_1201()
  unlink(file.path(p$home, "manuscript", "built"), recursive = TRUE)
  write_lines(
    p$home,
    "v01_run.R",
    paste0(
      "pbn::initialize_project(version = \"v01\", home = \".\", ",
      "folders = c(main = \"../data\"), one_file_home = \"N:/x\", ",
      "one_file_folders = c(main = \"N:/d\"))"
    )
  )
  expect_output(
    got <- copy_outputs("v01", home = p$home),
    "no real output of v01 yet.*import_blocks.*make_figures.*copy_outputs"
  )
  expect_identical(got, character(0))
  expect_false(dir.exists(file.path(p$home, built_1201)))
  write_outputs_1201(p$home)
  copy_outputs("v01", home = p$home)
  expect_length(list.files(file.path(p$home, built_1201)), 3)
})

test_that("built_outputs_current passes a current copy, and a project without real output", {
  p <- local_project_1201()
  expect_identical(rows_1201(p$home), pass_1201)
  write_outputs_1201(p$home)
  copy_outputs("v01", home = p$home)
  expect_identical(rows_1201(p$home), pass_1201)
  expect_rule_green("built_outputs_current", project_findings(p$home))
})

test_that("built_outputs_current fails a missing copy, also without the built folder", {
  p <- local_project_1201()
  write_outputs_1201(p$home)
  copy_outputs("v01", home = p$home)
  unlink(file.path(p$home, built_1201, "nonum_n.png"))
  f <- file.path(built_1201, "nonum_n.png")
  expect_identical(
    rows_1201(p$home),
    fail_1201(f, paste0(": there is no copy of ", out_1201, "/nonum_n.png"))
  )
  expect_rule_red("built_outputs_current", project_findings(p$home))
  unlink(file.path(p$home, built_1201), recursive = TRUE)
  expect_identical(
    rows_1201(p$home)$path,
    file.path(
      built_1201,
      c("fig_1_flow_external.txt", "nonum_n.png", "tab_1_cohort_external.txt")
    )
  )
})

test_that("built_outputs_current fails a copy that differs by one byte", {
  p <- local_project_1201()
  write_outputs_1201(p$home)
  copy_outputs("v01", home = p$home)
  f <- file.path(built_1201, "fig_1_flow_external.txt")
  bytes <- readBin(file.path(p$home, f), "raw", 100)
  bytes[1] <- as.raw(bitwXor(as.integer(bytes[1]), 1L))
  writeBin(bytes, file.path(p$home, f))
  expect_identical(
    rows_1201(p$home),
    fail_1201(
      f,
      paste0(": the copy differs from ", out_1201, "/fig_1_flow_external.txt")
    )
  )
})

test_that("built_outputs_current fails a stale figure in the built folder, and passes a file without an output name", {
  p <- local_project_1201()
  write_outputs_1201(p$home)
  copy_outputs("v01", home = p$home)
  write_lines(p$home, file.path(built_1201, "notes.txt"), "notes")
  expect_identical(rows_1201(p$home), pass_1201)
  write_lines(p$home, file.path(built_1201, "fig_2_gone.png"), "old")
  f <- file.path(built_1201, "fig_2_gone.png")
  expect_identical(
    rows_1201(p$home),
    fail_1201(f, paste0(": an output name that is not in ", out_1201, "/"))
  )
})

test_that("built_outputs_current fails a run script without pbn::copy_outputs() of its own version", {
  p <- local_project_1201()
  run <- file.path(p$home, "v01_run.R")
  lines <- readLines(run)
  writeLines(lines[!grepl("copy_outputs", lines)], run)
  no_call <- fail_1201("v01_run.R", ": no call pbn::copy_outputs(\"v01\")")
  expect_identical(rows_1201(p$home), no_call)
  writeLines(sub("\"v01\")$", "\"v02\")", lines), run)
  expect_identical(rows_1201(p$home), no_call)
  writeLines(sub("\"v01\")$", "version = \"v01\")", lines), run)
  expect_identical(rows_1201(p$home), pass_1201)
})

test_that("built_outputs_current fails a call of pbn::copy_outputs() before pbn::make_outputs()", {
  p <- local_project_1201()
  run <- file.path(p$home, "v01_run.R")
  lines <- readLines(run)
  n <- length(lines)
  writeLines(c(lines[seq_len(n - 2)], lines[n], lines[n - 1]), run)
  expect_identical(
    rows_1201(p$home),
    fail_1201(
      "v01_run.R",
      paste0(
        ": the call pbn::copy_outputs(\"v01\") comes before the call ",
        "pbn::make_outputs(), so it copies the output of the run before"
      )
    )
  )
})

test_that("a project on house_2026_11_28 gives no built_outputs_current line", {
  p <- local_project_1201(set = "house_2026_11_28")
  run <- file.path(p$home, "v01_run.R")
  lines <- readLines(run)
  writeLines(lines[!grepl("copy_outputs", lines)], run)
  write_outputs_1201(p$home)
  write_lines(p$home, file.path(built_1201, "fig_2_gone.png"), "old")
  found <- project_findings(p$home)
  expect_false("built_outputs_current" %in% found$rule)
  expect_identical(failed_rules(found), character(0))
})

test_that("the copies of copy_outputs() trip no other rule of house_2026_12_01", {
  p <- local_project_1201()
  write_outputs_1201(p$home)
  # Output names with the extensions of a manuscript and of code, with text
  # that would fail the rules that read a manuscript or code.
  write_lines(
    p$home,
    file.path(out_1201, "nonum_notes.md"),
    "Figure 3 shows it."
  )
  write_lines(
    p$home,
    file.path(out_1201, "nonum_code.R"),
    c(
      "r <- pbn::read_results(\"v02\", scenario = \"known\")",
      "pbn::read_blocks(\"v01\")"
    )
  )
  write_lines(
    p$home,
    file.path(built_1201, "manuscript.qmd"),
    c("```{r}", "r <- pbn::read_results(\"v01\")", "```")
  )
  write_lines(
    p$home,
    file.path(built_1201, "manuscript.md"),
    "Figure 1 shows the flow. Table 1 shows the cohort."
  )
  before <- project_findings(p$home)
  checklist_before <- checklist_manuscript_files(p$home, built_1201, NULL)
  copy_outputs("v01", home = p$home)
  after <- project_findings(p$home)
  expect_identical(failed_rules(before), "built_outputs_current")
  expect_identical(failed_rules(after), character(0))
  expect_identical(
    after$detail[after$status == "WARN"],
    before$detail[before$status == "WARN"]
  )
  expect_identical(
    checklist_manuscript_files(p$home, built_1201, NULL),
    checklist_before
  )
  expect_true(file.exists(file.path(p$home, built_1201, "nonum_code.R")))
})

test_that("rules prints every rule of the set of pbn.yml, with the level after pbn.yml, what it needs, its parameters and its fix", {
  p <- local_project_1201()
  write_lines(
    p$home,
    "pbn.yml",
    c(
      "extends: house_2026_12_01",
      "rules:",
      "  comment_share: off",
      "  loc_per_file:",
      "    level: warn",
      "    limit: 800"
    )
  )
  out <- capture.output(table <- rules(p$home))
  set <- read_house_set("house_2026_12_01")
  defs <- project_rules()
  expect_identical(table$rule, names(set))
  expect_identical(
    out[1],
    "Rules: house_2026_12_01, 2 overrides, 0 allowed paths (pbn.yml)"
  )
  for (rule in names(set)) {
    level <- table$level[table$rule == rule]
    expect_true(
      paste0(rule, " (", toupper(level), ")") %in% out,
      info = rule
    )
    expect_true(paste0("  fix: ", defs[[rule]][[3]]) %in% out, info = rule)
  }
  expect_identical(table$level[table$rule == "comment_share"], "off")
  expect_identical(table$level[table$rule == "loc_per_file"], "warn")
  expect_identical(table$level[table$rule == "lower_case_names"], "fail")
  expect_true("  needs: no capital letter in a name" %in% out)
  expect_true(
    paste0("  needs: ", defs$loc_per_file[[2]](list(limit = 800L))) %in% out
  )
  expect_true("  parameters: limit: 800" %in% out)
  expect_identical(table$parameters[table$rule == "lower_case_names"], "")
})

test_that("rules of a project on house_2026_11_28 prints no rule of house_2026_12_01", {
  p <- local_project_1201(set = "house_2026_11_28")
  out <- capture.output(table <- rules(p$home))
  expect_identical(table$rule, names(read_house_set("house_2026_11_28")))
  expect_false(any(grepl("agents_points_to_rules|built_outputs_current", out)))
})

# The status, the path and the detail of each row of agents_points_to_rules.
agents_rows <- function(home) {
  found <- project_findings(home)
  out <- found[
    found$rule == "agents_points_to_rules",
    c("status", "path", "detail")
  ]
  rownames(out) <- NULL
  return(out)
}

agents_pass <- data.frame(
  status = "PASS",
  path = "",
  detail = paste(
    "AGENTS.md tells an agent to run Rscript -e 'pbn::rules()' before it",
    "writes code"
  )
)

test_that("agents_points_to_rules passes the sentence, also across a line break", {
  p <- local_project_1201()
  expect_identical(agents_rows(p$home), agents_pass)
  write_lines(
    p$home,
    "AGENTS.md",
    c(
      "# Agents",
      "",
      "Before you write code, run",
      "`Rscript -e 'pbn::rules()'`.   It prints the rules."
    )
  )
  expect_identical(agents_rows(p$home), agents_pass)
  expect_rule_green("agents_points_to_rules", project_findings(p$home))
})

test_that("agents_points_to_rules fails a project without AGENTS.md, and an AGENTS.md without the sentence", {
  p <- local_project_1201()
  fix <- paste0(
    "add the line \"Before you write code, run `Rscript -e 'pbn::rules()'`. ",
    "It prints the rules this project is checked against.\" at the top of ",
    "AGENTS.md"
  )
  write_lines(p$home, "AGENTS.md", c("# Agents", "", "Run pbn::rules() first."))
  expect_identical(
    agents_rows(p$home),
    data.frame(
      status = "FAIL",
      path = "AGENTS.md",
      detail = with_fix(
        "agents_points_to_rules",
        paste0(
          "AGENTS.md: it does not hold the sentence Before you write code, ",
          "run `Rscript -e 'pbn::rules()'`"
        ),
        fix
      )
    )
  )
  expect_rule_red("agents_points_to_rules", project_findings(p$home))
  unlink(file.path(p$home, "AGENTS.md"))
  expect_identical(
    agents_rows(p$home),
    data.frame(
      status = "FAIL",
      path = "AGENTS.md",
      detail = with_fix(
        "agents_points_to_rules",
        "AGENTS.md: there is no file",
        fix
      )
    )
  )
})

test_that("a project on house_2026_11_28 gives no agents_points_to_rules line", {
  p <- local_project_1201(set = "house_2026_11_28")
  unlink(file.path(p$home, "AGENTS.md"))
  found <- project_findings(p$home)
  expect_false("agents_points_to_rules" %in% found$rule)
})

test_that("the rules that read each .R file skip an output name in manuscript/built/vNN/", {
  p <- local_project_1201()
  long <- paste0("x", 1:1001, " <- 1")
  write_lines(p$home, file.path(built_1201, "nonum_long.R"), long)
  found <- project_findings(p$home)
  # Without the output folder, the file is a stale output name, so only
  # built_outputs_current fails; loc_per_file skips it.
  expect_identical(failed_rules(found), "built_outputs_current")
  write_lines(p$home, file.path(built_1201, "long.R"), long)
  found <- project_findings(p$home)
  expect_identical(
    found$path[found$rule == "loc_per_file" & found$status == "FAIL"],
    file.path(built_1201, "long.R")
  )
})

test_that("built_outputs_current fails a stale figure when there is no real output folder", {
  p <- local_project_1201()
  write_lines(p$home, file.path(built_1201, "fig_1_old.png"), "old")
  f <- file.path(built_1201, "fig_1_old.png")
  expect_identical(
    rows_1201(p$home),
    fail_1201(f, paste0(": an output name that is not in ", out_1201, "/"))
  )
})

test_that("built_outputs_current fails a run script with pbn::copy_outputs() and no pbn::make_outputs()", {
  p <- local_project_1201()
  run <- file.path(p$home, "v01_run.R")
  lines <- readLines(run)
  writeLines(lines[!grepl("make_outputs(", lines, fixed = TRUE)], run)
  expect_identical(
    rows_1201(p$home),
    fail_1201(
      "v01_run.R",
      ": no call pbn::make_outputs() before the call pbn::copy_outputs(\"v01\")"
    )
  )
})
