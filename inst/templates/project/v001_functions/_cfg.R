CFG <- list(
  scenarios = data.frame(
    scenario = c("real", "known", "null", "confounded"),
    sims = c(1, 1, 100, 100),
    output = c(FALSE, TRUE, FALSE, FALSE)
  )
)
