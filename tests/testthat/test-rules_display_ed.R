# The Extended Data series of the rule display_numbering, on the sets
# house_2026_11_27 and house_2026_11_28. Nature journals number Extended
# Data apart from the supplementary items: fig_edN_<name>, the sheets tab_edN
# and fig_edN_<name>, "Extended Data Fig. N" and "Extended Data Table N".

# A project of local_project_27() on the set `set`.
local_project_ed <- function(set, env = parent.frame()) {
  p <- local_project_27(env = env)
  write_lines(p$home, "pbn.yml", paste0("extends: ", set))
  return(p)
}

sets <- c("house_2026_11_27", "house_2026_11_28")

test_that("a project with fig_ed4_x.pdf, its sheet fig_ed4_x and the sheet tab_ed2 passes display_numbering", {
  for (set in sets) {
    p <- local_project_ed(set)
    write_lines(p$home, file.path(real_out, "fig_ed4_x.pdf"), "")
    write_xlsx_sheets(
      p$home,
      file.path(real_out, "data_behind_figures.xlsx"),
      "fig_ed4_x"
    )
    write_xlsx_sheets(p$home, file.path(real_out, "tables.xlsx"), "tab_ed2")
    write_lines(p$home, file.path(real_out, "fig_ed1_flow_external.txt"), "")
    write_lines(p$home, file.path(real_out, "tab_ed3_x_external.txt"), "")
    expect_identical(display_rows(p$home), pass_names, info = set)
  }
})

test_that("display_numbering fails fig_ed_x.pdf without a number, a file tab_ed1_x.csv and the sheets ed4 and fig_ed_x, and its messages name the ed forms", {
  p <- local_project_ed("house_2026_11_28")
  for (f in c("fig_ed_x.pdf", "tab_ed1_x.csv")) {
    write_lines(p$home, file.path(real_out, f), "")
  }
  write_xlsx_sheets(p$home, file.path(real_out, "tables.xlsx"), "ed4")
  write_xlsx_sheets(
    p$home,
    file.path(real_out, "data_behind_figures.xlsx"),
    "fig_ed_x"
  )
  expect_identical(
    display_rows(p$home),
    fail_rows(c(
      paste0(
        real_out,
        "/tab_ed1_x.csv: a numbered table MUST be a sheet tab_N, tab_sN or ",
        "tab_edN of tables.xlsx, or an item tab_N_<name>_external.txt"
      ),
      paste0(
        real_out,
        "/fig_ed_x.pdf: an output name MUST start with fig_N_, fig_sN_, ",
        "fig_edN_ or nonum_, end with _external.txt after tab_N_, tab_sN_ or ",
        "tab_edN_, or be tables.xlsx or data_behind_figures.xlsx"
      ),
      paste0(
        real_out,
        "/data_behind_figures.xlsx: the sheet \"fig_ed_x\" MUST be named ",
        "fig_N_<name>, fig_sN_<name> or fig_edN_<name> or nonum_<name>"
      ),
      paste0(
        real_out,
        "/tables.xlsx: the sheet \"ed4\" MUST be named tab_N, tab_sN or ",
        "tab_edN or nonum_<name>"
      )
    ))
  )
})

test_that("the file fig_ed4_x.pdf matches its data sheet fig_ed4_x by the key fig_ed4", {
  expect_identical(
    display_key(c("fig_ed4_x.pdf", "fig_ed4_x", "tab_ed2", "fig_s1_x")),
    c("fig_ed4", "fig_ed4", "tab_ed2", "fig_s1")
  )
  p <- local_project_ed("house_2026_11_27")
  write_lines(p$home, file.path(real_out, "fig_ed4_x.pdf"), "")
  write_xlsx_sheets(
    p$home,
    file.path(real_out, "data_behind_figures.xlsx"),
    "fig_ed4_x"
  )
  expect_identical(
    display_figure_data_rows(
      p$home,
      display_output_files(
        project_entries(p$home),
        "v01"
      )
    ),
    display_row(character(0), character(0))
  )
  # The sheet fig_4_x is no data of fig_ed4_x.pdf.
  write_xlsx_sheets(
    p$home,
    file.path(real_out, "data_behind_figures.xlsx"),
    "fig_4_x"
  )
  expect_identical(
    display_rows(p$home),
    fail_rows(c(
      paste0(
        real_out,
        "/fig_ed4_x.pdf: data_behind_figures.xlsx of ",
        real_out,
        "/ has no sheet fig_ed4_<name> with the data of the figure"
      ),
      paste0(
        real_out,
        "/data_behind_figures.xlsx: the sheet fig_4_x has no figure file ",
        "fig_4_<name> in ",
        real_out,
        "/"
      )
    ))
  )
})

test_that("Extended Data Fig. 4 is keyed fig_ed4, not fig_4, in each citation form", {
  expect_identical(
    display_cited_keys(paste(
      "Extended Data Fig. 4, Figure 4, Extended Data Figs. 5 and 6,",
      "Extended Data Figure 7, Extended Data Figures 8-9,",
      "Extended Data Table 1, Extended Data Tables 2 and 3,",
      "extended data Table 4, Supplementary Table 5."
    )),
    c(
      "fig_ed4",
      "fig_4",
      "fig_ed5",
      "fig_ed6",
      "fig_ed7",
      "fig_ed8",
      "fig_ed9",
      "tab_ed1",
      "tab_ed2",
      "tab_ed3",
      "tab_ed4",
      "tab_s5"
    )
  )
})

test_that("display_numbering checks the order 1, 2, 3 of the Extended Data figures apart from the figures", {
  p <- local_project_ed("house_2026_11_27")
  paper <- "manuscript/built/v01/paper.md"
  write_real_items(p$home, figures = c("fig_1", "fig_ed2"))
  write_paper(p$home, "Figure 1 shows the gap. Extended Data Fig. 2 the flow.")
  # Extended Data Fig. 2 does not count as Figure 2 after Figure 1.
  expect_identical(
    display_rows(p$home),
    fail_rows(c(
      paste0(
        paper,
        ": the first citations of the Extended Data figures come in the ",
        "order Extended Data Figure 2. They MUST come in the order 1, 2, 3, ",
        "... with no gap, so Extended Data Figure 2 MUST be Extended Data ",
        "Figure 1"
      )
    ))
  )

  unlink(file.path(p$home, real_out), recursive = TRUE)
  write_real_items(
    p$home,
    figures = c("fig_1", "fig_2", "fig_ed1", "fig_ed2"),
    tables = c("tab_ed1")
  )
  write_paper(
    p$home,
    paste(
      "Extended Data Fig. 1 and Extended Data Table 1 come first. Figure 1",
      "shows the gap, Extended Data Figs. 1 and 2 the details, and Figure 2",
      "the centiles."
    )
  )
  expect_identical(display_rows(p$home), pass_match())

  write_paper(
    p$home,
    "Figure 1 and Figure 2. Extended Data Figs. 2 and 1, Extended Data Table 1."
  )
  expect_identical(
    display_rows(p$home),
    fail_rows(paste0(
      paper,
      ": the first citations of the Extended Data figures come in the order ",
      "Extended Data Figure 2, Extended Data Figure 1. They MUST come in the ",
      "order 1, 2, 3, ... with no gap, so Extended Data Figure 2 MUST be ",
      "Extended Data Figure 1"
    ))
  )
})

test_that("display_numbering matches Extended Data citations against the Extended Data outputs", {
  p <- local_project_ed("house_2026_11_28")
  paper <- "manuscript/built/v01/paper.md"
  write_real_items(p$home, figures = c("fig_1", "fig_ed1"))
  write_paper(p$home, "Figure 1 and Extended Data Table 1.")
  expect_identical(
    display_rows(p$home),
    fail_rows(c(
      paste0(
        real_out,
        "/fig_ed1_x.png: Extended Data Figure 1 of the output is not in the ",
        "manuscript ",
        paper
      ),
      paste0(
        paper,
        ": Extended Data Table 1 of the manuscript has no sheet tab_ed1 of ",
        "tables.xlsx or file tab_ed1_<name>_external.txt in ",
        real_out,
        "/"
      )
    ))
  )
})

test_that("an Extended Data caption takes Fig. and the delimiter |, and needs a citation outside it", {
  for (x in c(
    "**Extended Data Fig. 4 |** The gap.",
    "**Extended Data Fig. 4** | The gap.",
    "Extended Data Fig. 4 | The gap.",
    "Extended Data Fig. 4. The gap.",
    "Extended Data Figure 4: The gap.",
    "![Extended Data Fig. 4 | The gap](fig_ed4_x.png)"
  )) {
    expect_identical(display_caption_key(x), "fig_ed4", info = x)
  }
  expect_identical(display_caption_key("Extended Data Table 1: x"), "tab_ed1")
  expect_identical(
    display_caption_key("Extended Data Fig. 4 shows the gap."),
    NA_character_
  )
  # The delimiter | stays an Extended Data form.
  expect_identical(display_caption_key("Figure 1 | The gap."), NA_character_)

  p <- local_project_ed("house_2026_11_27")
  paper <- "manuscript/built/v01/paper.md"
  write_real_items(p$home, figures = c("fig_1", "fig_ed1"))
  caption <- "**Extended Data Fig. 1 |** The flow."
  write_paper(p$home, c("Figure 1 shows the gap.", "", caption))
  expect_identical(
    display_rows(p$home),
    fail_rows(paste0(
      paper,
      ": Extended Data Figure 1 has a caption, but the text cites it nowhere ",
      "outside its caption"
    ))
  )
  write_paper(
    p$home,
    c("Figure 1 and Extended Data Fig. 1 show the gap.", "", caption)
  )
  expect_identical(display_rows(p$home), pass_match())
})

test_that("a project with main, Extended Data and supplementary figures and tables, and a manuscript that matches, passes display_numbering", {
  for (set in sets) {
    p <- local_project_ed(set)
    write_real_items(
      p$home,
      figures = c("fig_1", "fig_2", "fig_ed1", "fig_ed2", "fig_s1"),
      tables = c("tab_1", "tab_ed1", "tab_s1", "nonum_notes")
    )
    write_lines(p$home, file.path(real_out, "tab_ed2_x_external.txt"), "")
    write_paper(
      p$home,
      c(
        "Figure 1 shows the gap, and Extended Data Figs. 1 and 2 show the",
        "details. Table 1 and Extended Data Tables 1 and 2 hold the numbers.",
        "Figure 2, Supplementary Figure 1 and Table S1 add the rest.",
        "",
        "**Figure 1.** The gap.",
        "",
        "**Extended Data Fig. 1 |** The details.",
        "",
        "Extended Data Table 2: The external numbers."
      )
    )
    expect_identical(display_rows(p$home), pass_match(), info = set)
  }
})
