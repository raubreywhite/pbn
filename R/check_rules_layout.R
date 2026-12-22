# The rules of check_project() on the layout:
# pbn_yml_committed, draft_manuscript_names and real_folder_from_server.

# The rule pbn_yml_committed: in a git repository, pbn.yml has no change
# that is not committed. `git status --porcelain -- pbn.yml` prints nothing.
# An untracked pbn.yml counts as a change. Outside git, it has nothing to
# compare.
rule_pbn_yml_committed <- function(path) {
  rule <- "pbn_yml_committed"
  git <- git_binary()
  if (!nzchar(git)) {
    return(project_row(
      rule,
      "PASS",
      "",
      "git is not installed, so nothing to compare"
    ))
  }
  if (!in_git_repository(git, path)) {
    return(project_row(
      rule,
      "PASS",
      "",
      "the project is not a git repository, so nothing to compare"
    ))
  }
  status <- git_lines(
    git,
    c("-C", shQuote(path), "status", "--porcelain", "--", rules_file),
    path
  )
  status <- status[nzchar(status)]
  if (length(status) == 0) {
    return(project_row(rule, "PASS", "", "pbn.yml has no uncommitted change"))
  }
  return(project_row(
    rule,
    "WARN",
    rules_file,
    paste0(
      "pbn.yml: changed since the last commit (git status: ",
      trimws(substr(status[1], 1, 2)),
      ")"
    )
  ))
}

# The rule draft_manuscript_names: each .docx file at any depth under
# manuscript/draft/ has a name of manual_pattern, as in manuscript/manual/.
# The rule is about the Word drafts, and any other file passes.
rule_draft_manuscript_names <- function(path) {
  entries <- project_entries(path)
  docx <- entries[
    startsWith(entries, "manuscript/draft/") &
      grepl("\\.docx$", entries, ignore.case = TRUE) &
      !dir.exists(file.path(path, entries))
  ]
  bad <- docx[!grepl(manual_pattern, basename(docx))]
  return(project_row(
    "draft_manuscript_names",
    "FAIL",
    bad,
    paste0(
      bad,
      ": the name of a Word draft must be vNNN_mKK_<INITIALS>.docx or ",
      "vNNN_mKK_<INITIALS>_<suffix>.docx",
      recycle0 = TRUE
    )
  ))
}

# The files that results/vNNN/real/ of a one-file version holds: the pages
# export_blocks.txt of pbn::export_blocks(), which a person saves from the
# server, and the blocks.qs2 and session_info.txt that pbn::import_blocks()
# writes from them. No
# other function of pbn writes real/ on this computer in a one-file
# project: the run writes the scenario "real" to fake/, see scenario_dir(),
# and check_one_file() writes real/ of a temporary folder.
real_from_server <- c(export_blocks_file, blocks_qs2_file, session_info_file)

# What pbn::make_outputs() writes into real/ of a one-file version from the
# imported blocks.
real_output_items <- c("output", "output.drawn.tsv")

# The rule real_folder_from_server: in a one-file version, see
# is_one_file_version(), results/vNNN/real/ of the newest run version holds
# only the files of real_from_server. A folder there is a finding too. The
# rule reads the disk, because git ignores the results folder. The files of
# an OS or an editor, and the Word lock files, do not count.
rule_real_folder_from_server <- function(path) {
  rule <- "real_folder_from_server"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  version <- sprintf("v%03d", max(version_number(runs)))
  if (!is_one_file_version(version, path)) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  real <- paste0("results/", version, "/real")
  found <- list.files(file.path(path, real), all.files = TRUE, no.. = TRUE)
  is_file <- !dir.exists(file.path(path, real, found))
  ok <- (is_file & found %in% real_from_server) |
    found %in% real_output_items |
    found %in% dropping_files |
    startsWith(found, "~$")
  bad <- paste0(real, "/", sort(found[!ok], method = "radix"), recycle0 = TRUE)
  return(project_row(
    rule,
    "FAIL",
    bad,
    paste0(
      bad,
      ": ",
      version,
      " is a one-file version, so ",
      real,
      "/ holds only ",
      paste(real_from_server[-3], collapse = ", "),
      " and ",
      real_from_server[3],
      ", which come back from the server",
      recycle0 = TRUE
    )
  ))
}
