# The rules manual_has_supplement and manual_si_has_main.

# The manual manuscripts `files` in manuscript/manual/ of `home`, and no
# other file there.
write_manual <- function(home, files) {
  unlink(file.path(home, "manuscript", "manual"), recursive = TRUE)
  for (f in files) {
    write_lines(home, file.path("manuscript", "manual", f), "")
  }
  return(invisible(home))
}

# The rule, the status, the path and the detail of the rows of the two
# supplement rules. When project_findings() stops, one row with the rule
# "error" and the message, so that the comparison fails, and not the call.
supplement_rows <- function(home) {
  found <- tryCatch(project_findings(home), error = function(e) return(e))
  if (inherits(found, "error")) {
    return(data.frame(
      rule = "error",
      status = "error",
      path = "",
      detail = conditionMessage(found)
    ))
  }
  keep <- found$rule %in% supplement_rules
  return(found[keep, c("rule", "status", "path", "detail")])
}

test_that("manual_has_supplement fails a main manual file with no _si file at or below its version, and names the file to add", {
  p <- local_project()
  write_manual(p$home, "v001_m01_AB.docx")
  expect_identical(
    supplement_rows(p$home),
    data.frame(
      rule = c("manual_has_supplement", "manual_si_has_main"),
      status = c("FAIL", "PASS"),
      path = c("manuscript/manual/v001_m01_AB.docx", ""),
      detail = c(
        with_fix(
          "manual_has_supplement",
          paste0(
            "manuscript/manual/v001_m01_AB.docx: there is no supplement ",
            "manuscript/manual/vMMM_mKK_<INITIALS>_si.docx of any initials with MMM ",
            "at or below 001"
          )
        ),
        paste(
          "every manuscript/manual/vNNN_mKK_<INITIALS>_si.docx has the main file",
          "manuscript/manual/vNNN_mKK_<INITIALS>.docx"
        )
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_red("manual_has_supplement", project_findings(p$home))
  expect_identical(
    project_rules()$manual_has_supplement[[3]],
    paste(
      "add the supplement manuscript/manual/vNNN_mKK_<INITIALS>_si.docx, or",
      "turn the rule off with the line manual_has_supplement: off under",
      "rules: in pbn.yml"
    )
  )
  # A file with another suffix is not a supplement.
  write_manual(p$home, c("v001_m01_AB.docx", "v001_m01_AB_cover.docx"))
  expect_identical(
    supplement_rows(p$home)$status,
    c("FAIL", "PASS")
  )
})

test_that("v002_m01_AB.docx, v002_m01_AB_si.docx and v003_m01_CD.docx pass both rules, because the _si file of v002 covers v003 whatever its initials", {
  p <- local_project()
  write_manual(
    p$home,
    c("v002_m01_AB.docx", "v002_m01_AB_si.docx", "v003_m01_CD.docx")
  )
  found <- project_findings(p$home)
  expect_identical(
    intersect(failed_rules(found), supplement_rules),
    character(0)
  )
  expect_identical(
    supplement_rows(p$home)$status,
    c("PASS", "PASS")
  )
  expect_rule_green("manual_si_has_main", found)
  expect_rule_green("manual_has_supplement", found)
  # The _si file of v002 does not cover v001.
  write_manual(p$home, c("v001_m01_CD.docx", "v002_m01_AB_si.docx"))
  expect_identical(
    supplement_rows(p$home)[1, ],
    data.frame(
      rule = "manual_has_supplement",
      status = "FAIL",
      path = "manuscript/manual/v001_m01_CD.docx",
      detail = with_fix(
        "manual_has_supplement",
        paste0(
          "manuscript/manual/v001_m01_CD.docx: there is no supplement ",
          "manuscript/manual/vMMM_mKK_<INITIALS>_si.docx of any initials with MMM ",
          "at or below 001"
        )
      )
    ),
    ignore_attr = TRUE
  )
})

test_that("manual_si_has_main fails v002_m01_AB_si.docx beside v003_m01_AB.docx without v002_m01_AB.docx, and an _si file with no main file at all", {
  p <- local_project()
  write_manual(p$home, c("v002_m01_AB_si.docx", "v003_m01_AB.docx"))
  expect_identical(
    supplement_rows(p$home),
    data.frame(
      rule = c("manual_has_supplement", "manual_si_has_main"),
      status = c("PASS", "FAIL"),
      path = c("", "manuscript/manual/v002_m01_AB_si.docx"),
      detail = c(
        paste(
          "every manuscript/manual/vNNN_mKK_<INITIALS>.docx of the newest manual",
          "version NNN has a supplement",
          "manuscript/manual/vMMM_mKK_<INITIALS>_si.docx of any initials with MMM at",
          "or below NNN"
        ),
        with_fix(
          "manual_si_has_main",
          paste0(
            "manuscript/manual/v002_m01_AB_si.docx: there is no main file ",
            "manuscript/manual/v002_m01_AB.docx"
          )
        )
      )
    ),
    ignore_attr = TRUE
  )
  expect_rule_red("manual_si_has_main", project_findings(p$home))
  expect_identical(
    project_rules()$manual_si_has_main[[3]],
    paste(
      "add the main file manuscript/manual/vNNN_mKK_<INITIALS>.docx with the",
      "version and the initials of the _si file, or rename the _si file"
    )
  )
  # Other initials of the same version are not the main file.
  write_manual(p$home, c("v002_m01_AB_si.docx", "v002_m01_CD.docx"))
  expect_identical(
    supplement_rows(p$home)[, c("status", "path")],
    data.frame(
      status = c("PASS", "FAIL"),
      path = c("", "manuscript/manual/v002_m01_AB_si.docx")
    ),
    ignore_attr = TRUE
  )
  write_manual(p$home, "v001_m01_AB_si.docx")
  expect_identical(
    supplement_rows(p$home)[, c("status", "path")],
    data.frame(
      status = c("PASS", "FAIL"),
      path = c("", "manuscript/manual/v001_m01_AB_si.docx")
    ),
    ignore_attr = TRUE
  )
  expect_identical(
    intersect(failed_rules(project_findings(p$home)), supplement_rules),
    "manual_si_has_main"
  )
})

test_that("rules: manual_has_supplement: off gives OFF, and an allow entry of the path of the main file leaves no FAIL", {
  p <- local_project()
  write_manual(p$home, "v001_m01_AB.docx")
  write_lines(
    p$home,
    "pbn.yml",
    c(house_line, "rules:", "  manual_has_supplement: off")
  )
  expect_identical(
    supplement_rows(p$home)[1, c("rule", "status", "path", "detail")],
    data.frame(
      rule = "manual_has_supplement",
      status = "OFF",
      path = "",
      detail = "off in pbn.yml"
    ),
    ignore_attr = TRUE
  )
  write_lines(
    p$home,
    "pbn.yml",
    c(
      house_line,
      "allow:",
      "  manual_has_supplement: [manuscript/manual/v001_m01_AB.docx]"
    )
  )
  expect_false("FAIL" %in% supplement_rows(p$home)$status)
  # apply_allow() makes an allowed finding a WARN that ends in "(allowed)".
  expect_identical(
    supplement_rows(p$home)[1, c("status", "path", "detail")],
    data.frame(
      status = "WARN",
      path = "manuscript/manual/v001_m01_AB.docx",
      detail = with_fix(
        "manual_has_supplement",
        paste0(
          "manuscript/manual/v001_m01_AB.docx: there is no supplement ",
          "manuscript/manual/vMMM_mKK_<INITIALS>_si.docx of any initials with MMM ",
          "at or below 001 ",
          "(allowed)"
        )
      )
    ),
    ignore_attr = TRUE
  )
})

test_that("the supplement rules ignore manuscript/draft/: a draft main without _si and a draft _si without main give no finding", {
  p <- local_project()
  write_manual(p$home, c("v002_m01_AB.docx", "v002_m01_AB_si.docx"))
  write_lines(p$home, "manuscript/draft/v003_m01_CD.docx", "")
  write_lines(p$home, "manuscript/draft/v003_m01_EF_si.docx", "")
  rows <- supplement_rows(p$home)
  expect_identical(
    rows[, c("rule", "status", "path")],
    data.frame(
      rule = supplement_rules,
      status = c("PASS", "PASS"),
      path = c("", "")
    ),
    ignore_attr = TRUE
  )
  expect_false(any(startsWith(rows$path, "manuscript/draft/")))
})

test_that("manual_has_supplement reads only the main files of the newest manual version, so an older manual without a supplement passes", {
  p <- local_project()
  newest_pass <- paste(
    "every manuscript/manual/vNNN_mKK_<INITIALS>.docx of the newest manual",
    "version NNN has a supplement manuscript/manual/vMMM_mKK_<INITIALS>_si.docx",
    "of any initials with MMM at or below NNN"
  )
  write_manual(
    p$home,
    c("v001_m01_CD.docx", "v002_m01_AB.docx", "v002_m01_AB_si.docx")
  )
  expect_identical(
    supplement_rows(p$home)[, c("rule", "status", "path")],
    data.frame(
      rule = supplement_rules,
      status = c("PASS", "PASS"),
      path = c("", "")
    ),
    ignore_attr = TRUE
  )
  expect_identical(supplement_rows(p$home)$detail[1], newest_pass)
  # The newest version without a supplement still fails, and only it.
  write_manual(
    p$home,
    c("v001_m01_CD.docx", "v002_m01_AB.docx", "v002_m01_CD.docx")
  )
  expect_identical(
    supplement_rows(p$home)[, c("rule", "status", "path")],
    data.frame(
      rule = c(
        "manual_has_supplement",
        "manual_has_supplement",
        "manual_si_has_main"
      ),
      status = c("FAIL", "FAIL", "PASS"),
      path = c(
        "manuscript/manual/v002_m01_AB.docx",
        "manuscript/manual/v002_m01_CD.docx",
        ""
      )
    ),
    ignore_attr = TRUE
  )
  # An older supplement still covers the newest version.
  write_manual(
    p$home,
    c("v001_m01_AB.docx", "v001_m01_AB_si.docx", "v003_m01_CD.docx")
  )
  expect_identical(supplement_rows(p$home)$status, c("PASS", "PASS"))
})
