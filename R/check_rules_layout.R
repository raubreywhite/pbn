# The rules of check_project() that the set house_2026_12_02 adds:
# pbn_yml_committed, draft_manuscript_names, built_layout and
# real_folder_from_server.

# The folder in manuscript/built/vNN/ that holds the sources of the
# manuscript: the .qmd and .md files, _setup.R, references.bib,
# reference.docx and the notes.
built_resources <- "resources"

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
# The rule is about the Word drafts. Any other file passes, because
# built_reads_source sends a manuscript on fake numbers, with its .qmd, .md
# and _setup.R, to manuscript/draft/.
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
      ": the name of a Word draft must be vNN_<INITIALS>.docx or ",
      "vNN_<INITIALS>_<suffix>.docx",
      recycle0 = TRUE
    )
  ))
}

# The rule built_layout: the top of manuscript/built/vNN/ of the newest run
# version holds only .docx files, the files with an output name of
# copy_outputs(), and the folder resources/. reference.docx goes in
# resources/ too, because render_built() uses it there and never moves it.
# project_entries() leaves out the Word lock files ~$*, so the rule ignores
# them: Word writes one while a file is open and deletes it on close.
# Without a run script or without the folder, there is no finding.
rule_built_layout <- function(path) {
  rule <- "built_layout"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  built <- built_folder(sprintf("v%02d", max(version_number(runs))))
  entries <- project_entries(path)
  top <- entries[dirname(entries) == built]
  folder <- dir.exists(file.path(path, top))
  name <- basename(top)
  ok <- (folder & name == built_resources) |
    (!folder &
      ((grepl("\\.docx$", name) & name != "reference.docx") |
        is_output_name(name)))
  bad <- sort(top[!ok], method = "radix")
  return(project_row(
    rule,
    "FAIL",
    bad,
    paste0(
      bad,
      ": the top of ",
      built,
      "/ holds only the .docx files, the copies of pbn::copy_outputs() and ",
      "the folder resources/",
      recycle0 = TRUE
    )
  ))
}

# The files that vNN_results/real/ of a one-file version holds: the pages
# export_blocks.txt of pbn::export_blocks(), which a person saves from the
# server, and the blocks.qs2 and session_info.txt that pbn::import_blocks()
# writes from them. No
# other function of pbn writes real/ on this computer in a one-file
# project: the run writes the scenario "real" to fake/, see scenario_dir(),
# and check_one_file() writes real/ of a temporary folder.
real_from_server <- c(export_blocks_file, blocks_qs2_file, session_info_file)

# The folders of real/ that pbn::make_figures() writes in a one-file
# version, from the set house_2026_12_03.
real_output_folders <- c("output", "output_fake_data")

# The rule real_folder_from_server: in a one-file version, see
# is_one_file_version(), vNN_results/real/ of the newest run version holds
# only the files of real_from_server. A folder there is a finding too. The
# rule reads the disk, because git ignores the results folder. The files of
# an OS or an editor, and the Word lock files, do not count.
rule_real_folder_from_server <- function(path, set = "house_2026_12_02") {
  rule <- "real_folder_from_server"
  runs <- run_scripts(path)
  if (length(runs) == 0) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  version <- sprintf("v%02d", max(version_number(runs)))
  if (!is_one_file_version(version, path)) {
    return(project_row(rule, "FAIL", character(0), character(0)))
  }
  real <- paste0(version, "_results/real")
  found <- list.files(file.path(path, real), all.files = TRUE, no.. = TRUE)
  is_file <- !dir.exists(file.path(path, real, found))
  # From the set house_2026_12_03, pbn::make_figures() writes the output
  # folders of real/ from the imported blocks.
  folders <- if (set_is_from(set, "house_2026_12_03")) real_output_folders
  ok <- (is_file & found %in% real_from_server) |
    (!is_file & found %in% folders) |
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
