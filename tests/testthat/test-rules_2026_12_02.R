# The rules pbn_yml_committed and real_folder_from_server, and the manual files that readme_and_changelog
# reads.

# The status, the path and the detail of each row of the rule `rule`.
rule_rows <- function(home, rule) {
  found <- project_findings(home)
  out <- found[found$rule == rule, c("status", "path", "detail")]
  rownames(out) <- NULL
  return(out)
}

# The PASS row of the rule `rule`, with the text of all_rules().
registry_pass <- function(rule) {
  return(data.frame(
    status = "PASS",
    path = "",
    detail = all_rules()[[rule]]$pass_detail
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

# Makes v001 of the project `p` a one-file version: the call
# pbn::initialize_project() of v001_run.R gives the paths of the server.
make_one_file_1202 <- function(p) {
  file <- file.path(p$home, "v001_run.R")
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

test_that("pbn_yml_committed passes outside git, and in git when pbn.yml has no uncommitted change", {
  p <- local_project()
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
  p <- local_project()
  git_commit_1202(p$home)
  write_lines(
    p$home,
    "pbn.yml",
    c(house_line, "rules:", "  comment_share: off")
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
  q <- local_project()
  git_commit_1202(q$home, leave_out = "pbn.yml")
  expect_identical(
    rule_rows(q$home, "pbn_yml_committed")$detail,
    with_fix(
      "pbn_yml_committed",
      "pbn.yml: changed since the last commit (git status: ??)"
    )
  )
})

test_that("real_folder_from_server fails each file and folder of real/ in a one-file version but export_blocks.txt, blocks.qs2 and session_info.txt", {
  p <- local_project()
  make_one_file_1202(p)
  real <- "results/v001/real"
  write_lines(p$home, file.path(real, "export_blocks.txt"), "pages")
  write_lines(p$home, file.path(real, "blocks.qs2"), "x")
  write_lines(p$home, file.path(real, "other", "fig_1_x.png"), "png")
  qs2::qs_save(valid_results(), file.path(p$home, real, "results.qs2"))
  found <- project_findings(p$home)
  expect_rule_red("real_folder_from_server", found)
  why <- paste(
    "v001 is a one-file version, so results/v001/real/ holds only",
    "export_blocks.txt, blocks.qs2 and session_info.txt, which come back",
    "from the server"
  )
  expect_identical(
    rule_rows(p$home, "real_folder_from_server"),
    rbind(
      fail_row("real_folder_from_server", file.path(real, "other"), why),
      fail_row("real_folder_from_server", file.path(real, "results.qs2"), why)
    )
  )
})

test_that("real_folder_from_server passes export_blocks.txt, blocks.qs2 and session_info.txt in a one-file version, and reads no other version", {
  p <- local_project()
  make_one_file_1202(p)
  real <- "results/v001/real"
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
  q <- local_project()
  dir.create(file.path(q$home, real), recursive = TRUE)
  qs2::qs_save(valid_results(), file.path(q$home, real, "results.qs2"))
  expect_identical(
    rule_rows(q$home, "real_folder_from_server"),
    registry_pass("real_folder_from_server")
  )
})

test_that("readme_and_changelog fails a manual file that the section of its version does not name", {
  p <- local_project()
  write_lines(p$home, "manuscript/manual/v001_m01_AB.docx", "")
  write_lines(p$home, "manuscript/manual/v001_m01_AB_si.docx", "")
  # The section ## v002 names v001_m01_AB.docx, and the section ## v001 does not.
  write_lines(
    p$home,
    "CHANGELOG.md",
    c(
      "# Changelog",
      "",
      "## v002",
      "",
      "- v001_m01_AB.docx and v001_m01_AB_si.docx.",
      "",
      "## v001",
      "",
      "- First version."
    )
  )
  found <- project_findings(p$home)
  expect_rule_red("readme_and_changelog", found)
  expect_identical(
    rule_rows(p$home, "readme_and_changelog"),
    data.frame(
      status = "FAIL",
      path = "CHANGELOG.md",
      detail = with_fix(
        "readme_and_changelog",
        paste0(
          "CHANGELOG.md: the section \"## v001\" does not name ",
          c(
            "manuscript/manual/v001_m01_AB.docx",
            "manuscript/manual/v001_m01_AB_si.docx"
          )
        )
      )
    )
  )
})

test_that("readme_and_changelog passes when the section of each version names its manual files", {
  p <- local_project()
  write_lines(p$home, "manuscript/manual/v001_m01_AB.docx", "")
  write_lines(
    p$home,
    "CHANGELOG.md",
    c("# Changelog", "", "## v001", "", "- v001_m01_AB.docx: the edits of AB.")
  )
  found <- project_findings(p$home)
  expect_rule_green("readme_and_changelog", found)
  expect_identical(
    rule_rows(p$home, "readme_and_changelog")$detail,
    all_rules()$readme_and_changelog$pass_detail
  )
})

test_that("readme_and_changelog needs the whole file name: a longer name does not name it, and quotes, brackets and a full stop do", {
  p <- local_project()
  write_lines(p$home, "manuscript/manual/v001_m01_AB.docx", "")
  status_for <- function(line) {
    write_lines(
      p$home,
      "CHANGELOG.md",
      c("# Changelog", "", "## v001", "", line)
    )
    return(rule_rows(p$home, "readme_and_changelog")$status)
  }
  for (line in c("- v001_m01_AB.docx.bak: a copy.", "- xv01_AB.docx: other.")) {
    expect_identical(status_for(line), "FAIL", label = line)
  }
  expect_rule_red("readme_and_changelog", project_findings(p$home))
  for (line in c(
    "- `v001_m01_AB.docx`: the edits of AB.",
    "- The edits of AB (v001_m01_AB.docx).",
    "- AB edited v001_m01_AB.docx."
  )) {
    expect_identical(status_for(line), "PASS", label = line)
  }
  expect_rule_green("readme_and_changelog", project_findings(p$home))
})
