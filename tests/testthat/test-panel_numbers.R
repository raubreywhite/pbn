# panel_numbers(): a table of numbers with a full outline on each cell.

# Three columns and four rows, with the bottom row first.
numbers_d <- function() {
  return(data.frame(
    x = rep(1:3, times = 4),
    row = factor(
      rep(c("D", "C", "B", "A"), each = 3),
      levels = c("D", "C", "B", "A")
    ),
    label = paste0("n = ", 1:12)
  ))
}

draw_numbers <- function(d = numbers_d(), header = c("W1", "W2", "W3")) {
  return(panel_numbers(
    d,
    xlim = c(0.5, 3.5),
    header = header,
    corner = "Group",
    size = 4
  ))
}

test_that("panel_numbers draws a line above and below each row and each column, and each label", {
  d <- numbers_d()
  built <- ggplot2::ggplot_build(draw_numbers(d))
  segments <- do.call(
    rbind,
    lapply(built$data, function(l) {
      if (!all(c("x", "xend", "y", "yend") %in% names(l))) {
        return(NULL)
      }
      return(l[, c("x", "xend", "y", "yend")])
    })
  )
  horizontal <- segments[segments$y == segments$yend, ]
  vertical <- segments[segments$x == segments$xend, ]
  expect_identical(nrow(horizontal), nlevels(d$row) + 2L)
  expect_identical(nrow(vertical), max(d$x) + 1L)
  expect_identical(sort(horizontal$y), seq(0.5, nlevels(d$row) + 1.5))
  expect_identical(sort(vertical$x), seq(0.5, max(d$x) + 0.5))
  labels <- unlist(lapply(built$data, function(l) return(l$label)))
  for (s in c(d$label, "W1", "W2", "W3")) {
    expect_true(s %in% labels, info = s)
  }
})

test_that("panel_numbers stops on a missing column, a row that is not a factor and a header of the wrong length", {
  d <- numbers_d()
  expect_error(
    draw_numbers(d[, c("x", "row")]),
    "It has no column label",
    fixed = TRUE
  )
  d_chr <- d
  d_chr$row <- as.character(d_chr$row)
  expect_error(draw_numbers(d_chr), "`d$row` MUST be a factor", fixed = TRUE)
  expect_error(
    draw_numbers(header = c("W1", "W2")),
    "length(header) is 2 and max(d$x) is 3",
    fixed = TRUE
  )
})

test_that("panel_numbers stops on a cell given twice and on an x that is not a whole number, and draws an empty cell", {
  d <- numbers_d()
  d_twice <- d
  d_twice$x[2] <- 1L
  expect_error(
    draw_numbers(d_twice),
    "at most one label for each row and column",
    fixed = TRUE
  )
  d_half <- d
  d_half$x[2] <- 1.5
  expect_error(draw_numbers(d_half), "MUST hold whole numbers", fixed = TRUE)
  d_gap <- d[-2, ]
  expect_s3_class(draw_numbers(d_gap), "ggplot")
})
