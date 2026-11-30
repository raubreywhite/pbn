# The PASS details that name the newest version since pbn 2026.12.13. For
# each rule, the start of the detail before that version and the start now.
# The tests that compare with the output of an older pbn map one to the
# other.
newest_pass_details <- list(
  run_script_initialises = c(
    "every vNN_run.R calls",
    "the newest vNN_run.R calls"
  ),
  results_contract = c(
    "every vNN_results/<scenario>/results.qs2",
    "in the newest version, every vNN_results/<scenario>/results.qs2"
  ),
  scenario_checks = c(
    "every vNN_results/<scenario>/check.csv passes",
    "every vNN_results/<scenario>/check.csv of the newest version passes"
  ),
  real_results_are_fake = c(
    "no real results on the disk",
    "no real results of the newest version"
  ),
  no_local_copy_of_pbn_function = c(
    "no vNN_functions/ file",
    "no file of the newest vNN_functions/"
  ),
  loc_per_file = c("no .R file", "no .R file outside the older versions"),
  cyclomatic_complexity = c(
    "no function of an .R file",
    "no function of an .R file outside the older versions"
  ),
  no_environment_variables = c(
    "no Sys.getenv or Sys.setenv in a run script or a functions folder",
    paste(
      "no Sys.getenv or Sys.setenv in the run script or the functions",
      "folder of the newest version"
    )
  ),
  no_local_assign = c("no .R file", "no .R file outside the older versions"),
  no_absolute_paths = c("no .R file", "no .R file outside the older versions"),
  no_plot_title = c("no .R file", "no .R file outside the older versions"),
  no_plot_subtitle = c("no .R file", "no .R file outside the older versions"),
  no_plot_caption = c("no .R file", "no .R file outside the older versions"),
  blocks_list = c(
    "blocks, when a functions folder has it",
    "blocks, when the newest functions folder has it"
  ),
  no_cross_version_reads = c(
    "no string in a run script or a functions folder names another version",
    paste(
      "no string in the run script or the functions folder of the newest",
      "version names another version"
    )
  ),
  no_escape_hatches = c(
    "no run script or functions folder calls",
    "neither the run script nor the functions folder of the newest version calls"
  ),
  comment_share = c(
    "no run script or .R file of a functions folder has more than",
    paste(
      "neither the run script nor an .R file of the functions folder of the",
      "newest version has more than"
    )
  )
)

# The details `detail` of the PASS lines of the rules `rule`, with the start
# `from` (1, before, or 2, now) of newest_pass_details() changed into the
# start `to`. Each other detail stays.
map_pass_details <- function(rule, detail, from, to) {
  for (r in intersect(names(newest_pass_details), rule)) {
    start <- newest_pass_details[[r]][[from]]
    hit <- rule == r & startsWith(detail, start)
    detail[hit] <- paste0(
      newest_pass_details[[r]][[to]],
      substring(detail[hit], nchar(start) + 1)
    )
  }
  return(detail)
}

# The lines "PASS  <rule>  <detail>" of `lines` with the details of before
# pbn 2026.12.13 changed into those of now. Each other line stays.
new_pass_lines <- function(lines) {
  pass <- grepl("^PASS  [a-z_]+  ", lines)
  rule <- sub("^PASS  ([a-z_]+)  .*$", "\\1", lines[pass])
  detail <- sub("^PASS  [a-z_]+  ", "", lines[pass])
  lines[pass] <- paste0(
    "PASS  ",
    rule,
    "  ",
    map_pass_details(rule, detail, 1, 2)
  )
  return(lines)
}
