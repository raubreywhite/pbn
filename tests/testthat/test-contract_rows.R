# The checks of a results object: contract_rows(), with the rules of writeit
# and those of pbn on its own parts.

failing <- function(x) {
  found <- contract_rows(x)
  return(found$rule[found$status == "FAIL"])
}

# The detail of the rule `rule` for the results `x`.
detail_of <- function(x, rule) {
  found <- contract_rows(x)
  return(found$detail[found$rule == rule])
}

# The row counts of two simulations of the data d, as stack_results() gives
# them in manifest$n_rows_by_sim.
by_sim_of <- function(sims = 2L) {
  return(data.frame(sim = seq_len(sims), data = "d", n_rows_data = 40L))
}

test_that("a valid object passes each rule of writeit and of pbn", {
  expect_identical(contract_rows(valid_results())$status, rep("PASS", 9))
  expect_identical(
    contract_rows(as_null(valid_results()))$status,
    rep("PASS", 9)
  )
})

test_that("a rule of writeit fails the results: a fitted model, and a row for each person", {
  x <- valid_results()
  x$fit <- stats::lm(y ~ x, data.frame(x = 1:3, y = c(1, 3, 2)))
  expect_true("allowed_objects" %in% failing(x))
  x <- valid_results()
  x$people <- data.frame(id = 1:40)
  expect_identical(failing(x), "no_row_per_person")
})

test_that("manifest_pbn fails each element that does not agree with the scenario", {
  real <- list(
    list("fake", NULL, "fake is not TRUE or FALSE"),
    list("output", NULL, "output is not TRUE or FALSE"),
    list("output", FALSE, "the scenario \"real\" needs output = TRUE"),
    list("run_script_md5", NULL, "run_script_md5 is not one md5"),
    list("run_script_md5", "x", "run_script_md5 is not one md5"),
    list("data_files", NULL, "the scenario \"real\" needs data_files"),
    list("fake_md5", strrep("a", 32), "the scenario \"real\" has no fake_md5"),
    list("failed_fake_checks", NULL, "failed_fake_checks is not a vector"),
    list("failed_fake_checks", "real", "failed_fake_checks is not a vector")
  )
  fake <- list(
    list("fake", FALSE, "a fake scenario needs fake = TRUE"),
    list("fake_md5", NULL, "a fake scenario needs fake_md5, one md5"),
    list("fake_md5", "x", "a fake scenario needs fake_md5, one md5"),
    list(
      "data_files",
      valid_results()$manifest$data_files,
      "a fake scenario has no data_files"
    )
  )
  check <- function(x, cases) {
    for (case in cases) {
      y <- x
      y$manifest[case[[1]]] <- case[2]
      if (is.null(case[[2]])) {
        y$manifest[[case[[1]]]] <- NULL
      }
      expect_identical(failing(y), "manifest_pbn", info = case[[3]])
      expect_match(detail_of(y, "manifest_pbn"), case[[3]], fixed = TRUE)
    }
  }
  check(valid_results(), real)
  check(as_null(valid_results()), fake)
})

test_that("exclusions_table passes an exclusions table with zero rows", {
  x <- valid_results()
  x$exclusions <- x$exclusions[0, ]
  expect_identical(failing(x), character(0))
})

test_that("exclusions_table passes and says so when there is no element exclusions", {
  x <- valid_results()
  x$exclusions <- NULL
  expect_identical(failing(x), character(0))
  expect_identical(
    detail_of(x, "exclusions_table"),
    "there is no element exclusions, so nothing to check"
  )
  # Any other data.frame MAY have any columns.
  x$flow <- data.frame(stage = "screened", n = 50)
  expect_identical(failing(x), character(0))
})

test_that("exclusions_table fails on a missing column", {
  x <- valid_results()
  x$exclusions$n_after <- NULL
  expect_identical(failing(x), "exclusions_table")
})

test_that("exclusions_table fails when the counts do not add up", {
  x <- valid_results()
  x$exclusions$n_after[2] <- 41
  expect_identical(failing(x), "exclusions_table")
  expect_match(
    detail_of(x, "exclusions_table"),
    "n_before - n_excluded != n_after on these rows: 2",
    fixed = TRUE
  )
})

test_that("exclusions_table fails when exclusions is not a data.frame", {
  x <- valid_results()
  x$exclusions <- list(step = "a")
  expect_identical(failing(x), "exclusions_table")
})

test_that("manifest_scenario fails when the manifest has no scenario, sim or sims", {
  # Without the scenario, manifest_pbn also fails.
  for (el in c("sim", "sims")) {
    x <- valid_results()
    x$manifest[[el]] <- NULL
    expect_identical(failing(x), "manifest_scenario", info = el)
    expect_match(
      detail_of(x, "manifest_scenario"),
      paste("manifest has no", el),
      fixed = TRUE,
      info = el
    )
  }
})

test_that("manifest_scenario fails when scenario is not one string", {
  for (bad in list(1, c("real", "null"), NA_character_, character(0))) {
    x <- valid_results()
    x$manifest$scenario <- bad
    expect_true("manifest_scenario" %in% failing(x))
  }
})

test_that("manifest_scenario passes a fake scenario and a stacked manifest", {
  x <- as_null(valid_results())
  x$manifest$sim <- NA_integer_
  x$manifest$sims <- 3L
  expect_identical(failing(x), character(0))
})

test_that("a stacked object with a sim column passes every rule", {
  x <- valid_results()
  x$manifest$stacked <- TRUE
  x$manifest$sim <- NA_integer_
  x$manifest$sims <- 2L
  x$manifest$n_rows_data <- NA_integer_
  x$manifest$n_rows_by_sim <- by_sim_of()
  x$exclusions <- rbind(
    data.frame(sim = 1L, x$exclusions),
    data.frame(sim = 2L, x$exclusions)
  )
  expect_identical(failing(x), character(0))

  # The same table without the stacked manifest fails.
  x$manifest$stacked <- NULL
  expect_identical(failing(x), "exclusions_table")
  expect_match(
    detail_of(x, "exclusions_table"),
    "the columns are sim, step",
    fixed = TRUE
  )
})

test_that("exclusions_table passes the column data of a cohort, also stacked, and fails another extra column", {
  x <- valid_results()
  x$exclusions <- data.frame(data = "d", x$exclusions)
  expect_identical(failing(x), character(0))
  x$manifest$stacked <- TRUE
  x$manifest$sims <- 2L
  x$manifest$n_rows_by_sim <- by_sim_of()
  x$exclusions <- data.frame(sim = 1L, x$exclusions)
  expect_identical(failing(x), character(0))

  y <- valid_results()
  y$exclusions <- data.frame(cohort = "d", y$exclusions)
  expect_identical(failing(y), "exclusions_table")
  expect_match(
    detail_of(y, "exclusions_table"),
    "the columns are cohort, step",
    fixed = TRUE
  )
})

test_that("a stacked object without the sim column fails exclusions_table", {
  x <- valid_results()
  x$manifest$stacked <- TRUE
  x$manifest$sims <- 2L
  x$manifest$n_rows_by_sim <- by_sim_of()
  expect_identical(failing(x), "exclusions_table")
})

test_that("person_rows_by_sim fails a stacked object without n_rows_by_sim", {
  x <- valid_results()
  x$exclusions <- NULL
  x$manifest$stacked <- TRUE
  expect_identical(failing(x), "person_rows_by_sim")
})

# The simulations 1 to `sims` of the fake scenario null, each with 400 rows
# of data and a 1-row table of estimates, stacked by stack_results().
# `person` names the simulations whose table has one row for each person,
# and `draws` the simulations with a vector of 400 draws.
stacked_null <- function(sims = 400, person = integer(0), draws = integer(0)) {
  runs <- lapply(seq_len(sims), function(k) {
    x <- as_null(valid_results())
    x$manifest$sim <- k
    x$manifest$sims <- sims
    x$manifest$n_rows_data <- c(d = 400L)
    x$estimates <- data.frame(term = "a", estimate = k)
    if (k %in% person) {
      x$estimates <- data.frame(term = "a", estimate = seq_len(400))
    }
    x$extra$draws <- if (k %in% draws) seq_len(400) else 1:3
    return(x)
  })
  return(stack_results(runs, "null"))
}

test_that("person_rows_by_sim checks a stacked object for each simulation: 400 simulations of a 1-row table pass, and a table with a row for each person in one simulation fails", {
  x <- stacked_null()
  expect_identical(nrow(x$estimates), 400L)
  expect_identical(
    x$manifest$n_rows_by_sim[1:2, ],
    data.frame(
      sim = 1:2,
      data = "d",
      n_rows_data = 400L,
      n_rows_before_exclusions = NA_integer_,
      n_rows_after_exclusions = NA_integer_
    )
  )
  expect_identical(failing(x), character(0))
  expect_identical(
    detail_of(x, "person_rows_by_sim"),
    paste(
      "in each of the 400 simulations with 2 or more rows of data, no",
      "data.frame has the rows of that data, and no vector or matrix has",
      "that many values in one dimension"
    )
  )

  y <- stacked_null(person = 3L, draws = 7L)
  expect_identical(failing(y), "person_rows_by_sim")
  expect_match(
    detail_of(y, "person_rows_by_sim"),
    paste0(
      "x$estimates in simulation 3 (a data.frame with 400 rows), ",
      "x$extra$draws in simulation 7 (length 400) has one value for each ",
      "row of the data"
    ),
    fixed = TRUE
  )
})

test_that("a list of data.frames with 2 or more numbers of rows gives the rows of each in n_rows_lists, and no_row_per_person checks each of them", {
  counted <- count_rows(
    list(
      imp = list(data.frame(x = 1:3), data.frame(x = 1:5)),
      same = list(data.frame(x = 1:4), data.frame(x = 1:4)),
      d = data.frame(x = 1:7),
      hash = "abc"
    ),
    list()
  )
  expect_identical(
    unclass(counted)[1:3],
    c(imp = NA_integer_, same = 4L, d = 7L)
  )
  expect_identical(attr(counted, "parts"), list(imp = c(3L, 5L)))
  expect_identical(n_rows_lists(counted), list(imp = c(3L, 5L)))
  expect_identical(
    n_rows_lists(count_rows(list(d = data.frame(x = 1)), list())),
    stats::setNames(list(), character(0))
  )
  x <- valid_results()
  x$manifest$n_rows_data <- c(imp = NA_integer_)
  x$manifest$n_rows_lists <- list(imp = c(3L, 5L))
  x$estimates <- data.frame(id = 1:5)
  expect_identical(failing(x), "no_row_per_person")
  x$estimates <- data.frame(id = 1:4)
  expect_identical(failing(x), character(0))
  x$estimates <- data.frame(id = 1:3)
  expect_identical(failing(x), "no_row_per_person")
  # Stacked results get one row of n_rows_by_sim for each data.frame.
  runs <- lapply(1:2, function(k) {
    return(list(
      manifest = list(
        n_rows_data = c(imp = NA_integer_),
        n_rows_lists = list(imp = c(3L, 5L + k))
      )
    ))
  })
  by_sim <- rows_by_sim(runs)
  expect_identical(by_sim$data, rep(c("imp", "imp[[1]]", "imp[[2]]"), 2))
  expect_identical(by_sim$n_rows_data, c(NA, 3L, 6L, NA, 3L, 7L))
})
