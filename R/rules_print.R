# rules(): the rules of a project, as check_all() runs them, without a check.

#' Print the rules that check a project
#'
#' `rules()` prints each rule of [check_all()], in its order: the rules of pbn, of
#' writeit and of checkit. It runs no rule, and it reads only `pbn.yml`.
#'
#' It prints one line for each rule: the name, the level after the changes of `pbn.yml`,
#' and what the rule needs. Each finding of [check_all()] names its fix.
#'
#' @param home The top folder of the project. The default `"."` is the
#'   working directory.
#' @returns A data.frame, invisibly, with one row for each rule and the
#'   columns `package`, `rule`, `level`, `needs`, `fix` and `parameters`. `parameters`
#'   is `""` for a rule without parameters.
#' @family project setup
#' @seealso `?check_all`, [writeit::writeit_rules()] and [checkit::general_rules()] for
#'   the details of each rule.
#' @export
#' @examples
#' home <- tempfile()
#' dir.create(home)
#' writeLines("extends: pbn_2026_12_22", file.path(home, "pbn.yml"))
#' pbn::rules(home)
#' unlink(home, recursive = TRUE)
rules <- function(home = ".") {
  write_docs(home)
  table <- NULL
  # checkit prints each parameter too, and most of them are paths.
  printed <- utils::capture.output(
    table <- do.call(checkit::rules, config_arguments(home))
  )
  package <- rep("checkit", nrow(table))
  package[table$rule %in% names(writeit::writeit_rules())] <- "writeit"
  package[table$rule %in% names(pbn_rules())] <- "pbn"
  lines <- paste0(
    table$rule,
    " (",
    toupper(table$level),
    "): ",
    table$needs
  )
  first <- !duplicated(package)
  lines[first] <- paste0("\nRules of ", package[first], ":\n", lines[first])
  cat(printed[1], lines, sep = "\n")
  return(invisible(cbind(package = package, table)))
}
