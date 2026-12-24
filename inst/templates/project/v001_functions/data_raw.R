data_raw <- function(scenario, sim) {
  if (scenario == "real") {
    stop(
      "Replace this stop() in data_raw() with code that reads the real data, ",
      "for example data.table::fread(pbn::folder(\"main\", \"d.csv\")).",
      call. = FALSE
    )
  }
  if (scenario == "known") {
    return(data.table::data.table(
      Group = rep(c("a", "b"), each = 5),
      Age = c(40, 50, 60, 50, 50, 40, 50, 60, 45, 55),
      Outcome = c(1, 0, 0, 0, NA, 1, 1, 1, 0, 0)
    ))
  }
  confounded <- scenario == "confounded"
  age <- stats::runif(200, 30, 70)
  b <- stats::rbinom(200, 1, stats::plogis(confounded * (age - 50) / 10))
  risk <- 0.3 + confounded * (0.1 * b + 0.01 * (age - 50))
  return(data.table::data.table(
    Group = c("a", "b")[b + 1],
    Age = age,
    Outcome = stats::rbinom(200, 1, risk)
  ))
}
