# The registry of the rules of check_project(): project_rules(). The rule
# functions are in check_rules.R and in the files check_rules_*.R.

# The rules in the order that check_project() prints them, with the detail of
# the PASS line. A rule with parameters has a function of its entry in the
# rules of the project, see read_rules(), that gives the detail.
project_rules <- function() {
  return(list(
    lower_case_names = list(
      rule_lower_case_names,
      "no capital letter in a name",
      "rename it in lower case"
    ),
    run_script_initialises = list(
      rule_run_script_initialises,
      "the newest vNN_run.R calls pbn::initialize_project() with its own version",
      "call pbn::initialize_project(version = \"vNN\") in it"
    ),
    version_items_complete = list(
      rule_version_items_complete,
      "every vNN_run.R has a vNN_functions/, and the reverse",
      paste(
        "create the missing vNN_run.R or vNN_functions/, or delete the one",
        "that is there"
      )
    ),
    frozen_versions_unchanged = list(
      rule_frozen_versions_unchanged,
      paste(
        "every version but the newest has a vNN_frozen.md5, and no file of a",
        "frozen version changed after pbn::freeze_version()"
      ),
      frozen_fix
    ),
    readme_and_changelog = list(
      rule_readme_and_changelog,
      paste(
        "README.md and CHANGELOG.md exist, CHANGELOG.md has a section ## vNN",
        "for every version, and the section ## vNN names every",
        "manuscript/manual/vNN_<INITIALS>.docx"
      ),
      "create the missing file, or add the missing section ## vNN to CHANGELOG.md"
    ),
    agents_points_to_rules = list(
      rule_agents_points_to_rules,
      paste(
        "AGENTS.md tells an agent to run Rscript -e 'pbn::rules()' before it",
        "writes code"
      ),
      paste0(
        "add the line \"",
        agents_rules_sentence,
        " It prints the rules this project is checked against.\" at the top ",
        "of AGENTS.md"
      )
    ),
    changelog_with_code = list(
      rule_changelog_with_code,
      paste(
        "every uncommitted change to a vNN_run.R or a file under",
        "vNN_functions/ comes with a change to CHANGELOG.md"
      ),
      paste(
        "add what changed and why to CHANGELOG.md, under the section of the",
        "version"
      )
    ),
    pbn_yml_committed = list(
      rule_pbn_yml_committed,
      "pbn.yml has no uncommitted change",
      paste(
        "commit pbn.yml after the person who decides the rules confirms the",
        "change, or restore it with git restore pbn.yml"
      )
    ),
    results_contract = list(
      rule_results_contract,
      paste(
        "in the newest version, every vNN_results/<scenario>/results.qs2 and each",
        "vNN_results/<scenario>/sims_gitexclude/sim_NNNN.qs2 on the disk",
        "passes check_results()"
      ),
      paste(
        "delete the file, and write it again with pbn::run_plan() and",
        "pbn::save_results()"
      )
    ),
    results_current = list(
      rule_results_current,
      paste(
        "in the newest version, every vNN_results/<scenario>/results.qs2",
        "comes from the run script and the functions folder on the disk now"
      ),
      "run vNN_run.R again"
    ),
    gitexclude_not_tracked = list(
      rule_gitexclude_not_tracked,
      "git tracks no path with gitexclude in its name",
      paste(
        "remove the path from git with git rm --cached, and add the line",
        "*gitexclude* to .gitignore"
      )
    ),
    scenario_checks = list(
      rule_scenario_checks,
      "every vNN_results/<scenario>/check.csv of the newest version passes",
      paste(
        "correct the analysis, and run the scenario again with pbn::run_plan()",
        "and pbn::save_results()"
      )
    ),
    manual_manuscript_names = list(
      rule_manual_manuscript_names,
      "every file in manuscript/manual/ is named vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx",
      "rename it to vNN_<INITIALS>.docx, for example v01_AB.docx, or vNN_<INITIALS>_<suffix>.docx, for example v01_AB_si.docx"
    ),
    draft_manuscript_names = list(
      rule_draft_manuscript_names,
      "every .docx file under manuscript/draft/ is named vNN_<INITIALS>.docx or vNN_<INITIALS>_<suffix>.docx",
      "rename the Word draft to vNN_<INITIALS>.docx, for example v01_AB.docx, or vNN_<INITIALS>_<suffix>.docx, for example v01_AB_si.docx"
    ),
    manuscript_reads_real = list(
      rule_manuscript_reads_real,
      "manuscript/built/ reads only the real results",
      "remove the argument scenario from the call"
    ),
    built_reads_own_version = list(
      rule_built_reads_own_version,
      "every read_results() call in manuscript/built/vNN/ reads the version vNN",
      paste(
        "read the version of the folder, as in read_results(\"vNN\"), or move",
        "the file to the folder of the version that it reads"
      )
    ),
    built_reads_source = list(
      rule_built_reads_source,
      paste(
        "every manuscript in manuscript/built/vNN/ reads the numbers of its",
        "source: an imported vNN_results/real/blocks.qs2 of real pages with",
        "read_blocks() or txt() in a one-file version, and no read_blocks()",
        "in another version"
      ),
      paste(
        "in a one-file version, read the numbers with pbn::read_blocks() or",
        "pbn::txt() after pbn::import_blocks() of the pages of the server,",
        "and keep a manuscript on fake numbers in manuscript/draft/; in",
        "another version, read them with pbn::read_results() or pbn::txt()"
      )
    ),
    built_has_run = list(
      rule_built_has_run,
      "every folder manuscript/built/vNN/ has a vNN_run.R",
      paste(
        "move the folder to the version of the run that it reads, or create",
        "the run script of the version"
      )
    ),
    built_outputs_current = list(
      rule_built_outputs_current,
      paste(
        "the newest vNN_run.R calls pbn::copy_outputs(\"vNN\") after",
        "pbn::make_outputs(), every file of vNN_results/real/output/ has a",
        "copy of the same md5 in manuscript/built/vNN/, and no other file",
        "there has an output name"
      ),
      paste(
        "call pbn::copy_outputs(\"vNN\") in vNN_run.R after",
        "pbn::make_outputs(), and run vNN_run.R again"
      )
    ),
    built_layout = list(
      rule_built_layout,
      paste(
        "the top of manuscript/built/vNN/ of the newest run version holds",
        "only .docx files, the copies of pbn::copy_outputs() and the folder",
        "resources/"
      ),
      paste(
        "move it to resources/ in the same folder, where pbn::render_built()",
        "renders the .qmd files"
      )
    ),
    manual_not_ahead = list(
      rule_manual_not_ahead,
      paste(
        "every manuscript/manual/vNN_<INITIALS>.docx is older than the newest",
        "run version"
      ),
      paste(
        "start the next run version with the call of pbn::new_version() in",
        "the detail"
      )
    ),
    manual_has_supplement = list(
      rule_manual_has_supplement,
      paste(
        "every manuscript/manual/vNN_<INITIALS>.docx of the newest manual",
        "version NN has a supplement",
        "manuscript/manual/vMM_<INITIALS>_si.docx of any initials with MM at",
        "or below NN"
      ),
      paste(
        "add the supplement manuscript/manual/vNN_<INITIALS>_si.docx, or",
        "turn the rule off with the line manual_has_supplement: off under",
        "rules: in pbn.yml"
      )
    ),
    manual_si_has_main = list(
      rule_manual_si_has_main,
      paste(
        "every manuscript/manual/vNN_<INITIALS>_si.docx has the main file",
        "manuscript/manual/vNN_<INITIALS>.docx"
      ),
      paste(
        "add the main file manuscript/manual/vNN_<INITIALS>.docx with the",
        "version and the initials of the _si file, or rename the _si file"
      )
    ),
    fake_data_names = list(
      rule_fake_data_names,
      paste(
        "every file in an output_fake_data/ folder, and no file elsewhere,",
        "has a name that starts with fake_data_"
      ),
      paste(
        "write the output of fake data with pbn::make_outputs(), and rename",
        "any other file whose name starts with fake_data_"
      )
    ),
    no_local_copy_of_pbn_function = list(
      rule_no_local_copy_of_pbn_function,
      "no file of the newest vNN_functions/ defines a pbn export",
      paste(
        "rename the function, or use the pbn export and correct any fault in",
        "pbn"
      )
    ),
    loc_per_file = list(
      rule_loc_per_file,
      function(entry) {
        return(paste0(
          "no .R file outside the older versions has more than ",
          entry$limit,
          " code lines"
        ))
      },
      "split the file into smaller files"
    ),
    cyclomatic_complexity = list(
      rule_cyclomatic_complexity,
      function(entry) {
        return(paste0(
          "no function of an .R file outside the older versions has a cyclomatic complexity above ",
          entry$limit
        ))
      },
      "split the function into smaller functions"
    ),
    comment_share = list(
      rule_comment_share,
      comment_share_pass_detail,
      "move the explanation to README.md (why) or CHANGELOG.md (what changed)"
    ),
    no_environment_variables = list(
      rule_no_environment_variables,
      "no Sys.getenv or Sys.setenv in the run script or the functions folder of the newest version",
      paste(
        "put the value in CFG, and the folder of data in the argument",
        "folders of pbn::initialize_project()"
      )
    ),
    no_cross_version_reads = list(
      rule_no_cross_version_reads,
      paste(
        "no string in the run script or the functions folder of the newest",
        "version names another version or adhoc/"
      ),
      "move the shared code into the functions folder of this version"
    ),
    no_local_assign = list(
      rule_no_local_assign,
      function(entry) return(local_assign_pass_detail(entry$forbid)),
      "return the value from a function, and assign it with <- where it is used"
    ),
    no_escape_hatches = list(
      rule_no_escape_hatches,
      paste(
        "neither the run script nor the functions folder of the newest version calls",
        or_list(paste0(names(escape_hatch_calls), "()"))
      ),
      paste(
        "remove the call and let the warning or the error show, or allow the",
        "path in pbn.yml with a reason in a comment"
      )
    ),
    no_absolute_paths = list(
      rule_no_absolute_paths,
      paste(
        "no .R file outside the older versions has an absolute path or a file.path() from a string,",
        "outside the arguments of pbn::initialize_project()"
      ),
      paste(
        "start a path to data from pbn::folder(), and a path for output from",
        "the argument dir of the output function of pbn::make_outputs()"
      )
    ),
    no_plot_title = list(
      rule_no_plot_title,
      "no .R file outside the older versions gives a figure a title",
      paste(
        "remove the title, because the legend of a figure belongs in the",
        "manuscript, or allow the path in pbn.yml"
      )
    ),
    no_plot_subtitle = list(
      rule_no_plot_subtitle,
      "no .R file outside the older versions gives a figure a subtitle",
      paste(
        "remove the subtitle, because the legend of a figure belongs in the",
        "manuscript, or allow the path in pbn.yml"
      )
    ),
    no_plot_caption = list(
      rule_no_plot_caption,
      "no .R file outside the older versions gives a figure a caption",
      paste(
        "remove the caption, because the legend of a figure belongs in the",
        "manuscript, or allow the path in pbn.yml"
      )
    ),
    blocks_list = list(
      rule_blocks_list,
      paste(
        "blocks, when the newest functions folder has it, is a list of named",
        "functions in vNN_functions/blocks.R, and no other code uses a name",
        "of that file"
      ),
      paste(
        "keep the list blocks and the functions of the blocks in",
        "vNN_functions/blocks.R only, and use none of its names in another",
        "file"
      )
    ),
    real_results_are_fake = list(
      rule_real_results_are_fake,
      "no real results of the newest version come from fake real data",
      paste(
        "run the scenario \"real\" again with",
        "pbn::initialize_project(fake_real_data = FALSE)"
      )
    ),
    real_folder_from_server = list(
      rule_real_folder_from_server,
      paste(
        "in a one-file version, vNN_results/real/ of the newest version",
        "holds only export_blocks.txt and the blocks.qs2 and",
        "session_info.txt of pbn::import_blocks()"
      ),
      paste(
        "move it out of vNN_results/real/: the run on this computer writes",
        "the scenario \"real\" to vNN_results/fake/"
      )
    ),
    guidelines_valid = list(
      rule_guidelines_valid,
      "every guidelines/*.yml follows the checklist schema",
      "correct the file to the checklist schema of ?check_project"
    ),
    guidelines_covered = list(
      rule_guidelines_covered,
      "every result item of guidelines/*.yml has a block, and every item of a block is in guidelines/*.yml",
      "name the item in items of a pbn::block() in vNN_functions/blocks.R, or correct the item of the block to one of guidelines/*.yml"
    ),
    display_numbering = list(
      rule_display_numbering,
      paste(
        "every output name and sheet name has a number or nonum_, and the",
        "manuscript cites each series in the order 1, 2, 3"
      ),
      paste(
        "rename the output file or the sheet by the scheme of ?check_project,",
        "or renumber the figures and the tables of the output function and",
        "of the manuscript in the order of their first citation"
      )
    ),
    no_nonum_outputs = list(
      rule_no_nonum_outputs,
      paste(
        "no output name of the newest run version, and no sheet name of an",
        ".xlsx output, starts with nonum_"
      ),
      "give the output the number of its display in the manuscript, or remove it"
    ),
    figures_from_blocks = list(
      rule_figures_from_blocks,
      "each figure file of the output is a figure of a pbn::block()",
      paste(
        "draw the figure with pbn::figure() in a pbn::block() of",
        "vNN_functions/blocks.R, or list its path under allow: in pbn.yml",
        "with the reason, for a figure that a block value cannot draw"
      )
    ),
    figures_drawn = list(
      rule_figures_drawn,
      "each block figure is drawn from the blocks of real/blocks.qs2",
      paste(
        "run the first call of vNN_run.R, pbn::initialize_project(), then",
        "pbn::make_figures()"
      )
    ),
    unknown_path = list(
      rule_unknown_path,
      "the house layout names every top-level path",
      "move it into a folder of the layout, such as adhoc/, or delete it"
    )
  ))
}
