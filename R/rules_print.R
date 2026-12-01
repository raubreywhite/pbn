# rules(): the rules of a project, as check_project() runs them, without a
# check.

#' Print the rules that check a project
#'
#' `rules()` prints each rule of the set that `pbn.yml` extends, in the order
#' of [check_project()]. It runs no check and reads no data or results.
#'
#' For each rule, it prints the name, the level after the changes of
#' `pbn.yml`, what the rule needs, and the fix of a finding. A rule with
#' parameters, such as `loc_per_file`, also prints them. The text is the
#' text of the PASS line and of the fix of [check_project()].
#'
#' @param home The top folder of the project. The default `"."` is the
#'   working directory.
#' @returns A data.frame, invisibly, with one row for each rule and the
#'   columns `rule`, `level`, `needs`, `fix` and `parameters`. `parameters`
#'   is `""` for a rule without parameters.
#' @family project setup
#' @seealso `?check_project` for the details of each rule.
#' @export
#' @examples
#' home <- tempfile()
#' dir.create(home)
#' writeLines("extends: house_2026_12_01", file.path(home, "pbn.yml"))
#' pbn::rules(home)
#' unlink(home, recursive = TRUE)
rules <- function(home = ".") {
  config <- read_rules(home)
  table <- rules_table(config)
  lines <- c(
    rules_line(config),
    paste0(
      "\n",
      table$rule,
      " (",
      toupper(table$level),
      ")\n  needs: ",
      table$needs,
      ifelse(
        nzchar(table$parameters),
        paste0("\n  parameters: ", table$parameters),
        ""
      ),
      "\n  fix: ",
      table$fix
    )
  )
  cat(lines, sep = "\n")
  return(invisible(table))
}

# The table of rules(): one row for each rule of the rules `config` of
# read_rules(), in the order of project_rules(). The text of `needs` and
# `fix` comes from project_rules().
rules_table <- function(config) {
  defs <- project_rules()
  names <- intersect(names(defs), names(config$rules))
  rows <- lapply(names, function(rule) {
    entry <- config$rules[[rule]]
    def <- defs[[rule]]
    params <- entry[setdiff(names(entry), c("level", "locked"))]
    return(data.frame(
      rule = rule,
      level = as.character(entry$level),
      needs = if (is.function(def[[2]])) def[[2]](entry) else def[[2]],
      fix = def[[3]],
      parameters = paste0(
        names(params),
        ": ",
        vapply(
          params,
          function(x) return(paste(as.character(x), collapse = ", ")),
          character(1)
        ),
        collapse = "; ",
        recycle0 = TRUE
      )
    ))
  })
  return(do.call(rbind, rows))
}
