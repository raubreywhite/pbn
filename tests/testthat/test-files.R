# Deletions and folders that MUST happen, and file names that differ only in
# case.

test_that("delete_paths stops and names each file that is still there", {
  root <- withr::local_tempdir()
  a <- file.path(root, "a.qs2")
  writeLines("x", a)
  delete_paths(a)
  expect_false(file.exists(a))
  writeLines("x", a)
  local_mocked_bindings(remove_paths = function(paths, recursive) {
    return(invisible(NULL))
  })
  expect_error(
    delete_paths(c(a, file.path(root, "gone.qs2"))),
    paste0(
      "pbn could not delete ",
      a,
      ". Another program may hold it open, for example a viewer or an ",
      "editor. Close that program, and run the call again."
    ),
    fixed = TRUE
  )
})

# unlink() that deletes nothing, as on Windows for a file that another
# program holds open.
local_stuck_files <- function(env = parent.frame()) {
  local_mocked_bindings(
    remove_paths = function(paths, recursive) return(invisible(NULL)),
    .env = env
  )
  return(invisible(NULL))
}

test_that("save_results stops when it cannot empty sims_gitexclude/ of an earlier run", {
  p <- local_project()
  sourced <- init(p)
  sc <- scenarios(sourced$CFG)
  plan <- build_plan(sourced, sc)
  r <- run_plan(plan)
  utils::capture.output(save_results(r, plan, sc))
  # Each save first deletes the blocks. Without them, it comes to the next file.
  unlink(Sys.glob(file.path(p$home, "results/v001/*/blocks.qs2")))
  local_stuck_files()
  utils::capture.output(expect_error(
    save_results(r, plan, sc),
    paste0(
      "pbn could not delete ",
      file.path(p$home, "results/v001", "null", "sims_gitexclude"),
      ". Another program may hold it open"
    ),
    fixed = TRUE
  ))
})

test_that("save_results stops when it cannot delete an old results_gitexclude.qs2", {
  p <- local_project()
  sourced <- init(p)
  sc <- scenarios(sourced$CFG, only = "real")
  plan <- build_plan(sourced, sc)
  r <- run_plan(plan)
  utils::capture.output(save_results(r, plan, sc, gitexclude = "models"))
  # Each save first deletes the blocks. Without them, it comes to the next file.
  unlink(Sys.glob(file.path(p$home, "results/v001/*/blocks.qs2")))
  local_stuck_files()
  utils::capture.output(expect_error(
    save_results(r, plan, sc),
    paste0(
      "pbn could not delete ",
      file.path(p$home, "results/v001", "real", "results_gitexclude.qs2"),
      ". Another program may hold it open"
    ),
    fixed = TRUE
  ))
})

test_that("make_outputs stops when it cannot delete the output of a scenario whose checks failed", {
  p <- local_project()
  write_blocks_file(p$home, "Table 1" = sheet_block)
  run <- save_run(p)
  utils::capture.output(make_outputs(run$scenarios))
  write_lines(
    p$home,
    "results/v001/real/check.csv",
    c("assertion,expected,observed,pass", "a,1,2,FALSE")
  )
  local_stuck_files()
  utils::capture.output(expect_error(
    make_outputs(run$scenarios),
    paste0(
      "pbn could not delete ",
      file.path(p$home, "results/v001", "real", "output"),
      ". Another program may hold it open"
    ),
    fixed = TRUE
  ))
})

test_that("create_folder creates a folder with the folders above it, and passes a folder that is there", {
  root <- withr::local_tempdir()
  dir <- file.path(root, "a", "b")
  expect_identical(create_folder(dir), dir)
  expect_true(dir.exists(dir))
  expect_identical(create_folder(dir), dir)
})

test_that("create_folder tries again when dir.create() fails, as on a network drive for a folder that was just deleted", {
  root <- withr::local_tempdir()
  dir <- file.path(root, "output")
  tries <- 0
  local_mocked_bindings(make_folder = function(dir) {
    tries <<- tries + 1
    if (tries < 3) {
      warning("cannot create dir 'output', reason 'Permission denied'")
      return(FALSE)
    }
    return(dir.create(dir, recursive = TRUE))
  })
  expect_identical(create_folder(dir, wait = 0), dir)
  expect_identical(tries, 3)
  expect_true(dir.exists(dir))
})

test_that("create_folder stops and names the folder and what R said when the folder is not there after the last try", {
  root <- withr::local_tempdir()
  dir <- file.path(root, "output")
  tries <- 0
  local_mocked_bindings(make_folder = function(dir) {
    tries <<- tries + 1
    warning("cannot create dir 'output', reason 'Permission denied'")
    return(FALSE)
  })
  expect_error(
    create_folder(dir, wait = 0),
    paste0(
      "pbn could not create the folder ",
      dir,
      " in 8 tries. R says: cannot create dir 'output', reason 'Permission ",
      "denied'. Check that the folder above it exists and that you may write ",
      "there. On a network drive, wait a moment, and run the call again."
    ),
    fixed = TRUE
  )
  expect_identical(tries, 8)
  # dir.create() that says nothing and creates nothing.
  local_mocked_bindings(make_folder = function(dir) return(FALSE))
  expect_error(
    create_folder(dir, tries = 1, wait = 0),
    paste0(
      "pbn could not create the folder ",
      dir,
      " in 1 try. R says: nothing."
    ),
    fixed = TRUE
  )
})

test_that("create_folder does not count a folder that refuses a file, as a folder pending delete on a network drive does", {
  root <- withr::local_tempdir()
  dir <- file.path(root, "output")
  looks <- 0
  local_mocked_bindings(folder_writable = function(dir) {
    looks <<- looks + 1
    return(looks >= 3)
  })
  expect_identical(create_folder(dir, wait = 0), dir)
  expect_identical(looks, 3)
  local_mocked_bindings(folder_writable = function(dir) return(FALSE))
  expect_error(
    create_folder(dir, tries = 2, wait = 0),
    "pbn could not create the folder",
    fixed = TRUE
  )
})

test_that("folder_writable writes and deletes a file in a folder, and is FALSE for a folder that is not there", {
  root <- withr::local_tempdir()
  expect_true(folder_writable(root))
  expect_identical(
    list.files(root, all.files = TRUE, no.. = TRUE),
    character(0)
  )
  expect_false(folder_writable(file.path(root, "absent")))
})
