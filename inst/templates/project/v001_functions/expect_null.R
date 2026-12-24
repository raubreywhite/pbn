expect_null <- function(results) {
  return(pbn::expect_recovers(
    results$risk_difference,
    truth = 0,
    coverage = FALSE,
    label = "adjusted for age"
  ))
}
