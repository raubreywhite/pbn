expect_confounded <- function(results) {
  return(rbind(
    pbn::expect_recovers(
      results$risk_difference,
      truth = 0.1,
      coverage = FALSE,
      label = "adjusted for age"
    ),
    pbn::expect_biased(results$crude, truth = 0.1, label = "crude")
  ))
}
