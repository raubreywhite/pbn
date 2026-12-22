make_output <- function(results, dir) {
  openxlsx::write.xlsx(
    list(tab_1 = results$risk_difference),
    file.path(dir, "tables.xlsx")
  )
}
