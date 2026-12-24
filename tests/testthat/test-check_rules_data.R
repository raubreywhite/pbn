# The data files of the real results against the files of this computer: results_pbn and
# data_file_times.

# A project whose run read two files of the folder main, in this R session. `one_file`
# makes its data fake, with the results in fake/.
data_project <- function(one_file = FALSE, env = parent.frame()) {
  p <- local_project(env = env)
  writeLines("code,label", file.path(p$data_default, "codes.csv"))
  if (one_file) {
    make_one_file_script(p)
    save_run(
      p,
      env = env,
      one_file_home = "N:/x",
      one_file_folders = c(main = "N:/d")
    )
  } else {
    save_run(p, env = env)
  }
  return(p)
}

# The rows of `rule` for the project `p` that are not a PASS: status and detail.
data_findings <- function(p, rule) {
  found <- rule_findings(p$home, rule)
  return(found[found$status != "PASS", c("status", "path", "detail")])
}

# The file `name` of the data of `p`, and its time now.
data_file <- function(p, name = "d.csv") {
  return(file.path(p$data_default, name))
}

# Gives the real results of `p` the manifest of an older pbn, without an md5 of the data
# files. `folder` is the scenario folder.
as_older_results <- function(p, folder = "real") {
  file <- file.path(p$home, "results/v001", folder, "results.qs2")
  x <- qs2::qs_read(file)
  x$manifest$data_files$md5 <- NULL
  qs2::qs_save(x, file)
  return(make_scenario_blocks("real"))
}

# Writes other content of the same size to the file `name` of the data of `p`, with a
# time that is `later` seconds after the old one.
change_content <- function(p, name = "d.csv", later = 60) {
  file <- data_file(p, name)
  time <- file.mtime(file)
  bytes <- read_bytes(file)
  at <- length(bytes) - 1L
  bytes[at] <- if (bytes[at] == as.raw(0x31)) as.raw(0x32) else as.raw(0x31)
  writeBin(bytes, file)
  Sys.setFileTime(file, time + later)
  return(invisible(file))
}

# The files that `code` hashes with hash_files(), by their base names.
hashed_by <- function(code) {
  hashed <- character(0)
  with_mocked_bindings(
    code,
    hash_files = function(files) {
      hashed <<- c(hashed, basename(files))
      return(unname(tools::md5sum(files)))
    }
  )
  return(hashed)
}

changed_text <- function(folder, name = "d.csv") {
  file <- paste0("results/v001/", folder, "/results.qs2")
  return(with_fix(
    "results_pbn",
    paste0(
      file,
      ": the data file main/",
      name,
      " changed after the results of v001: run v001_run.R"
    )
  ))
}

test_that("results_pbn fails the real results after a data file got another size, and no other rule needs a run", {
  p <- data_project()
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
  expect_identical(nrow(data_findings(p, "data_file_times")), 0L)
  time <- file.mtime(data_file(p))
  cat("\"b\",0,7,1\n", file = data_file(p), append = TRUE)
  # The size decides, also when a tool set the time back.
  Sys.setFileTime(data_file(p), time)
  found <- data_findings(p, "results_pbn")
  expect_identical(found$status, "FAIL")
  expect_identical(found$path, "results/v001/real/results.qs2")
  expect_identical(found$detail, changed_text("real"))
  expect_identical(nrow(data_findings(p, "data_file_times")), 0L)
})

test_that("results_pbn compares the fake data of a one-file project with fake/", {
  p <- data_project(one_file = TRUE)
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
  cat("\"b\",0,7,1\n", file = data_file(p), append = TRUE)
  expect_identical(data_findings(p, "results_pbn")$detail, changed_text("fake"))
})

test_that("run_plan() records the md5 of each data file once for a run with real, and none for a run without it", {
  p <- local_project()
  writeLines("code,label", data_file(p, "codes.csv"))
  sourced <- init(p)
  real <- build_plan(sourced, scenarios(sourced$CFG, only = c("real", "known")))
  r <- NULL
  expect_identical(hashed_by(r <- run_plan(real)), c("codes.csv", "d.csv"))
  recorded <- attr(r, "pbn_run")$data_files
  expect_identical(names(recorded), c("file", "size", "mtime", "md5"))
  expect_identical(
    recorded$md5,
    md5_of(file.path(p$data_default, c("codes.csv", "d.csv")))
  )
  # The fingerprint of the cache key has no md5.
  expect_identical(names(state$data_files), c("file", "size", "mtime"))
  fake <- build_plan(sourced, scenarios(sourced$CFG, only = "known"))
  expect_identical(hashed_by(run_plan(fake)), character(0))
})

test_that("results_pbn fails other content with the same size and another time, and passes a copy with the same content", {
  p <- data_project()
  file <- file.path(p$home, "results/v001/real/results.qs2")
  expect_identical(
    qs2::qs_read(file)$manifest$data_files$md5,
    md5_of(file.path(p$data_default, c("codes.csv", "d.csv")))
  )
  # Without another time, check_all() reads no data file.
  expect_identical(
    hashed_by(rule_findings(p$home, "results_pbn")),
    character(0)
  )
  Sys.setFileTime(data_file(p), file.mtime(data_file(p)) + 60)
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
  expect_identical(nrow(data_findings(p, "data_file_times")), 0L)
  # check_all() reads the file once, for all its rules.
  expect_identical(hashed_by(project_findings(p$home)), "d.csv")
  change_content(p)
  found <- data_findings(p, "results_pbn")
  expect_identical(found$status, "FAIL")
  expect_identical(found$detail, changed_text("real"))
  expect_identical(nrow(data_findings(p, "data_file_times")), 0L)
})

test_that("results_current passes real results with the md5 of data files, fails a changed function, and leaves a data file to results_pbn", {
  p <- data_project()
  row <- function() return(rule_findings(p$home, "results_current"))
  expect_identical(row()$status, "PASS")
  change_content(p)
  expect_identical(row()$status, "PASS")
  expect_identical(data_findings(p, "results_pbn")$status, "FAIL")
  cat(
    "# a change\n",
    file = file.path(p$home, "v001_functions/double_it.R"),
    append = TRUE
  )
  found <- row()
  real <- found$path == "results/v001/real/results.qs2"
  expect_identical(found$status[real], "FAIL")
  expect_identical(
    found$detail[real],
    with_fix(
      "results_current",
      paste0(
        "results/v001/real/results.qs2: these files differ from their md5 in the ",
        "manifest: v001_functions/double_it.R"
      )
    )
  )
  # The parameter inert of pbn.yml counts for the real results too.
  write_pbn_yml(
    p$home,
    "rules:",
    "  results_current: {inert: [v001_functions/double_it.R]}"
  )
  expect_identical(row()$status, "PASS")
})

test_that("export_blocks() prints no name and no md5 of a data file", {
  p <- data_project()
  files <- qs2::qs_read(
    file.path(p$home, "results/v001/real/results.qs2")
  )$manifest$data_files
  expect_length(files$md5, 2)
  plain <- utils::capture.output(export_blocks())
  hex <- read_hex(utils::capture.output(export_blocks(hex = TRUE)))
  expect_true(any(grepl("source_md5", plain, fixed = TRUE)))
  for (text in c(files$file, basename(files$file), files$md5, "data_files")) {
    expect_false(any(grepl(text, c(plain, hex), fixed = TRUE)), info = text)
  }
})

test_that("data_file_times warns on another time with the same size when the results have no md5, and results_pbn then passes", {
  p <- data_project()
  as_older_results(p)
  for (name in c("d.csv", "codes.csv")) {
    Sys.setFileTime(data_file(p, name), file.mtime(data_file(p, name)) + 60)
  }
  found <- data_findings(p, "data_file_times")
  expect_identical(found$status, "WARN")
  expect_identical(
    found$detail,
    with_fix(
      "data_file_times",
      paste0(
        "results/v001/real/results.qs2: the data file main/codes.csv and 1 more ",
        "got another time after the results of v001, with the same size: run ",
        "v001_run.R"
      )
    )
  )
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
  # The size of the other file changes too, so one file is left.
  cat("1,x\n", file = data_file(p, "codes.csv"), append = TRUE)
  expect_match(
    data_findings(p, "data_file_times")$detail,
    "the data file main/d.csv got another time after",
    fixed = TRUE
  )
  expect_identical(
    data_findings(p, "results_pbn")$detail,
    changed_text("real", "codes.csv")
  )
})

test_that("each file has its own md5 in the manifest, and one with NA keeps the warning", {
  p <- data_project()
  folders <- c(main = p$data_default)
  recorded <- with_file_md5(folder_files(folders), folders)
  Sys.setFileTime(data_file(p), file.mtime(data_file(p)) + 60)
  touched <- function() {
    return(data_file_changes(p$home, "v001", recorded)$touched)
  }
  changed <- function() {
    now <- data_file_changes(p$home, "v001", recorded)
    return(changed_data_files(p$home, "v001", recorded, now))
  }
  expect_identical(touched(), character(0))
  expect_identical(changed(), character(0))
  change_content(p)
  expect_identical(file.size(data_file(p)), recorded$size[2])
  expect_identical(touched(), character(0))
  expect_identical(changed(), "main/d.csv")
  recorded$md5[2] <- NA
  expect_identical(touched(), "main/d.csv")
  expect_identical(changed(), character(0))
})

test_that("a folder that is absent gives no finding, and the PASS line names it; a file that went from a folder that is there fails", {
  p <- data_project()
  file.remove(data_file(p))
  expect_identical(data_findings(p, "results_pbn")$detail, changed_text("real"))
  # An empty folder.
  file.remove(data_file(p, "codes.csv"))
  absent <- function() {
    for (rule in c("results_pbn", "data_file_times")) {
      row <- rule_findings(p$home, rule)
      expect_identical(row$status, "PASS")
      expect_match(row$detail, "\\(absent: main\\)$")
    }
  }
  absent()
  unlink(p$data_default, recursive = TRUE)
  absent()
})

test_that("a computed path of one folder hides no change in the others", {
  p <- local_project()
  lookup <- file.path(p$root, "lookup")
  dir.create(lookup)
  writeLines("code,label", file.path(lookup, "codes.csv"))
  sourced <- init(p, folders = c(main = p$data_default, lookup = lookup))
  sc <- scenarios(sourced$CFG, only = c("real", "known"))
  plan <- build_plan(sourced, sc)
  utils::capture.output(save_results(run_plan(plan), plan, sc))
  script <- file.path(p$home, "v001_run.R")
  lines <- readLines(script)
  lines[1] <- sub(
    "))",
    paste0(", lookup = file.path(\"", p$root, "\", \"lookup\")))"),
    lines[1],
    fixed = TRUE
  )
  writeLines(lines, script)
  absent <- rule_findings(p$home, "data_file_times")
  expect_match(absent$detail, "\\(absent: lookup\\)$")
  cat("x\n", file = data_file(p), append = TRUE)
  cat("x\n", file = file.path(lookup, "codes.csv"), append = TRUE)
  details <- data_findings(p, "results_pbn")$detail
  expect_true(changed_text("real") %in% details)
  expect_false(any(grepl("codes.csv", details, fixed = TRUE)))
})

# A project that is a git repository and holds its data folder data/, with a .gitkeep and
# a README.md that git tracks beside the data that it does not.
placeholder_project <- function(env = parent.frame()) {
  p <- local_project(env = env)
  p$data_default <- write_data(file.path(p$home, "data"))
  file.create(data_file(p, ".gitkeep"))
  writeLines("The data are elsewhere.", data_file(p, "README.md"))
  write_lines(p$home, "v001_run.R", run_script_lines("v001", "data"))
  write_lines(p$home, ".gitignore", c("results/v001/", "data/d.csv"))
  git_in(p$home, "init", "-q")
  git_in(p$home, "add", "-A")
  save_run(p, env = env)
  return(p)
}

test_that("a clone with the placeholders of a data folder gives no finding for the data that are not there", {
  p <- local_project()
  file.create(data_file(p, ".gitkeep"))
  save_run(p)
  recorded <- function(p) {
    file <- file.path(p$home, "results/v001/real/results.qs2")
    return(qs2::qs_read(file)$manifest$data_files$file)
  }
  expect_identical(recorded(p), c("main/.gitkeep", "main/d.csv"))
  file.remove(data_file(p))
  absent <- function(p) {
    for (rule in c("results_pbn", "data_file_times")) {
      row <- rule_findings(p$home, rule)
      expect_identical(row$status, "PASS")
      expect_match(row$detail, "\\(absent: main\\)$")
    }
  }
  absent(p)

  # Any other file that git tracks.
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  q <- placeholder_project()
  expect_identical(
    recorded(q),
    c("main/.gitkeep", "main/README.md", "main/d.csv")
  )
  expect_identical(nrow(data_findings(q, "results_pbn")), 0L)
  file.remove(data_file(q))
  absent(q)
})

test_that("a clone compares each data file that is there: a tracked file with another size or another md5 fails, although the data are gone", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  # README.md is there, and git ignores d.csv, which goes.
  p <- placeholder_project()
  file.remove(data_file(p))
  file <- data_file(p, "README.md")
  bytes <- read_bytes(file)
  time <- file.mtime(file)
  cat("More.\n", file = file, append = TRUE)
  # With the old time, so the size decides alone.
  Sys.setFileTime(file, time)
  expect_identical(
    data_findings(p, "results_pbn")$detail,
    changed_text("real", "README.md")
  )
  # The old content with another time, and then other content of the same size.
  writeBin(bytes, file)
  Sys.setFileTime(file, time + 60)
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
  expect_identical(nrow(data_findings(p, "data_file_times")), 0L)
  change_content(p, "README.md")
  expect_identical(
    data_findings(p, "results_pbn")$detail,
    changed_text("real", "README.md")
  )
})

test_that("a clone of older results warns on a tracked file with another time, and never on an empty file", {
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  p <- placeholder_project()
  as_older_results(p)
  file.remove(data_file(p))
  later <- function(name) {
    file <- data_file(p, name)
    return(Sys.setFileTime(file, file.mtime(file) + 60))
  }
  later(".gitkeep")
  row <- rule_findings(p$home, "data_file_times")
  expect_identical(row$status, "PASS")
  expect_match(row$detail, "\\(absent: main\\)$")
  later("README.md")
  expect_match(
    data_findings(p, "data_file_times")$detail,
    "the data file main/README.md got another time after",
    fixed = TRUE
  )
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
  # The folder with its data, so that .gitkeep is no placeholder of a clone.
  q <- local_project()
  file.create(data_file(q, ".gitkeep"))
  save_run(q)
  as_older_results(q)
  file <- data_file(q, ".gitkeep")
  Sys.setFileTime(file, file.mtime(file) + 60)
  expect_identical(nrow(data_findings(q, "data_file_times")), 0L)
})

test_that("a data file that R cannot read stops no run, has NA as its md5, and later keeps the warning", {
  p <- local_project()
  writeLines("code,label", data_file(p, "codes.csv"))
  hash <- function(files) {
    return(ifelse(basename(files) == "codes.csv", NA, md5_of(files)))
  }
  local_mocked_bindings(hash_files = hash)
  run <- save_run(p)
  expect_false(inherits(run$err, "error"))
  recorded <- qs2::qs_read(
    file.path(p$home, "results/v001/real/results.qs2")
  )$manifest$data_files
  expect_identical(recorded$md5, c(NA, md5_of(data_file(p))))
  Sys.setFileTime(data_file(p, "codes.csv"), Sys.time() + 60)
  expect_match(
    data_findings(p, "data_file_times")$detail,
    "the data file main/codes.csv got another time after",
    fixed = TRUE
  )
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
})

test_that("a data file with an md5 that R cannot read now is not changed: results_pbn passes, and data_file_times warns", {
  p <- data_project()
  Sys.setFileTime(data_file(p), file.mtime(data_file(p)) + 60)
  expect_true(can_read(data_file(p)))
  Sys.chmod(data_file(p), "000")
  withr::defer(Sys.chmod(data_file(p), "600"))
  # Windows and the user root read the file also without the permission.
  if (can_read(data_file(p))) {
    local_mocked_bindings(
      can_read = function(file) return(FALSE),
      hash_files = function(files) return(rep(NA_character_, length(files)))
    )
  }
  expect_no_warning(changed <- data_findings(p, "results_pbn"))
  expect_identical(nrow(changed), 0L)
  found <- data_findings(p, "data_file_times")
  expect_identical(found$status, "WARN")
  expect_match(
    found$detail,
    "the data file main/d.csv got another time after the results of v001, with the same size",
    fixed = TRUE
  )
})

test_that("the hash decides alone when R loses a data file after can_read()", {
  p <- data_project()
  Sys.setFileTime(data_file(p), file.mtime(data_file(p)) + 60)
  local_mocked_bindings(hash_files = function(files) {
    return(rep(NA_character_, length(files)))
  })
  expect_identical(nrow(data_findings(p, "results_pbn")), 0L)
})

test_that("the two rules read the manifest of a scenario folder once for the data files", {
  p <- data_project()
  files <- pbn_scope(p$home)
  cases <- scenario_cases(p$home, files)
  read <- character(0)
  manifest <- results_manifest
  local_mocked_bindings(
    results_manifest = function(folder) {
      read <<- c(read, basename(folder))
      return(manifest(folder))
    },
    scenario_cases = function(path, files) return(cases)
  )
  rule_data_file_times(p$home, files)
  expect_identical(sort(read), c("known", "null", "real"))
  read <- character(0)
  rule_results_pbn(p$home, files)
  # absent_file_rows() reads the real one too, to see whether its values are real.
  expect_identical(sort(read), c("known", "null", "real", "real"))
})

test_that("script_folders() reads the folders of the run script and evaluates nothing", {
  p <- local_project()
  folders <- function(value) {
    write_lines(
      p$home,
      "v001_run.R",
      paste0(
        "pbn::initialize_project(version = \"v001\", home = \".\", folders = ",
        value,
        ")"
      )
    )
    return(script_folders(p$home, "v001"))
  }
  expect_identical(
    folders("c(main = \"../data\", codes = \"/srv/codes\", mine = \"~/x\")"),
    c(main = file.path(p$home, "../data"), codes = "/srv/codes", mine = "~/x")
  )
  expect_identical(folders("\"N:/data\""), c(main = "N:/data"))
  for (value in c(
    "stop(\"evaluated\")",
    "x",
    "c(\"a\", \"b\")",
    "c(paste0(\"a\", \"b\"))"
  )) {
    expect_length(folders(value), 0)
  }
  # One computed path leaves the others as they are.
  expect_identical(
    folders(
      "c(main = \"../data\", lookup = file.path(\"..\", stop(\"evaluated\")))"
    ),
    c(main = file.path(p$home, "../data"), lookup = NA)
  )
  expect_no_warning(gone <- script_folders(p$home, "v002"))
  expect_length(gone, 0)
  # Such a folder is as an absent one: only a run gives its path.
  recorded <- data.frame(file = "main/d.csv", size = 1, mtime = 1)
  expect_identical(
    data_file_changes(p$home, "v001", recorded),
    list(
      changed = character(0),
      unsure = character(0),
      touched = character(0),
      absent = "main"
    )
  )
})
