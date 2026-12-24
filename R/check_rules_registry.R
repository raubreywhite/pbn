# The registry of check_all(): the rules of pbn, then those of writeit, then the general
# rules of checkit. The rule functions of pbn are in the files check_rules*.R.

# The rules of check_all() in the order that it runs them.
all_rules <- function() {
  return(checkit::compose_rules(
    pbn_rules(),
    writeit_rules_of_pbn(),
    checkit::general_rules(general_texts())
  ))
}

# The rules of pbn: those on the code and the layout, then those on the results.
pbn_rules <- function() {
  return(c(layout_registry(), results_registry()))
}

layout_registry <- function() {
  return(list(
    run_script_initialises = checkit::rule(
      rule_run_script_initialises,
      "the newest vNNN_run.R calls pbn::initialize_project() with its own version",
      "call pbn::initialize_project(version = \"vNNN\") in it"
    ),
    version_items_complete = checkit::rule(
      rule_version_items_complete,
      "every vNNN_run.R has a vNNN_functions/, and the reverse",
      paste(
        "create the missing vNNN_run.R or vNNN_functions/, or delete the one",
        "that is there"
      )
    ),
    unknown_path = checkit::rule(
      rule_unknown_path,
      paste(
        "the house layout names every path at the top level, in results/ and in",
        "manuscript/"
      ),
      paste(
        "move it into a folder of the layout, such as adhoc/ or archive/, or",
        "delete it"
      )
    ),
    no_cross_version_reads = checkit::rule(
      rule_no_cross_version_reads,
      paste(
        "no string in the run script or the functions folder of the newest",
        "version names another version or adhoc/"
      ),
      "move the shared code into the functions folder of this version"
    ),
    no_local_copy_of_pbn_function = checkit::rule(
      rule_no_local_copy_of_pbn_function,
      "no file of the newest vNNN_functions/ defines a pbn export",
      paste(
        "rename the function, or use the pbn export and correct any fault in",
        "pbn"
      )
    ),
    agents_points_to_rules = checkit::rule(
      rule_agents_points_to_rules,
      paste(
        "AGENTS.md tells an agent to run pbn::rules() before it writes code, and",
        "pbn::check_all() before it reports"
      ),
      paste0("add this line at the top of AGENTS.md: ", agents_rules_sentence)
    ),
    pbn_yml_committed = checkit::rule(
      rule_pbn_yml_committed,
      "pbn.yml has no uncommitted change",
      paste(
        "commit pbn.yml after the person who decides the rules confirms the",
        "change, or restore it with git restore pbn.yml"
      )
    ),
    readme_and_changelog = checkit::rule(
      rule_readme_and_changelog,
      paste(
        "README.md and CHANGELOG.md exist, and CHANGELOG.md has a section",
        "## vNNN for every version, a section ## vNNN_mKK for every draft, and",
        "the name of every manuscript/manual/vNNN_mKK_<INITIALS>.docx in one of",
        "the two"
      ),
      changelog_fix
    )
  ))
}

results_registry <- function() {
  return(list(
    results_pbn = checkit::rule(
      rule_results_pbn,
      paste(
        "in every results/vNNN/<scenario>/ of the newest version, the results",
        "files pass the checks of pbn, and come from the run script, the",
        "files of the functions folder and the data files that are there now"
      ),
      paste(
        "run vNNN_run.R again, or delete the scenario folder when CFG$scenarios",
        "has no such scenario"
      ),
      locked_reason = paste(
        "It keeps data for each person out of the results files that git",
        "tracks."
      )
    ),
    data_file_times = checkit::rule(
      rule_data_file_times,
      paste(
        "each data file of the real results of the newest version has the time",
        "that it had in the run, or the results hold its md5"
      ),
      paste(
        "run vNNN_run.R again. A copy of a file has another time too, and then",
        "the results stay the same"
      )
    ),
    scenario_checks = checkit::rule(
      rule_scenario_checks,
      "every results/vNNN/<scenario>/check.csv of the newest version passes",
      paste(
        "correct the analysis, and run the scenario again with pbn::run_plan()",
        "and pbn::save_results()"
      )
    ),
    estimates_checked = checkit::rule(
      rule_estimates_checked,
      paste(
        "for each analysis kind without control = TRUE, an assertion of a fake",
        "scenario fails when the numbers of the kind change, or pbn.yml has a",
        "written reason"
      ),
      paste(
        "add an assertion on the numbers of the kind to an expect_<scenario>(),",
        "and run vNNN_run.R again. For a kind that needs no check, a person writes",
        "the reason in pbn.yml, under rules: estimates_checked: {without_check:",
        "{<kind>: \"<reason>\"}}"
      ),
      check_params = check_without_check
    ),
    fake_displays = checkit::rule(
      rule_fake_displays,
      paste(
        "when manuscript/blocks.R declares a figure or a table, the newest version",
        "has the output of one scenario or more with fake data"
      ),
      paste(
        "set output = TRUE for one fake scenario of CFG$scenarios, and run",
        "vNNN_run.R again"
      )
    ),
    fake_data_names = checkit::rule(
      rule_fake_data_names,
      paste(
        "every output file of a scenario with fake data, and no file",
        "elsewhere, has a name that starts with fake_data_"
      ),
      paste(
        "write the output with pbn::make_outputs(), and rename any other file",
        "whose name starts with fake_data_"
      ),
      locked_reason = paste(
        "It keeps the output of fake data apart from the output of real data."
      )
    ),
    real_results_are_fake = checkit::rule(
      rule_real_results_are_fake,
      "no real results of the newest version come from fake real data",
      paste(
        "run the scenario \"real\" again with",
        "pbn::initialize_project(fake_real_data = FALSE)"
      )
    ),
    real_folder_from_server = checkit::rule(
      rule_real_folder_from_server,
      paste(
        "in a one-file version, results/vNNN/real/ of the newest version",
        "holds only export_blocks.txt and the blocks.qs2 and",
        "session_info.txt of pbn::import_blocks()"
      ),
      paste(
        "move it out of results/vNNN/real/: the run on this computer writes",
        "the scenario \"real\" to results/vNNN/fake/"
      )
    ),
    built_reads_source = checkit::rule(
      rule_built_reads_source,
      paste(
        "the newest draft does not name read_results(). In a one-file version with",
        "an imported results/vNNN/real/blocks.qs2, it reads that file and no other",
        ".qs2 file"
      ),
      paste(
        "read results/vNNN/<scenario>/blocks.qs2 with writeit::read_blocks() or",
        "writeit::txt() in the files of resources/. In a one-file version, name",
        "../../../../results/vNNN/real/blocks.qs2 and no other .qs2 file there"
      )
    ),
    no_nonum_outputs = checkit::rule(
      rule_no_nonum_outputs,
      paste(
        "no output name of the newest version, and no sheet name of an .xlsx",
        "output, starts with nonum_"
      ),
      "give the output the number of its display in the manuscript, or remove it",
      locked_reason = paste(
        "It fails each output name and sheet name that starts with nonum_."
      )
    )
  ))
}

# The rules of writeit, with the scenario folders of pbn. The rules that read each of
# them have the texts of pbn, because the text of writeit names the paths of the set, and
# its fix names a function that the run script of pbn calls.
writeit_rules_of_pbn <- function() {
  rules <- with_scenarios(writeit::writeit_rules())
  texts <- list(
    results_contract = c(
      paste(
        "every results.qs2 and sim_NNNN.qs2 in results/vNNN/<scenario>/ of the",
        "newest version passes writeit::check_results()"
      ),
      "run vNNN_run.R again, which writes the file again"
    ),
    results_current = c(
      paste(
        "every results/vNNN/<scenario>/results.qs2 of the newest version comes",
        "from the functions folder on the disk now"
      ),
      "run vNNN_run.R again"
    ),
    check_blocks = c(
      paste(
        "every results/vNNN/<scenario>/blocks.qs2 of the newest version comes",
        "from the results and the blocks of manuscript/blocks.R as they are now"
      ),
      "declare the blocks in manuscript/blocks.R, and run vNNN_run.R again"
    ),
    drawings_current = c(
      paste(
        "every figure and table in results/vNNN/<scenario>/output/ of the newest",
        "version is one of a block, and is not older than its values and its code"
      ),
      paste(
        "run pbn::make_outputs(), or move a file that no block has out of the",
        "output folder. For a scenario without output in CFG$scenarios, delete",
        "output/ and output.drawn.tsv"
      )
    )
  )
  for (name in names(texts)) {
    rules[[name]]$pass_detail <- texts[[name]][1]
    rules[[name]]$fix <- texts[[name]][2]
  }
  return(rules)
}

# The texts of pbn for the general rules, see checkit::general_rules().
general_texts <- function() {
  return(list(
    frozen_versions_unchanged = list(
      pass_detail = paste(
        "every version but the newest has a vNNN.frozen.md5, and no file of a",
        "frozen version or draft changed"
      ),
      fix = frozen_fix,
      writer = frozen_writer
    ),
    changelog_with_code = list(
      pass_detail = paste(
        "every uncommitted change to the run script, the functions folder or the",
        ".R files of manuscript/ comes with a change to CHANGELOG.md"
      ),
      fix = paste(
        "add what changed and why to CHANGELOG.md, under the section of the",
        "version"
      )
    ),
    gitexclude_not_tracked = list(
      holds = "data for each person",
      locked_reason = "It keeps the files with data for each person out of git."
    ),
    no_environment_variables = list(
      fix = paste(
        "put the value in CFG, and the folder of data in the argument",
        "folders of pbn::initialize_project()"
      )
    ),
    no_absolute_paths = list(
      exempt_calls = c(pbn = "initialize_project"),
      fix = paste(
        "start a path to data from pbn::folder(), and draw each output with a",
        "block of manuscript/blocks.R"
      )
    )
  ))
}
