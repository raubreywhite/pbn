# rules(), and the rule agents_points_to_rules.

test_that("rules prints every rule of the set of pbn.yml, with the level after pbn.yml, what it needs, its parameters and its fix", {
  p <- local_project()
  write_lines(
    p$home,
    "pbn.yml",
    c(
      house_line,
      "rules:",
      "  comment_share: off",
      "  loc_per_file:",
      "    level: warn",
      "    limit: 800"
    )
  )
  out <- capture.output(table <- rules(p$home))
  set <- read_house_set()
  defs <- project_rules()
  expect_identical(table$rule, names(set))
  expect_identical(
    out[1],
    "Rules: house_2026_12_12, 2 overrides, 0 allowed paths (pbn.yml)"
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
  p <- local_project()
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
  p <- local_project()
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
