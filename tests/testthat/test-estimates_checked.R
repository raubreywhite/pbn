# The test of the assertions of save_results(), its record in the manifest, and the rule
# estimates_checked.

# A project with the scenarios `scenarios` and the kinds effect, ratio, label and crude.
# effect has a planted value of 0.35, ratio is a second estimate, label holds text only, and
# crude is a control. `expects` holds the lines of the body of each expect_ function, by
# scenario. Each body has the results as `results`.
probe_project <- function(expects, env = parent.frame()) {
  p <- local_project(env = env)
  unlink(file.path(p$home, "v001_functions"), recursive = TRUE)
  write_lines(
    p$home,
    "v001_functions/_cfg.R",
    c(
      "CFG <- list(",
      "  scenarios = data.frame(",
      paste0(
        "    scenario = c(\"real\", ",
        paste0("\"", names(expects), "\"", collapse = ", "),
        "),"
      ),
      "    sims = 1",
      "  ),",
      "  vars = data.table::data.table(var = c(\"x\", \"y\"))",
      ")"
    )
  )
  for (s in names(expects)) {
    write_lines(
      p$home,
      paste0("v001_functions/expect_", s, ".R"),
      c(paste0("expect_", s, " <- function(results) {"), expects[[s]], "}")
    )
  }
  return(p)
}

# The kinds of probe_project(): the value of each analysis, by the name of its kind.
probe_values <- list(
  effect = data.frame(term = "b", estimate = 0.35),
  ratio = data.frame(term = "b", ratio = 0.7),
  label = data.frame(text = "0.35 (0.10 to 0.60)")
)

# The plan of probe_project() for the scenarios `sc`, with the kinds `values` and the
# control crude.
probe_plan <- function(sc, values = probe_values) {
  plan <- plnr::Plan$new()
  add_data(plan, "d", fn = function(scenario, sim) return(data.frame(x = 1:9)))
  add <- function(name, value, ...) {
    fn <- function(data, argset) return(value)
    environment(fn) <- list2env(list(value = value), parent = globalenv())
    add_analyses(plan, sc, name = name, fn = fn, ...)
  }
  for (name in names(values)) {
    add(name, values[[name]])
  }
  add("crude", data.frame(estimate = 2), control = TRUE)
  return(plan)
}

# Runs and saves the scenarios `only` of probe_project() `p`. Returns the printed lines,
# with the error of save_results() as `err`.
probe_run <- function(
  p,
  values = probe_values,
  only = NULL,
  env = parent.frame()
) {
  sourced <- init(p, env = env)
  sc <- scenarios(sourced$CFG, only = only)
  plan <- probe_plan(sc, values)
  r <- run_plan(plan)
  err <- "no error"
  out <- utils::capture.output(
    tryCatch(save_results(r, plan, sc), error = function(e) {
      err <<- conditionMessage(e)
    })
  )
  return(list(out = out, err = err, sourced = sourced))
}

probe_of <- function(p, scenario) {
  file <- file.path(p$home, "results/v001", scenario, "results.qs2")
  return(qs2::qs_read(file)$manifest$estimates_checked)
}

# The rows of estimates_checked for `p`, with the status and the detail before the fix.
probe_rows <- function(p) {
  found <- rule_findings(p$home, "estimates_checked")
  return(paste(found$status, sub("\\. Fix: .*$", "", found$detail)))
}

check_effect <- c(
  "  x <- results$effect$estimate",
  "  return(data.frame(assertion = \"effect\", expected = 0.35, observed = x, pass = abs(x - 0.35) < 1e-9))"
)

check_structure <- c(
  "  ok <- nrow(results$ratio) == 1 && identical(names(results$ratio), c(\"term\", \"ratio\"))",
  "  return(data.frame(assertion = \"shape\", expected = 1, observed = 1, pass = ok))"
)

still_passes <- paste(
  "each assertion still passes after a change of its numbers, or of its columns",
  "with decimals when it has one"
)
no_number <- "it holds no number that pbn can change, so no assertion checks one"

test_that("save_results() records which kinds an assertion checks, and a check of the structure is no check", {
  p <- probe_project(list(known = check_effect, shape = check_structure))
  expect_identical(probe_run(p)$err, "no error")
  expect_identical(
    probe_of(p, "known"),
    c(effect = "checked", ratio = "not_checked", label = "no_number")
  )
  expect_identical(
    probe_of(p, "shape"),
    c(effect = "not_checked", ratio = "not_checked", label = "no_number")
  )
  expect_null(probe_of(p, "real"))
  # One scenario that checks effect is enough, and the control needs no check.
  expect_identical(
    probe_rows(p),
    c(
      paste0("FAIL the analysis kind ratio: ", still_passes),
      paste0("FAIL the analysis kind label: ", no_number)
    )
  )
  expect_rule_red("estimates_checked", project_findings(p$home))
})

test_that("a check of a year or of a count beside an estimate is no check, and a check of counts alone is one", {
  values <- list(
    yearly = data.frame(
      year = c(2019L, 2020L),
      n = c(10, 12),
      estimate = c(0.2, 0.35)
    ),
    counts = data.frame(year = c(2019L, 2020L), n = c(10L, 12L)),
    nested = list(a = data.frame(group = 1:2), b = data.frame(rate = c(0.5, 1)))
  )
  row <- function(ok) {
    return(paste0(
      "  return(data.frame(assertion = \"a\", expected = 1, observed = 1, pass = ",
      ok,
      "))"
    ))
  }
  p <- probe_project(list(
    names = row(paste(
      "sum(results$yearly$year == 2020) == 1 && results$yearly$n[1] == 10 &&",
      "identical(results$nested$a$group, 1:2)"
    )),
    value = row("results$counts$n[2] == 12 && results$nested$b$rate[2] == 1")
  ))
  expect_identical(probe_run(p, values)$err, "no error")
  expect_identical(
    probe_of(p, "names"),
    c(yearly = "not_checked", counts = "not_checked", nested = "not_checked")
  )
  expect_identical(
    probe_of(p, "value"),
    c(yearly = "not_checked", counts = "checked", nested = "checked")
  )
  expect_identical(
    probe_rows(p),
    paste0("FAIL the analysis kind yearly: ", still_passes)
  )
})

test_that("a matrix with names of its columns counts as a table", {
  year <- c(2019, 2020)
  rate <- c(0.2, 0.35)
  values <- list(
    named = cbind(year = year, estimate = rate),
    listed = list(main = cbind(year = year, rate = rate, se = rate)),
    counts = cbind(year = year, n = c(10, 12)),
    plain = matrix(c(year, rate), 2)
  )
  p <- probe_project(list(
    known = c(
      "  ok <- sum(results$named[, \"year\"] == 2020) == 1 &&",
      "    results$listed$main[2, \"year\"] == 2020 && results$counts[2, \"n\"] == 12 &&",
      "    results$plain[2, 1] == 2020",
      "  return(data.frame(assertion = \"a\", expected = 1, observed = 1, pass = ok))"
    )
  ))
  expect_identical(probe_run(p, values)$err, "no error")
  # A matrix without names is one column, so the year in it changes too.
  expect_identical(
    probe_of(p, "known"),
    c(
      named = "not_checked",
      listed = "not_checked",
      counts = "checked",
      plain = "checked"
    )
  )
  expect_identical(
    probe_rows(p),
    paste0(
      "FAIL the analysis kind ",
      c("named: ", "listed: "),
      still_passes
    )
  )
})

test_that("a written reason in without_check passes a kind, and an empty reason, another value or an unknown kind does not", {
  p <- probe_project(list(known = check_effect))
  probe_run(p)
  reasons <- function(...) {
    write_pbn_yml(
      p$home,
      "rules:",
      "  estimates_checked:",
      paste0("    without_check: ", ...)
    )
    return(said_error(project_findings(p$home)))
  }
  good <- "{ratio: \"It is 2 times the effect.\", label: \"It is text.\"}"
  expect_identical(reasons(good), "no error")
  expect_rule_green("estimates_checked", project_findings(p$home))

  start <- "pbn.yml: rules: estimates_checked: without_check"
  empty <- paste0(
    start,
    ": the reason of ratio is empty or no text. Write why no assertion checks ",
    "this kind."
  )
  for (bad in c("\"\"", "\"  \"", "", "3", "[a, b]")) {
    expect_identical(reasons("{ratio: ", bad, "}"), empty, info = bad)
  }
  for (bad in c("[ratio]", "ratio", "")) {
    expect_match(
      reasons(bad),
      paste(start, "MUST be a map from an analysis kind to a reason"),
      fixed = TRUE,
      info = bad
    )
  }
  reasons("{ratio: \"a\", label: \"b\", ratios: \"c\"}")
  expect_identical(
    probe_rows(p),
    paste(
      "FAIL without_check of pbn.yml names ratios, which is no analysis kind",
      "of the newest version"
    )
  )
})

test_that("results without the record give SKIP that says to run the analysis again, and an unknown kind still fails", {
  p <- probe_project(list(known = check_effect, shape = check_structure))
  probe_run(p)
  forget <- function(scenario) {
    file <- file.path(p$home, "results/v001", scenario, "results.qs2")
    x <- qs2::qs_read(file)
    x$manifest$estimates_checked <- NULL
    qs2::qs_save(x, file)
  }
  old <- function(names) {
    return(paste0(
      "SKIP the results of ",
      names,
      " do not record which kinds have a check: run the analysis again"
    ))
  }
  unknown_other <- paste(
    "FAIL without_check of pbn.yml names other, which is no analysis kind",
    "of the newest version"
  )
  forget("shape")
  expect_identical(probe_rows(p), old("shape"))
  # The record of known covers each kind, and the results of shape are old.
  write_pbn_yml(
    p$home,
    "rules: {estimates_checked: {without_check: {ratio: a, label: b}}}"
  )
  expect_identical(probe_of(p, "known")[["effect"]], "checked")
  expect_identical(probe_rows(p), old("shape"))
  forget("known")
  expect_identical(probe_rows(p), old("known, shape"))
  write_pbn_yml(
    p$home,
    "rules: {estimates_checked: {without_check: {ratio: a, other: b}}}"
  )
  expect_identical(
    probe_rows(p),
    c(unknown_other, old("known, shape"))
  )
  # Real results name the kinds too, so an unknown name fails without fake results.
  unlink(
    file.path(p$home, "results/v001", c("known", "shape")),
    recursive = TRUE
  )
  none <- "SKIP there are no results of a fake scenario"
  expect_identical(probe_rows(p), c(unknown_other, none))
  write_pbn_yml(p$home)
  expect_identical(probe_rows(p), none)
})

test_that("an assertion that is red before the test gives not_run, no call with other numbers, and SKIP", {
  p <- probe_project(list(
    known = c(
      "  cat(\"call\\n\", file = pbn::folder(\"main\", \"calls.txt\"), append = TRUE)",
      sub("- 0.35", "- 0.36", check_effect, fixed = TRUE)
    )
  ))
  run <- probe_run(p)
  expect_match(run$err, "1 of 1 assertions failed")
  expect_length(readLines(file.path(p$data_default, "calls.txt")), 1)
  expect_identical(
    probe_of(p, "known"),
    c(effect = "not_run", ratio = "not_run", label = "not_run")
  )
  expect_identical(
    probe_rows(p),
    paste(
      "SKIP an assertion of known failed, so pbn did not test its assertions:",
      "correct the analysis, and run it again"
    )
  )
  expect_rule_red("scenario_checks", project_findings(p$home))
})

test_that("a function that fails on its second call checks no kind", {
  p <- probe_project(list(
    known = c(
      "  file <- pbn::folder(\"main\", \"called.txt\")",
      "  first <- !file.exists(file)",
      "  file.create(file)",
      "  return(data.frame(assertion = \"a\", expected = 1, observed = 1, pass = first))"
    )
  ))
  expect_identical(probe_run(p)$err, "no error")
  expect_identical(
    unname(probe_of(p, "known")),
    c("not_checked", "not_checked", "no_number")
  )
})

test_that("the test of the assertions changes no result, seed, file or object, and prints nothing", {
  # The function prints each value, draws a number, and changes CFG and the results.
  loud <- c(
    "  x <- results$effect$estimate",
    "  cat(\"value\", x, \"\\n\")",
    "  message(\"value \", x)",
    "  cat(\"value\", x, \"\\n\", file = stderr())",
    "  warning(\"value \", x)",
    "  if (abs(x - 0.35) > 1e-9) {",
    "    data.table::set(CFG$vars, j = \"var\", value = \"changed\")",
    "    assign(\"new_object\", x, envir = environment(expect_known))",
    "  }",
    "  u <- stats::runif(1)",
    "  data.table::set(results$effect, j = \"estimate\", value = 9)",
    "  return(data.frame(assertion = \"a\", expected = 0.35, observed = u, pass = abs(x - 0.35) < 1e-9))"
  )
  p <- probe_project(list(known = loud))
  local_midday()
  # One run of save_results(): its lines on both streams, the files, the seed and CFG.
  one <- function() {
    said <- withr::local_tempfile()
    con <- file(said, open = "w")
    before <- sink.number(type = "message")
    sink(con, type = "message")
    set.seed(5)
    run <- suppressWarnings(probe_run(p))
    sink(getConnection(before), type = "message")
    close(con)
    folder <- file.path(p$home, "results/v001/known")
    return(list(
      err = run$err,
      out = run$out,
      said = readLines(said),
      seed = get(".Random.seed", envir = globalenv()),
      vars = run$sourced$CFG$vars$var,
      objects = sort(ls(run$sourced, all.names = TRUE)),
      files = list.files(p$home, recursive = TRUE, all.files = TRUE),
      check = md5_of(file.path(folder, "check.csv")),
      results = qs2::qs_read(file.path(folder, "results.qs2"))
    ))
  }
  without <- with_mocked_bindings(
    one(),
    record_probe = function(...) return(NULL)
  )
  expect_null(without$results$manifest$estimates_checked)
  with <- one()
  expect_identical(with$err, "no error")
  expect_identical(
    with$results$manifest$estimates_checked[["effect"]],
    "checked"
  )
  with$results$manifest$estimates_checked <- NULL
  # 0.35 * 1.5 + 1 is 1.525.
  expect_true(any(grepl("value 0.35", with$out, fixed = TRUE)))
  expect_true(any(grepl("value 0.35", with$said, fixed = TRUE)))
  expect_false(any(grepl("1.525", c(with$out, with$said), fixed = TRUE)))
  expect_identical(with$vars, c("x", "y"))
  for (part in names(with)) {
    expect_identical(with[[part]], without[[part]], label = part)
  }
})

test_that("each call of the test starts with the random numbers of the run, and the state after it is that before it", {
  local_clean_state()
  assign("env", new.env(), envir = state)
  assign("assertions", new.env(), envir = state)
  drawn <- numeric(0)
  fn <- function(results) {
    drawn <<- c(drawn, stats::runif(1))
    return(data.frame(assertion = "a", expected = 1, observed = 1, pass = TRUE))
  }
  withr::local_preserve_seed()
  set.seed(1)
  seed <- random_state()
  first <- stats::runif(1)
  set.seed(2)
  now <- random_state()
  probe_kinds(
    fn,
    "known",
    list(a = 1, b = 2),
    c("a", "b"),
    list(NULL, NULL),
    seed
  )
  expect_identical(drawn, rep(first, 3))
  expect_identical(random_state(), now)
})

test_that("a kind of gitexclude and a kind with an extra dimension are tested, and the columns of pbn do not change", {
  p <- local_project()
  write_lines(
    p$home,
    "v001_functions/expect_null.R",
    c(
      "expect_null <- function(results) {",
      "  m <- results$models",
      "  ok <- identical(sort(unique(m$sim)), 1:3) && setequal(m$level, 1:2)",
      "  y <- identical(results$table1$n[1], results$table1$n[1] + 0L)",
      "  return(data.frame(assertion = \"a\", expected = 1, observed = 1, pass = ok && y))",
      "}"
    )
  )
  write_lines(
    p$home,
    "v001_functions/expect_known.R",
    c(
      "expect_known <- function(results) {",
      "  ok <- all(results$models$estimate == 1)",
      "  return(data.frame(assertion = \"a\", expected = 1, observed = 1, pass = ok))",
      "}"
    )
  )
  sourced <- init(p)
  sc <- scenarios(sourced$CFG, only = c("known", "null"))
  plan <- plnr::Plan$new()
  add_data(plan, "d", fn = function(scenario, sim) {
    return(sourced$get_data(scenario, sim))
  })
  add_analyses(plan, sc, "table1", fn = sourced$make_table1)
  add_analyses(
    plan,
    sc,
    "models",
    fn = function(data, argset) return(data.frame(estimate = 1)),
    level = 1:2
  )
  r <- run_plan(plan)
  utils::capture.output(save_results(r, plan, sc, gitexclude = "models"))
  expect_identical(probe_of(p, "known")[["models"]], "checked")
  # expect_null() reads the columns sim and level only.
  expect_identical(probe_of(p, "null")[["models"]], "not_checked")
})

test_that("change_numbers() changes each number at each depth, and keeps types, attributes, labels and other values", {
  expect_identical(
    change_numbers(c(a = 0.5, b = NA, c = Inf, d = -2)),
    c(a = 1.75, b = NA, c = Inf, d = -1)
  )
  x <- c(0L, -2L, -3L, NA, .Machine$integer.max, -.Machine$integer.max)
  got <- change_numbers(x)
  expect_type(got, "integer")
  expect_false(any(got == x, na.rm = TRUE))
  expect_identical(is.na(got), is.na(x))
  for (same in list(
    "1.5",
    TRUE,
    factor("2"),
    as.Date("2020-01-01"),
    NULL,
    list(),
    list(a = "b")
  )) {
    expect_identical(change_numbers(same), same)
  }
  m <- matrix(1:4, 2, dimnames = list(NULL, c("a", "b")))
  expect_identical(attributes(change_numbers(m)), attributes(m))
  expect_type(change_numbers(m), "integer")
  expect_identical(
    change_numbers(cbind(year = 2020, rate = 0.5)),
    cbind(year = 2020, rate = 1.75)
  )
  expect_identical(
    change_numbers(list(a = data.frame(sim = 1L, est = 2, term = "x")), "sim"),
    list(a = data.frame(sim = 1L, est = 4, term = "x"))
  )
  # A fraction in a column of labels does not count.
  expect_identical(
    change_numbers(data.frame(level = 0.5, n = 2, se = NA), "level"),
    data.frame(level = 0.5, n = 4, se = NA)
  )
  d <- data.table::data.table(k = c(-2, -1.9), v = 1:2, key = "k")
  got <- change_numbers(d)
  expect_identical(data.table::key(got), "k")
  expect_false(is.unsorted(got$k))
  expect_no_warning(data.table::set(got, j = "new", value = 1))
  expect_identical(d$v, 1:2)
})
