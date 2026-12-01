#' Whether the real data of this run are fake
#'
#' `real_data_is_fake()` returns `TRUE` when the scenario `"real"` reads fake
#' files in the formats of the real data, and `FALSE` otherwise. A project
#' uses it to choose a setting, for example fewer imputations on a computer
#' without the real data.
#'
#' @details
#' The value comes from the last [initialize_project()] of this R session:
#' - `TRUE` in a one-file project on its own computer, because its run script
#'   gives `one_file_home`. See the section The folder fake/ of
#'   [initialize_project()].
#' - `TRUE` with `fake_real_data = TRUE`.
#' - `FALSE` in the file of [to_one_file()] on the server.
#' - `FALSE` in a project with neither.
#' - In the run of the file that [check_one_file()] makes on this computer,
#'   the value of the R session that calls [check_one_file()]. In a one-file
#'   project it is `TRUE`. So the run of the project and the run of the file
#'   choose the same settings, and their results can agree.
#'
#' [initialize_project()] sets the value before it sources the functions
#' folder, so a top-level call in `_cfg.R` can read it:
#'
#' ```r
#' n_impute <- if (pbn::real_data_is_fake()) 2L else 20L
#' ```
#'
#' `real_data_is_fake()` stops when no [initialize_project()] of this R
#' session set the value, also after a call that stopped. It never guesses
#' `FALSE`, because on a computer with fake data that guess starts the long
#' settings of the server.
#' @return `TRUE` or `FALSE`.
#' @family project setup
#' @export
real_data_is_fake <- function() {
  value <- state$real_data_is_fake
  if (is.null(value)) {
    stop(
      "Call pbn::initialize_project() before pbn::real_data_is_fake().",
      call. = FALSE
    )
  }
  return(value)
}
