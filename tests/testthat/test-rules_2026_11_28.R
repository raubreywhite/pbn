# The set house_2026_11_28: the rule results_current, and the key
# not_applicable of an entry of a checklist file guidelines/<x>.yml. The
# projects of house_2026_11_27 and older sets see none of it.

# A synthetic project of local_project() on the set `set`, without the
# manual manuscript that manual_not_ahead fails.
local_project_28 <- function(env = parent.frame(), set = "house_2026_11_28") {
  p <- local_project(env = env)
  write_lines(p$home, "pbn.yml", paste0("extends: ", set))
  unlink(file.path(p$home, "manuscript", "manual", "v01_AB.docx"))
  return(p)
}

# The status, the path and the detail of each finding of the rule `rule`.
rows_28 <- function(home, rule) {
  found <- project_findings(home)
  return(found[found$rule == rule, c("status", "path", "detail")])
}

# Writes `version`_results/`scenario`/results.qs2 in `home` with only a
# manifest. Its source_md5 is `md5`, or else the md5 of the code of the
# version on the disk now, as initialize_project() records it.
write_manifest_results <- function(home, version, scenario, md5 = NULL) {
  if (is.null(md5)) {
    md5 <- manifest_md5_of(
      home,
      version,
      source_md5(home, version),
      "house_2026_11_28"
    )
  }
  folder <- file.path(home, paste0(version, "_results"), scenario)
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  qs2::qs_save(
    list(manifest = list(version = version, source_md5 = md5)),
    file.path(folder, "results.qs2")
  )
  return(invisible(file.path(folder, "results.qs2")))
}

# Copies the run script and the functions folder of v01 to v02, so that
# v02 is the newest version.
add_v02 <- function(home) {
  lines <- readLines(file.path(home, "v01_run.R"))
  write_lines(home, "v02_run.R", gsub("v01", "v02", lines, fixed = TRUE))
  dir.create(file.path(home, "v02_functions"))
  file.copy(
    list.files(file.path(home, "v01_functions"), full.names = TRUE),
    file.path(home, "v02_functions")
  )
  return(invisible(home))
}

results_current_pass <- paste(
  "in the newest version, every vNN_results/<scenario>/results.qs2",
  "comes from the run script and the functions folder on the disk now"
)

# The detail of a FAIL of results_current for the file `f` and the first
# file `first` that differs.
stale_detail <- function(f, first) {
  return(with_fix(
    "results_current",
    paste0(
      f,
      ": the results of the scenario ",
      basename(dirname(f)),
      " come from other code than the files on the disk now. The first ",
      "file that differs is ",
      first
    )
  ))
}

# One entry of a checklist file: the item id `item`, the kind `kind` and
# the extra lines `extra`, as the lines of guidelines/<x>.yml.
na_entry <- function(item, kind = "result", extra = character(0)) {
  return(c(
    paste0("  - item: \"", item, "\""),
    "    section: Results",
    "    topic: Main results",
    paste0("    kind: ", kind),
    paste0("    ", extra, recycle0 = TRUE),
    paste0("    text: \"Report item ", item, "\"")
  ))
}

# Writes guidelines/mini.yml in `home` with the entries `entries`, each the
# lines of na_entry().
write_mini <- function(home, entries) {
  return(write_lines(
    home,
    "guidelines/mini.yml",
    c("id: mini", "title: MINI", "items:", unlist(entries))
  ))
}

# Writes `version`_functions/blocks.R in `home` with one block "Effect"
# whose items are the tags `tags`.
write_effect_block <- function(home, tags, version = "v01") {
  return(write_lines(
    home,
    paste0(version, "_functions/blocks.R"),
    c(
      "blocks <- list(",
      "  \"Effect\" = pbn::block(",
      "    function(results) results$effect,",
      "    format = \"ci\",",
      paste0("    items = c(", paste0("\"", tags, "\"", collapse = ", "), ")"),
      "  )",
      ")"
    )
  ))
}

test_that("house_2026_11_28 is house_2026_11_27 with results_current at fail, and a new pbn.yml names house_2026_12_02", {
  old <- read_house_set("house_2026_11_27")
  new <- read_house_set("house_2026_11_28")
  expect_identical(new[names(old)], old)
  expect_identical(setdiff(names(new), names(old)), "results_current")
  expect_identical(rules_2026_11_28, "results_current")
  expect_identical(
    names(new),
    setdiff(
      names(project_rules()),
      c(
        rules_2026_12_01,
        rules_2026_12_02,
        rules_2026_12_03,
        rules_2026_12_10,
        rules_2026_12_12
      )
    )
  )
  expect_identical(new$results_current$level, "fail")
  expect_identical(new$results_current$locked, FALSE)
  expect_identical(starter_line(), "extends: house_2026_12_12")
  # create_project() names house_2026_12_02: its template passes the set.
  expect_identical(create_project_set, "house_2026_12_11")
})

test_that("a project on house_2026_11_27 gives no results_current line, and the PASS line of house_2026_11_28 names the newest version", {
  p <- local_project_28(set = "house_2026_11_27")
  write_manifest_results(p$home, "v01", "real", c(v01_run.R = strrep("0", 32)))
  expect_false("results_current" %in% project_findings(p$home)$rule)

  q <- local_project_28()
  expect_identical(
    rows_28(q$home, "results_current"),
    data.frame(status = "PASS", path = "", detail = results_current_pass),
    ignore_attr = TRUE
  )
})

test_that("results_current passes results whose manifest holds the md5 of the code on the disk now", {
  p <- local_project_28()
  write_manifest_results(p$home, "v01", "real")
  write_manifest_results(p$home, "v01", "known")
  # A file of data for each person beside it that qs2 cannot read: the rule
  # never opens it.
  writeLines(
    "not qs2",
    file.path(p$home, "v01_results", "real", "results_gitexclude.qs2")
  )
  expect_identical(
    rows_28(p$home, "results_current"),
    data.frame(status = "PASS", path = "", detail = results_current_pass),
    ignore_attr = TRUE
  )
  expect_rule_green("results_current", project_findings(p$home))
})

test_that("results_current fails results whose manifest differs from the code on the disk now, and names the scenario and the first file that differs", {
  p <- local_project_28()
  write_manifest_results(p$home, "v01", "real")
  write_manifest_results(p$home, "v01", "known")
  write_lines(
    p$home,
    "v01_functions/double_it.R",
    "double_it <- function(x) return(3 * x)"
  )
  write_lines(p$home, "v01_functions/get_data.R", c(get_data_lines(), "# x"))
  f_known <- "v01_results/known/results.qs2"
  f_real <- "v01_results/real/results.qs2"
  expect_identical(
    rows_28(p$home, "results_current"),
    data.frame(
      status = c("FAIL", "FAIL"),
      path = c(f_known, f_real),
      detail = c(
        stale_detail(f_known, "v01_functions/double_it.R"),
        stale_detail(f_real, "v01_functions/double_it.R")
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_red("results_current", project_findings(p$home))
})

test_that("results_current names a file that is only in the manifest, or only on the disk", {
  p <- local_project_28()
  md5 <- manifest_md5_of(
    p$home,
    "v01",
    source_md5(p$home, "v01"),
    "house_2026_11_28"
  )
  write_manifest_results(
    p$home,
    "v01",
    "real",
    c(md5, "v01_functions/aaa_gone.R" = strrep("a", 32))
  )
  f <- "v01_results/real/results.qs2"
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail(f, "v01_functions/aaa_gone.R")
  )
  write_manifest_results(p$home, "v01", "real")
  write_lines(p$home, "v01_functions/aab_new.R", "f <- function() return(1)")
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail(f, "v01_functions/aab_new.R")
  )
})

test_that("results_current ignores the stale results of an older version", {
  p <- local_project_28()
  write_manifest_results(p$home, "v01", "real", c(v01_run.R = strrep("0", 32)))
  add_v02(p$home)
  write_manifest_results(p$home, "v02", "real")
  expect_identical(
    rows_28(p$home, "results_current"),
    data.frame(status = "PASS", path = "", detail = results_current_pass),
    ignore_attr = TRUE
  )
  # The same stale manifest in the newest version fails.
  write_manifest_results(p$home, "v02", "real", c(v02_run.R = strrep("0", 32)))
  expect_identical(
    rows_28(p$home, "results_current")$path,
    "v02_results/real/results.qs2"
  )
})

test_that("under house_2026_11_28 guidelines_valid passes an entry with not_applicable of one string", {
  p <- local_project_28()
  write_mini(
    p$home,
    list(
      na_entry("1", extra = "not_applicable: \"no exposure in this design\""),
      na_entry("2", kind = "prose", extra = "not_applicable: \"no protocol\"")
    )
  )
  expect_identical(rows_28(p$home, "guidelines_valid")$status, "PASS")
  expect_rule_green("guidelines_valid", project_findings(p$home))
})

test_that("under house_2026_11_28 guidelines_valid fails not_applicable that is empty, a list or a number", {
  p <- local_project_28()
  write_mini(
    p$home,
    list(
      na_entry("1", extra = "not_applicable: \"\""),
      na_entry("2", extra = "not_applicable: [a, b]"),
      na_entry("3", extra = "not_applicable: 3"),
      na_entry("4", extra = "not_applicable:")
    )
  )
  expect_identical(
    rows_28(p$home, "guidelines_valid"),
    data.frame(
      status = "FAIL",
      path = "guidelines/mini.yml",
      detail = with_fix(
        "guidelines_valid",
        paste0(
          "guidelines/mini.yml: ",
          "item 1: the key not_applicable is not one string; ",
          "item 2: the key not_applicable is not one string; ",
          "item 3: the key not_applicable is not one string; and 1 more"
        )
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_red("guidelines_valid", project_findings(p$home))
})

test_that("under house_2026_11_27 the key not_applicable fails guidelines_valid as before, and guidelines_covered gives the file no finding", {
  p <- local_project_28(set = "house_2026_11_27")
  write_mini(
    p$home,
    list(na_entry("1", extra = "not_applicable: \"no exposure\""))
  )
  write_effect_block(p$home, "mini:1")
  expect_identical(
    rows_28(p$home, "guidelines_valid")$detail,
    with_fix(
      "guidelines_valid",
      "guidelines/mini.yml: item 1: the key not_applicable is not a key of an item"
    )
  )
  expect_identical(rows_28(p$home, "guidelines_covered")$status, "PASS")
  expect_error(
    read_guidelines(p$home),
    "guidelines/mini.yml: item 1: the key not_applicable is not a key of an item",
    fixed = TRUE
  )
})

test_that("under house_2026_11_28 guidelines_covered gives no WARN for a result item with not_applicable", {
  p <- local_project_28()
  write_mini(
    p$home,
    list(
      na_entry("1"),
      na_entry("2", extra = "not_applicable: \"no exposure\"")
    )
  )
  write_effect_block(p$home, "mini:1")
  expect_identical(rows_28(p$home, "guidelines_covered")$status, "PASS")
  expect_rule_green("guidelines_covered", project_findings(p$home))
})

test_that("under house_2026_11_28 a block that names an item with not_applicable gives a WARN guidelines_covered", {
  p <- local_project_28()
  write_mini(
    p$home,
    list(
      na_entry("1"),
      na_entry("2", extra = "not_applicable: \"no exposure\"")
    )
  )
  write_effect_block(p$home, c("mini:1", "mini:2"))
  expect_identical(
    rows_28(p$home, "guidelines_covered"),
    data.frame(
      status = "WARN",
      path = "v01_functions/blocks.R",
      detail = with_fix(
        "guidelines_covered",
        paste0(
          "v01_functions/blocks.R: the block \"Effect\" names mini:2, which ",
          "is tagged but marked not applicable in guidelines/*.yml"
        )
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_red(
    "guidelines_covered",
    project_findings(p$home),
    level = "warn"
  )
})

# A project for make_checklists(): guidelines/mini.yml with a result item 1
# without a block, a result item 2 and a prose item 3 with not_applicable,
# and a prose item 4, and the manuscript manuscript/built/v01/paper.md.
na_checklist_home <- function(
  env = parent.frame(),
  set = "house_2026_11_28"
) {
  home <- tempfile("pbnna")
  dir.create(home)
  withr::defer(unlink(home, recursive = TRUE), envir = env)
  home <- normalizePath(home, winslash = "/")
  write_lines(home, "pbn.yml", paste0("extends: ", set))
  write_mini(
    home,
    list(
      na_entry("1"),
      na_entry("2", extra = "not_applicable: \"no exposure\""),
      na_entry("3", kind = "prose", extra = "not_applicable: \"no protocol\""),
      na_entry("4", kind = "prose")
    )
  )
  write_lines(
    home,
    "manuscript/built/v01/paper.md",
    c("# A paper", "", "Text.")
  )
  return(home)
}

test_that("make_checklists() gives an item with not_applicable the status not applicable: <reason>, for each kind", {
  home <- na_checklist_home()
  out <- make_checklists("v01", home = home)
  expect_identical(
    out$Status,
    c(
      "no block",
      "not applicable: no exposure",
      "not applicable: no protocol",
      "to fill"
    )
  )
  lines <- readLines(file.path(home, "manuscript/built/v01/checklist_mini.md"))
  expect_identical(
    grep("| not applicable", lines, fixed = TRUE, value = TRUE),
    c(
      "| Results | 2 | Report item 2 |  | not applicable: no exposure |",
      "| Results | 3 | Report item 3 |  | not applicable: no protocol |"
    )
  )
})

test_that("make_checklists() reads no block of an item with not_applicable", {
  home <- na_checklist_home()
  # The block names the item 2 only, and there is no blocks.qs2. A block of
  # an item that applies would stop make_checklists().
  write_effect_block(home, "mini:2")
  expect_no_error(out <- make_checklists("v01", home = home))
  expect_identical(out$Status[2], "not applicable: no exposure")
})

test_that("under house_2026_11_27 make_checklists() stops on an entry with not_applicable, and names guidelines_valid", {
  home <- na_checklist_home(set = "house_2026_11_27")
  err <- tryCatch(
    {
      make_checklists("v01", home = home)
      "no error"
    },
    error = function(e) return(conditionMessage(e))
  )
  expect_identical(
    err,
    paste0(
      "guidelines/mini.yml: item 2 has the key not_applicable, and the rule ",
      "guidelines_valid of the set house_2026_11_27 fails it. Use extends: ",
      "house_2026_11_28 or later in pbn.yml, or remove the key."
    )
  )
})

test_that("results_current reads the results of the disk, also when git ignores them", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- local_project_28()
  # .gitignore of local_project() ignores v01_results/.
  git_in(p$home, "init", "-q")
  f <- write_manifest_results(
    p$home,
    "v01",
    "real",
    c(v01_run.R = strrep("0", 32))
  )
  expect_false("v01_results/real/results.qs2" %in% project_entries(p$home))
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail("v01_results/real/results.qs2", "v01_functions/_cfg.R")
  )
})

test_that("results_current fails a manifest that names a file twice, also when its first md5 is current", {
  p <- local_project_28()
  md5 <- manifest_md5_of(
    p$home,
    "v01",
    source_md5(p$home, "v01"),
    "house_2026_11_28"
  )
  twice <- c(md5, md5["v01_functions/double_it.R"])
  twice[length(twice)] <- strrep("b", 32)
  write_manifest_results(p$home, "v01", "real", twice)
  expect_identical(
    rows_28(p$home, "results_current")$detail,
    stale_detail("v01_results/real/results.qs2", "v01_functions/double_it.R")
  )
})
