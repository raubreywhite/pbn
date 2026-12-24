# A valid synthetic project in a temporary folder, on the plnr design: the
# run script is a plnr plan, the real data is one scenario among fake ones,
# and the data is one keyed data function. Every project rule passes on it,
# and nothing in it comes from a real project.

write_lines <- function(home, rel, lines) {
  file <- file.path(home, rel)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, file)
  return(invisible(file))
}

# The run script of the house skeleton, as a project writes it. `only` gives
# the argument `only` of scenarios() as R code, `workers` the workers of
# run_plan(), and `extra` lines after run_plan(). The last line writes
# output.txt for the real data only.
run_script_lines <- function(
  version,
  data_raw,
  only = NULL,
  workers = 1,
  extra = character(0)
) {
  return(c(
    paste0(
      "pbn::initialize_project(version = \"",
      version,
      "\", home = \".\", folders = c(main = \"",
      data_raw,
      "\"))"
    ),
    if (is.null(only)) {
      "scenarios <- pbn::scenarios(CFG)"
    } else {
      paste0("scenarios <- pbn::scenarios(CFG, only = ", only, ")")
    },
    "",
    "p <- plnr::Plan$new()",
    "pbn::add_data(p, \"d\", fn = function(scenario, sim) get_data(scenario, sim))",
    "pbn::add_analyses(p, scenarios, name = \"table1\", fn = make_table1)",
    paste0(
      "pbn::add_analyses(p, scenarios, name = \"models\", fn = fit_models, ",
      "outcome = CFG$outcomes)"
    ),
    paste0(
      "pbn::add_analyses(p, scenarios, name = \"models_crude\", ",
      "fn = fit_models, outcome = CFG$outcomes, adjust = \"none\", ",
      "control = TRUE)"
    ),
    paste0(
      "r <- pbn::run_plan(p",
      if (workers != 1) paste0(", workers = ", workers),
      ")"
    ),
    extra,
    "pbn::save_results(r, p, scenarios)",
    "",
    "pbn::make_outputs(scenarios)",
    "",
    "# PART 3 -- OUTPUT ====",
    "res <- if (\"real\" %in% scenarios$scenario) pbn::read_results(\"v001\")",
    "if (!is.null(res)) writeLines(\"output\", file.path(org::project$home, \"results/v001\", \"real\", \"output.txt\"))"
  ))
}

# The position of the initialize_project() call in run_script_lines().
init_line <- function(lines) {
  return(which(startsWith(lines, "pbn::initialize_project(")))
}

# The scenarios real (1 simulation), known (1) and null (3). n_boot is a
# setting that each argset holds. `counter` is NULL, or the path of a file
# that get_data() appends one line to on each call.
cfg_lines <- function(counter = NULL) {
  return(c(
    "CFG <- list(",
    "  scenarios = data.frame(",
    "    scenario = c(\"real\", \"known\", \"null\"),",
    "    sims = c(1, 1, 3),",
    "    n_boot = c(200, 5, 5)",
    "  ),",
    "  outcomes = c(\"y\", \"z\"),",
    if (!is.null(counter)) paste0("  counter = \"", counter, "\","),
    "  vars = data.table::data.table(",
    "    var = c(\"x\", \"y\"),",
    "    type = c(\"bin\", \"cont\")",
    "  )",
    ")"
  ))
}

# The R code, with the indent `indent`, that appends the line
# "<scenario> <sim>" to the file CFG$counter. Two workers can append at the
# same time. On Windows an append finds the end of the file and then writes,
# in two steps, so the second process can write over the line of the first.
# dir.create() makes the folder <counter>.lock, or fails when it exists, in
# one step, so one process at a time appends.
counter_lines <- function(indent) {
  return(paste0(
    indent,
    c(
      "lock <- paste0(CFG$counter, \".lock\")",
      "tries <- 0",
      "while (!dir.create(lock, showWarnings = FALSE)) {",
      "  tries <- tries + 1",
      "  if (tries > 60000) stop(\"the counter stays locked: \", lock)",
      "  Sys.sleep(0.01)",
      "}",
      "cat(paste0(scenario, \" \", sim, \"\\n\"), file = CFG$counter, append = TRUE)",
      "unlink(lock, recursive = TRUE)"
    )
  ))
}

# The data function. "real" reads d.csv of the folder main. "known" plants the
# values by hand: group a holds 4 ones of x, and the mean of y is 1 in group
# a and 3 in group b. "null" draws with the seed that pbn sets.
get_data_lines <- function() {
  return(c(
    "get_data <- function(scenario, sim) {",
    "  if (!is.null(CFG$counter)) {",
    counter_lines("    "),
    "  }",
    "  if (scenario == \"real\") {",
    "    return(utils::read.csv(pbn::folder(\"main\", \"d.csv\")))",
    "  }",
    "  if (scenario == \"known\") {",
    "    return(data.frame(",
    "      g = rep(c(\"a\", \"b\"), each = 5),",
    "      x = c(1, 1, 1, 1, 0, 1, 0, 0, 0, 0),",
    "      y = c(0, 1, 1, 1, 2, 2, 3, 3, 3, 4),",
    "      z = 1:10",
    "    ))",
    "  }",
    "  return(data.frame(",
    "    g = rep(c(\"a\", \"b\"), each = 20),",
    "    x = stats::rbinom(40, 1, 0.5),",
    "    y = stats::rnorm(40),",
    "    z = stats::rnorm(40)",
    "  ))",
    "}"
  ))
}

# The action functions. fit_models() fits outcome ~ g, adjusted for x
# unless argset$adjust is "none". It adds one draw, so a seed that differs
# between two runs changes its results.
analysis_lines <- function() {
  return(c(
    "make_table1 <- function(data, argset) {",
    "  return(pbn::table1(data$d, by = \"g\", vars = CFG$vars))",
    "}",
    "",
    "fit_models <- function(data, argset) {",
    "  rhs <- if (identical(argset$adjust, \"none\")) \"g\" else \"g + x\"",
    "  fit <- stats::lm(stats::as.formula(paste(argset$outcome, \"~\", rhs)), data = data$d)",
    "  data.frame(",
    "    term = names(stats::coef(fit)),",
    "    estimate = unname(stats::coef(fit)),",
    "    draw = stats::runif(1)",
    "  )",
    "}"
  ))
}

# The SD of y in group a of known is sqrt(2 / 4).
# The crude model of y on g in known is the difference of the means, 3 - 1. The slope of y
# on x in each group is -1.25, so the difference adjusted for x is 2 - 1.25 * 0.6 = 1.25.
expect_known_lines <- function(events_a = 4) {
  return(c(
    "expect_known <- function(results) {",
    "  t1 <- results$table1",
    "  events_a <- t1$events[t1$var == \"x\" & t1$grp == \"a\"]",
    "  sd_a <- t1$sd[t1$var == \"y\" & t1$grp == \"a\"]",
    "  m <- results$models_crude",
    "  diff_y <- m$estimate[m$outcome == \"y\" & m$term == \"gb\"]",
    "  m <- results$models",
    "  adjusted <- m$estimate[m$outcome == \"y\" & m$term == \"gb\"]",
    "  data.frame(",
    "    assertion = c(\"events of x in group a\", \"crude difference of y\"),",
    paste0("    expected = c(", events_a, ", 2),"),
    "    observed = c(events_a, diff_y),",
    paste0(
      "    pass = c(isTRUE(all.equal(sd_a, sqrt(0.5))) && events_a == ",
      events_a,
      ", isTRUE(all.equal(c(diff_y, adjusted), c(2, 1.25))))"
    ),
    "  )",
    "}"
  ))
}

expect_null_lines <- function() {
  return(c(
    "expect_null <- function(results) {",
    "  m <- results$models",
    "  n_sims <- length(unique(m$sim))",
    "  b <- mean(m$estimate[m$term == \"gb\"])",
    "  data.frame(",
    "    assertion = c(\"simulations\", \"mean difference over the simulations\"),",
    "    expected = c(\"3\", \"-1 to 1\"),",
    "    observed = c(as.character(n_sims), format(b)),",
    "    pass = c(n_sims == 3, abs(b) < 1)",
    "  )",
    "}"
  ))
}

write_data <- function(folder) {
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  # Planted: group a holds 3 ones of x.
  d <- data.frame(
    g = rep(c("a", "b"), each = 5),
    x = c(1, 1, 1, 0, 0, 1, 0, 0, 0, 0),
    y = c(1, 2, 3, 4, 5, 2, 3, 4, 5, 6),
    z = 10:1
  )
  utils::write.csv(d, file.path(folder, "d.csv"), row.names = FALSE)
  return(invisible(folder))
}

# The one line of the pbn.yml of a synthetic project.
house_line <- "extends: pbn_2026_12_22"

# The line of AGENTS.md that the rule agents_points_to_rules needs.
agents_line <- paste(
  "Before you write code, run `Rscript -e 'pbn::rules()'`, and before you report,",
  "run `Rscript -e 'pbn::check_all()'`."
)

# The findings of check_all() on the project in `home`, without its printed lines and
# without the quit() of checkit after a FAIL.
project_findings <- function(home) {
  testthat::local_mocked_bindings(
    quit_r = function(status) return(invisible(NULL)),
    .package = "checkit"
  )
  utils::capture.output(found <- check_all(home))
  return(found)
}

# The findings of the rule `rule` on the project in `home`.
rule_findings <- function(home, rule) {
  found <- project_findings(home)
  return(found[found$rule == rule, , drop = FALSE])
}

# The finding of `rule` that is not PASS or SKIP, each as "<rule> <path>".
open_findings <- function(found) {
  open <- found[!found$status %in% c("PASS", "SKIP", "OFF"), , drop = FALSE]
  return(paste(open$rule, open$path, recycle0 = TRUE))
}

local_project <- function(env = parent.frame(), counter = NULL) {
  root <- tempfile("pbntest")
  dir.create(root)
  withr::defer(unlink(root, recursive = TRUE), envir = env)
  root <- normalizePath(root, winslash = "/")
  # git does not look above `root`, so the project is a git repository only
  # when a test makes it one, whatever folder holds the temporary files.
  withr::local_envvar(GIT_CEILING_DIRECTORIES = root, .local_envir = env)
  home <- file.path(root, "project")
  data_default <- normalizePath(
    write_data(file.path(root, "data_default")),
    winslash = "/"
  )

  write_lines(home, "v001_run.R", run_script_lines("v001", data_default))
  write_lines(home, "v001_functions/_cfg.R", cfg_lines(counter))
  write_lines(home, "v001_functions/get_data.R", get_data_lines())
  write_lines(home, "v001_functions/analyses.R", analysis_lines())
  write_lines(home, "v001_functions/expect_known.R", expect_known_lines())
  write_lines(home, "v001_functions/expect_null.R", expect_null_lines())
  write_lines(
    home,
    "v001_functions/double_it.R",
    "double_it <- function(x) return(2 * x)"
  )
  write_lines(
    home,
    "v001_test/test-double_it.R",
    "testthat::expect_equal(double_it(2), 4)"
  )
  dir.create(file.path(home, "manuscript", "manual"), recursive = TRUE)
  # save_results() makes the blocks of each scenario. This block works on the
  # results of each analysis, and gives no output.
  write_blocks_file(home, Scenario = scenario_block)
  write_lines(home, "background/Received Protocol.PDF", "")
  dir.create(file.path(home, "adhoc"))
  dir.create(file.path(home, "data_describe"))
  write_lines(home, "README.md", "# A synthetic project")
  write_lines(
    home,
    "CHANGELOG.md",
    c("# Changelog", "", "## v001", "", "- First version.")
  )
  write_lines(home, "AGENTS.md", c("# Agents", "", agents_line))
  write_lines(home, ".gitignore", "results/v001/")
  write_lines(home, "pbn.yml", house_line)

  return(list(home = home, root = root, data_default = data_default))
}

# The lines of a formatters.R with two project formatters: as_is() returns the
# raw value, and lines_of() its column line.
plain_formatters <- c(
  "as_is <- function(x) return(x)",
  "lines_of <- function(x) return(x$line)"
)

# The code of a writeit::block() that shows two columns of results$table1 as
# they are, with the formatter as_is() of plain_formatters.
table1_block <- paste0(
  "writeit::block(function(results) return(results$table1[, c(\"var\", \"events\")]), ",
  "format = \"as_is\")"
)

# The code of the one block of local_project().
scenario_block <- paste0(
  "writeit::block(function(results) ",
  "return(data.frame(scenario = results$manifest$scenario)), format = \"as_is\")"
)

# Writes manuscript/blocks.R of the project in `home`: the lines `defs`, and
# the blocks `...`, each the code of one block, by name. Also writes
# manuscript/formatters.R with plain_formatters.
write_blocks_file <- function(home, ..., defs = character(0)) {
  blocks <- c(...)
  write_lines(home, "manuscript/formatters.R", plain_formatters)
  return(write_lines(
    home,
    "manuscript/blocks.R",
    c(
      defs,
      "blocks <- list(",
      paste0(
        "  \"",
        names(blocks),
        "\" = ",
        blocks,
        ifelse(seq_along(blocks) < length(blocks), ",", "")
      ),
      ")"
    )
  ))
}

# The code of a writeit::block() whose table is the sheet tab_1_events of tables.xlsx.
sheet_block <- paste0(
  "writeit::block(function(results) return(results$table1[, c(\"var\", \"events\")]), ",
  "format = \"as_is\", table = writeit::table_sheet(\"tab_1_events\"))"
)

# local_project() with the block of a table, and output = TRUE for known, which
# fake_displays needs.
local_project_with_block <- function(env = parent.frame()) {
  p <- local_project(env = env)
  write_blocks_file(p$home, sheet = sheet_block)
  known_has_output(p$home)
  return(p)
}

# The code of a writeit::block() with the PNG fig_1_a, drawn by the function
# with the lines `body` before its value.
figure_block <- function(body = character(0)) {
  return(paste(
    "writeit::block(function(results) return(results$table1[, c(\"var\", \"events\")]),",
    "figure = writeit::figure(\"fig_1_a\", function(x) {",
    paste(body, collapse = "\n"),
    "return(ggplot2::ggplot(x, ggplot2::aes(var)) + ggplot2::geom_point(ggplot2::aes(y = 1)))",
    "}, formats = \"png\"))",
    sep = "\n"
  ))
}

# Gives the scenario known of the project in `home` output = TRUE.
known_has_output <- function(home) {
  cfg <- cfg_lines()
  cfg[cfg == "    sims = c(1, 1, 3),"] <- paste0(
    "    sims = c(1, 1, 3), output = c(FALSE, TRUE, FALSE),"
  )
  return(write_lines(home, "v001_functions/_cfg.R", cfg))
}

# Writes the pbn.yml of the project in `home`: the line of house_line, and
# then the lines `...`.
write_pbn_yml <- function(home, ...) {
  return(write_lines(home, "pbn.yml", c(house_line, ...)))
}

failed_rules <- function(findings) {
  return(unique(findings$rule[findings$status == "FAIL"]))
}

# The run-script, worker and check_all() tests start new R sessions, and
# those sessions need pbn installed. R CMD check installs it. load_all() does
# not, so run the suite with pbn in a throwaway library.
skip_if_pbn_not_installed <- function() {
  where <- find.package("pbn", lib.loc = .libPaths(), quiet = TRUE)
  installed <- length(where) == 1 &&
    file.exists(file.path(where, "Meta", "package.rds"))
  testthat::skip_if_not(installed, "pbn is not installed in .libPaths()")
  return(invisible(TRUE))
}

# Runs a script of the project in a new R session. On Windows each line of
# the output of a new R session ends in CR LF, so the output here ends each
# line in LF, as on the other platforms.
run_script <- function(home, script = "v001_run.R") {
  res <- callr::rscript(
    file.path(home, script),
    wd = home,
    show = FALSE,
    stderr = "2>&1",
    fail_on_status = FALSE
  )
  res$stdout <- gsub("\r\n", "\n", res$stdout, fixed = TRUE)
  return(res)
}

md5_of <- function(file) {
  return(unname(tools::md5sum(file)))
}

# Every file under `folder`, relative to it, with its md5 and mtime.
file_states <- function(folder) {
  files <- sort(list.files(folder, recursive = TRUE, all.files = TRUE))
  full <- file.path(folder, files)
  return(data.frame(
    file = files,
    md5 = md5_of(full),
    mtime = as.numeric(file.mtime(full))
  ))
}

# A valid results object of the real scenario. Every rule of contract_rows()
# passes on it.
valid_results <- function() {
  return(list(
    manifest = list(
      version = "v001",
      scenario = "real",
      sim = 1L,
      sims = 1L,
      data_files = data.frame(file = "main/d.csv", size = 120, mtime = 1.8e9),
      fake = FALSE,
      output = TRUE,
      failed_fake_checks = character(0),
      source_md5 = c(
        "v001_functions/_cfg.R" = "00112233445566778899aabbccddeeff"
      ),
      run_script_md5 = "ffeeddccbbaa99887766554433221100",
      n_rows_data = 40L
    ),
    exclusions = data.frame(
      step = c("age 18 or more", "no missing outcome"),
      n_before = c(50, 45),
      n_excluded = c(5, 5),
      n_after = c(45, 40)
    ),
    estimates = data.frame(term = c("a", "b"), estimate = c(0.1, 0.2)),
    tables = list(counts = data.frame(grp = c("a", "b"), n = c(20, 20))),
    extra = list(note = "synthetic")
  ))
}

# The results `x` of valid_results() as those of the fake scenario "null".
as_null <- function(x) {
  m <- x$manifest
  m$scenario <- "null"
  m$fake <- TRUE
  m$output <- FALSE
  m$fake_md5 <- "fedcba9876543210fedcba9876543210"
  m$estimates_checked <- c(
    estimates = "checked",
    tables = "checked",
    extra = "checked"
  )
  x$manifest <- m[
    !names(m) %in% c("data_files", "failed_fake_checks")
  ]
  return(x)
}

# valid_results() of v001 of the project in `home`, with the md5 values of its
# code on the disk now, so that the rule results_current passes.
current_results <- function(home) {
  x <- valid_results()
  md5 <- source_md5(home, "v001")
  x$manifest$source_md5 <- md5[names(md5) != "v001_run.R"]
  x$manifest$run_script_md5 <- md5[["v001_run.R"]]
  # The data files that the run script names, as they are now.
  x$manifest$data_files <- folder_files(script_folders(home, "v001"))
  return(x)
}

# The results `x` of valid_results() as those of the fake scenario `scenario`.
as_scenario <- function(x, scenario) {
  x <- as_null(x)
  x$manifest$scenario <- scenario
  return(x)
}

# Writes `x` to results/v001/`scenario`/results.qs2 of the project in `home`, with the
# blocks.qs2 of one block. Writes that block to manuscript/blocks.R first when the project
# has no blocks.
save_scenario <- function(home, scenario, x) {
  folder <- file.path(home, "results/v001", scenario)
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  file <- file.path(folder, "results.qs2")
  qs2::qs_save(x, file)
  code <- file.path(home, "manuscript/blocks.R")
  if (!file.exists(code)) {
    write_blocks_file(
      home,
      Estimates = "writeit::block(function(results) return(results$estimates), format = \"as_is\")"
    )
  }
  writeit::make_blocks(file, code, file.path(folder, "blocks.qs2"), home = home)
  return(invisible(folder))
}

# Empties the state of the project now, and again when the calling test ends.
local_clean_state <- function(env = parent.frame()) {
  clean <- function() {
    rm(list = ls(state, all.names = TRUE), envir = state)
    return(invisible(NULL))
  }
  clean()
  withr::defer(clean(), envir = env)
  # The clock of the display stands still, so a run in this R session stays
  # within the first 60 seconds of its display, also on a slow computer. Such
  # a run shows no line of the display in a log.
  now <- display_now()
  testthat::local_mocked_bindings(
    display_now = function() return(now),
    .package = "pbn",
    .env = env
  )
  return(invisible(NULL))
}

# Sets a time zone where it is between 12:00 and 13:00 now, until the calling
# test ends. So no midnight falls in a test that compares two runs, or a run
# with Sys.Date(): the results hold the date of their run. The sign in the name
# Etc/GMT is the opposite of the usual one: Etc/GMT-3 is 3 hours ahead of UTC.
local_midday <- function(env = parent.frame()) {
  hour <- as.POSIXlt(Sys.time(), tz = "UTC")$hour
  withr::local_envvar(
    TZ = sprintf("Etc/GMT%+d", hour - 12L),
    .local_envir = env
  )
  return(invisible(NULL))
}

# Starts the project in this R session, as the first line of the run script
# does, with the functions folder sourced into a new environment. Returns
# that environment.
init <- function(
  p,
  folders = p$data_default,
  env = parent.frame(),
  fake_real_data = FALSE,
  one_file_home = NULL,
  one_file_folders = NULL,
  one_file_workers = NULL
) {
  local_clean_state(env)
  # The parent is the global environment, as for a project. An environment
  # of the test would go to each worker with the functions.
  sourced <- new.env(parent = globalenv())
  suppressMessages(initialize_project(
    "v001",
    p$home,
    folders,
    env = sourced,
    fake_real_data = fake_real_data,
    one_file_home = one_file_home,
    one_file_folders = one_file_folders,
    one_file_workers = one_file_workers
  ))
  return(sourced)
}

# init() with the paths of the server "N:/x" and c(main = "N:/d"), for
# to_one_file() and check_one_file().
init_server <- function(p, env = parent.frame(), ...) {
  return(init(
    p,
    env = env,
    one_file_home = "N:/x",
    one_file_folders = c(main = "N:/d"),
    ...
  ))
}

# The plan of the run script, built in this R session from the functions in
# `sourced`.
build_plan <- function(sourced, scenarios) {
  p <- plnr::Plan$new()
  fn <- function(scenario, sim) {
    return(sourced$get_data(scenario, sim))
  }
  environment(fn) <- list2env(list(sourced = sourced), parent = globalenv())
  add_data(p, "d", fn = fn)
  add_analyses(p, scenarios, name = "table1", fn = sourced$make_table1)
  add_analyses(
    p,
    scenarios,
    name = "models",
    fn = sourced$fit_models,
    outcome = sourced$CFG$outcomes
  )
  add_analyses(
    p,
    scenarios,
    name = "models_crude",
    fn = sourced$fit_models,
    outcome = sourced$CFG$outcomes,
    adjust = "none",
    control = TRUE
  )
  return(p)
}

results_files <- function(p) {
  return(sort(list.files(
    file.path(p$home, "results/v001"),
    recursive = TRUE,
    all.files = TRUE
  )))
}

# The files that the run script of local_project() writes for every
# scenario, the run log run.md and the record scenarios.csv.
expected_tree <- c(
  "known/blocks.qs2",
  "known/check.csv",
  "known/results.qs2",
  "null/blocks.qs2",
  "null/check.csv",
  "null/results.qs2",
  "null/sims_gitexclude/sim_0001.qs2",
  "null/sims_gitexclude/sim_0002.qs2",
  "null/sims_gitexclude/sim_0003.qs2",
  "real/blocks.qs2",
  "real/output.txt",
  "real/results.qs2",
  "run.md",
  "scenarios.csv"
)

# The files of expected_tree that the run script writes after
# save_results().
script_output <- "real/output.txt"

# The run log, its errors file and the record of scenarios(), which a run
# writes also when it saves no results file.
log_files <- c("run.md", "run_errors_gitexclude.md", "scenarios.csv")

# The files `files` without those of log_files.
no_log <- function(files) {
  return(setdiff(files, log_files))
}

# Runs and saves the scenarios `only` of the project `p` in this R session.
# `...` goes to init(). Returns the printed lines of save_results(), or its
# error.
save_run <- function(
  p,
  only = NULL,
  workers = 1,
  env = parent.frame(),
  fake_real_data = FALSE,
  ...
) {
  sourced <- init(p, env = env, fake_real_data = fake_real_data, ...)
  sc <- if (is.null(only)) {
    scenarios(sourced$CFG)
  } else {
    scenarios(sourced$CFG, only = only)
  }
  plan <- build_plan(sourced, sc)
  r <- run_plan(plan, workers = workers)
  err <- NULL
  out <- utils::capture.output(
    err <- tryCatch(save_results(r, plan, sc), error = function(e) return(e))
  )
  return(list(out = out, err = err, plan = plan, scenarios = sc))
}

# The detail `x` of a finding of the rule `rule`, with the fix of the rule at its end, as
# check_all() writes it.
with_fix <- function(rule, x) {
  fix <- all_rules()[[rule]]$fix
  if (is.function(fix)) {
    fix <- vapply(x, fix, character(1), USE.NAMES = FALSE)
  }
  return(paste0(x, ". Fix: ", fix, "."))
}

# The lines of a function `name` with `ifs` branches. cyclocomp scores it
# ifs + 1.
branchy_lines <- function(name, ifs) {
  return(c(
    paste0(name, " <- function(x) {"),
    "  y <- 0",
    paste0("  if (x == ", seq_len(ifs), ") y <- ", seq_len(ifs)),
    "  return(y)",
    "}"
  ))
}

# The message of the error of `code`, or "no error". A test compares this text,
# so another error fails the comparison and does not stop the test.
said_error <- function(code) {
  return(tryCatch(
    {
      force(code)
      "no error"
    },
    error = function(e) return(conditionMessage(e))
  ))
}

# Makes the project `p` of local_project() a one-file project: the call
# pbn::initialize_project() of its run script gives the paths of the server.
make_one_file_script <- function(p) {
  file <- file.path(p$home, "v001_run.R")
  lines <- readLines(file)
  i <- init_line(lines)
  lines[i] <- sub(
    "\\)\\)$",
    "), one_file_home = \"N:/x\", one_file_folders = c(main = \"N:/d\"))",
    lines[i]
  )
  writeLines(lines, file)
  return(invisible(p))
}
