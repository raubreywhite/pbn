# The numbers table under a figure: panel_numbers().

utils::globalVariables(c("x", "row", "label"))

#' Draw a table of numbers under a figure with the same x scale
#'
#' `panel_numbers()` draws a table of numbers as a ggplot, with a full
#' outline on each cell. Put it under a figure with the same `xlim` with
#' patchwork, so each column of the table stands under its x position.
#'
#' @param d A data.frame with one row for each cell. The column `x` is the
#'   column of the cell, an integer from 1. The column `row` is its row, a
#'   factor with the bottom row as its first level. The column `label` is
#'   the text of the cell.
#' @param xlim The limits of the x scale, as in the figure above the table.
#' @param header The text of the header row, one string for each column of
#'   `d$x`, so `length(header)` MUST be `max(d$x)`.
#' @param corner The text of the cell left of the header row, above the row
#'   labels.
#' @param size The size of the text in mm, as in `ggplot2::geom_text()`. For
#'   a text size in points, give `points / ggplot2::.pt`.
#' @param label_width The width in points of the column of row labels. It
#'   stands left of the panel, in the space of the y axis.
#' @param base_size The base size of `ggplot2::theme_void()`.
#' @returns A ggplot.
#' @family output
#' @export
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   d <- data.frame(
#'     x = rep(1:3, times = 2),
#'     row = factor(rep(c("B", "A"), each = 3), levels = c("B", "A")),
#'     label = c("n = 10", "n = 12", "n = 9", "n = 20", "n = 18", "n = 21")
#'   )
#'   q <- panel_numbers(
#'     d,
#'     xlim = c(0.5, 3.5),
#'     header = c("Week 1", "Week 2", "Week 3"),
#'     corner = "Group",
#'     size = 10 / ggplot2::.pt
#'   )
#' }
panel_numbers <- function(
  d,
  xlim,
  header,
  corner,
  size,
  label_width = 150,
  base_size = 14
) {
  check_panel_numbers(d, header)
  n_row <- nlevels(d$row)
  n_col <- max(d$x)
  line_col <- "grey20"
  line_w <- 0.4
  q <- ggplot2::ggplot(
    d,
    ggplot2::aes(x = x, y = as.integer(row), label = label)
  )
  q <- q +
    ggplot2::annotate(
      "segment",
      x = 0.5,
      xend = n_col + 0.5,
      y = seq(0.5, n_row + 1.5),
      yend = seq(0.5, n_row + 1.5),
      colour = line_col,
      linewidth = line_w
    )
  q <- q +
    ggplot2::annotate(
      "segment",
      x = seq(0.5, n_col + 0.5),
      xend = seq(0.5, n_col + 0.5),
      y = 0.5,
      yend = n_row + 1.5,
      colour = line_col,
      linewidth = line_w
    )
  q <- q + ggplot2::geom_text(size = size, lineheight = 0.95)
  q <- q +
    ggplot2::annotate(
      "text",
      x = seq_len(n_col),
      y = n_row + 1,
      label = header,
      size = size
    )
  for (i in seq_len(n_row + 1)) {
    cell <- grid::grobTree(
      grid::rectGrob(
        x = grid::unit(0, "npc"),
        width = grid::unit(label_width, "pt"),
        hjust = 1,
        gp = grid::gpar(fill = NA, col = line_col, lwd = line_w * ggplot2::.pt)
      ),
      grid::textGrob(
        c(levels(d$row), corner)[i],
        x = grid::unit(0, "npc") - grid::unit(label_width - 6, "pt"),
        hjust = 0,
        gp = grid::gpar(fontsize = size * ggplot2::.pt, col = "black")
      )
    )
    q <- q +
      ggplot2::annotation_custom(
        cell,
        xmin = 0.5,
        xmax = 0.5,
        ymin = i - 0.5,
        ymax = i + 0.5
      )
  }
  q <- q +
    ggplot2::scale_x_continuous(
      NULL,
      breaks = NULL,
      limits = xlim,
      expand = c(0, 0)
    )
  # An empty axis label whose margin keeps room for the row-label column.
  q <- q +
    ggplot2::scale_y_continuous(
      NULL,
      breaks = 1,
      labels = "",
      limits = c(0.5, n_row + 1.5),
      expand = c(0, 0)
    )
  q <- q + ggplot2::coord_cartesian(clip = "off")
  q <- q + ggplot2::theme_void(base_size = base_size)
  q <- q +
    ggplot2::theme(
      axis.text.y = ggplot2::element_text(
        margin = ggplot2::margin(r = label_width)
      )
    )
  return(q)
}

# Stops on the inputs of panel_numbers() that would draw a wrong table
# without an error.
check_panel_numbers <- function(d, header) {
  missing <- setdiff(c("x", "row", "label"), names(d))
  if (length(missing) > 0) {
    stop(
      "`d` MUST have the columns x, row and label. It has no column ",
      paste(missing, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  if (!is.factor(d$row)) {
    stop(
      "`d$row` MUST be a factor, with the bottom row as its first level.",
      call. = FALSE
    )
  }
  if (!is.numeric(d$x) || anyNA(d$x) || any(d$x < 1 | d$x != round(d$x))) {
    stop(
      "`d$x` MUST hold whole numbers from 1, one for each column.",
      call. = FALSE
    )
  }
  if (anyDuplicated(data.frame(row = d$row, x = d$x)) > 0) {
    stop(
      "`d` MUST have at most one label for each row and column.",
      call. = FALSE
    )
  }
  if (length(header) != max(d$x)) {
    stop(
      "`header` MUST have one string for each column: length(header) is ",
      length(header),
      " and max(d$x) is ",
      max(d$x),
      ".",
      call. = FALSE
    )
  }
  return(invisible(TRUE))
}
