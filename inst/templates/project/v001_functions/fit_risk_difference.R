fit_risk_difference <- function(data, argset) {
  adjusted <- outcome ~ group + age
  crude <- outcome ~ group
  fit <- stats::lm(
    if (argset$adjust == "age") adjusted else crude,
    data = data$d
  )
  return(data.frame(
    term = "group b",
    estimate = stats::coef(fit)[["groupb"]],
    se = sqrt(stats::vcov(fit)["groupb", "groupb"])
  ))
}
