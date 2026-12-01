# The rule agents_points_to_rules of check_project(), from the set
# house_2026_12_01. AGENTS.md tells an agent to print the rules first.

# The sentence that AGENTS.md MUST hold. A line break or a run of spaces in
# the file counts as one space.
agents_rules_sentence <- paste(
  "Before you write code, run `Rscript -e 'pbn::rules()'`."
)

# The rule agents_points_to_rules: AGENTS.md is at the top level and holds
# agents_rules_sentence.
rule_agents_points_to_rules <- function(path) {
  rule <- "agents_points_to_rules"
  file <- file.path(path, "AGENTS.md")
  if (!file.exists(file) || dir.exists(file)) {
    return(project_row(rule, "FAIL", "AGENTS.md", "AGENTS.md: there is no file"))
  }
  text <- paste(readLines(file, warn = FALSE), collapse = " ")
  text <- gsub("\\s+", " ", text)
  if (!grepl(agents_rules_sentence, text, fixed = TRUE)) {
    return(project_row(
      rule,
      "FAIL",
      "AGENTS.md",
      paste0("AGENTS.md: it does not hold the sentence ", agents_rules_sentence)
    ))
  }
  return(project_row(rule, "FAIL", character(0), character(0)))
}
