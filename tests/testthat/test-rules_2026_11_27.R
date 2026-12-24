# The rule no_nonum_outputs.

real_out <- "results/v001/real/output"

# An .xlsx file `rel` of `home` whose sheets have the names `sheets`.
write_xlsx_sheets <- function(home, rel, sheets) {
  file <- file.path(home, rel)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  empty <- rep(list(data.frame(x = 1)), length(sheets))
  openxlsx::write.xlsx(stats::setNames(empty, sheets), file)
  return(invisible(file))
}

# The findings of no_nonum_outputs of the project in `home`.
nonum_rows <- function(home) {
  found <- project_findings(home)
  out <- found[found$rule == "no_nonum_outputs", c("status", "path", "detail")]
  rownames(out) <- NULL
  return(out)
}

nonum_fix <- paste0(
  ". Fix: give the output the number of its display in the manuscript, ",
  "or remove it."
)

test_that("a project without nonum_ outputs passes no_nonum_outputs", {
  p <- local_project()
  write_xlsx_sheets(p$home, file.path(real_out, "tables.xlsx"), "tab_1_events")
  found <- project_findings(p$home)
  expect_rule_green("no_nonum_outputs", found)
  expect_identical(
    nonum_rows(p$home),
    data.frame(
      status = "PASS",
      path = "",
      detail = paste(
        "no output name of the newest version, and no sheet name of an .xlsx",
        "output, starts with nonum_"
      )
    )
  )
})

test_that("no_nonum_outputs matches the prefix nonum_ in any case, in a sheet name and in a file name", {
  p <- local_project()
  write_lines(p$home, file.path(real_out, "NONUM_x.png"), "")
  write_xlsx_sheets(
    p$home,
    file.path(real_out, "tables.xlsx"),
    c("tab_1_events", "Nonum_x", "NONUM_y")
  )
  books <- file.path(real_out, "tables.xlsx")
  png <- file.path(real_out, "NONUM_x.png")
  expect_rule_red("no_nonum_outputs", project_findings(p$home))
  expect_identical(
    nonum_rows(p$home),
    data.frame(
      status = rep("FAIL", 3),
      path = c(png, books, books),
      detail = paste0(
        c(
          paste0(png, ": the output name starts with nonum_"),
          paste0(books, ": the sheet \"Nonum_x\" starts with nonum_"),
          paste0(books, ": the sheet \"NONUM_y\" starts with nonum_")
        ),
        nonum_fix
      )
    )
  )
})
