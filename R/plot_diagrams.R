# Box-and-arrow figures: plot_dag() for a causal diagram, and
# plot_path_model() for a fitted path diagram. Both draw with
# box_arrow_plot().

utils::globalVariables(c(
  "px",
  "py",
  "id",
  "kind",
  "x",
  "y",
  "label",
  "xs",
  "ys",
  "xe",
  "ye",
  "xl",
  "yl",
  "text",
  "hjust",
  "vjust"
))

# The fill and the border linetype of each house kind of node of a DAG.
dag_fills <- c(
  main = "#EAF1F8",
  adjusted = "grey80",
  not_adjusted = "white",
  unmeasured = "white"
)
dag_linetypes <- c(
  main = "solid",
  adjusted = "solid",
  not_adjusted = "solid",
  unmeasured = "dashed"
)

#' Draw a causal diagram (DAG) as rounded boxes and arrows
#'
#' `plot_dag()` draws the assumptions of a causal model as rounded boxes,
#' arrows and one legend of the kinds of box. A DAG carries no estimates, so
#' for arrows with estimates use [plot_path_model()].
#'
#' Each arrow runs on the line between two box centres, from the edge of one
#' box to the edge of the other. The two boxes of an arrow MUST NOT overlap
#' or touch.
#' Each `nodes$id` MUST be unique, and each `x` and `y` MUST be a number. An
#' arrow from an `unmeasured` node is dashed. The legend at the bottom shows
#' the fill and the border of each kind that `nodes$kind` uses, in the order
#' of `kinds`.
#'
#' @param nodes A data.frame with one row for each box. The column `id` is a
#'   unique name, `x` and `y` are the centre of the box, `label` is its text
#'   and `kind` is one of `names(kinds)`. The optional column `h` is the half
#'   height of each box, and replaces `box_height` for that box.
#' @param edges A data.frame with one row for each arrow. The columns `from`
#'   and `to` are values of `nodes$id`. A column `label` gives an error.
#'   Zero rows draw the boxes and the legend with no arrow.
#' @param kinds A named vector of legend labels, in legend order. Each name
#'   MUST be one of the four house kinds:
#'   * `main`, with the fill `#EAF1F8`.
#'   * `adjusted`, with the fill `grey80`.
#'   * `not_adjusted`, with a white fill.
#'   * `unmeasured`, with a white fill and a dashed border.
#' @param box_width The half width of a box, in the units of `x`.
#' @param box_height The half height of a box, in the units of `y`.
#' @param corner The radius of the round corner of a box.
#' @param text_size The size of the box text in mm, as in
#'   `ggplot2::geom_text()`.
#' @param xlim,ylim The limits of the plot. `NULL` gives the range of the
#'   boxes plus 0.2 on each side.
#' @param arrow_length The length of an arrowhead in points.
#' @param arrow_linewidth The line width of an arrow.
#' @param base_size The base size of `ggplot2::theme_void()`.
#' @returns A ggplot.
#' @family output
#' @export
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   nodes <- data.frame(
#'     id = c("a", "m", "y"),
#'     x = c(0, 2.5, 5),
#'     y = c(0, 1.5, 0),
#'     label = c("Exposure", "Mediator", "Outcome"),
#'     kind = "main"
#'   )
#'   edges <- data.frame(from = c("a", "m", "a"), to = c("m", "y", "y"))
#'   q <- plot_dag(nodes, edges)
#' }
plot_dag <- function(
  nodes,
  edges,
  kinds = c(
    main = "Exposure, mediator, outcome",
    adjusted = "Adjusted for",
    not_adjusted = "Not adjusted for",
    unmeasured = "Unmeasured"
  ),
  box_width = 1.15,
  box_height = 0.42,
  corner = 0.1,
  text_size = 4,
  xlim = NULL,
  ylim = NULL,
  arrow_length = 8,
  arrow_linewidth = 0.5,
  base_size = 13
) {
  check_dag(nodes, edges, kinds, box_width, box_height)
  from_kind <- nodes$kind[match(edges$from, nodes$id)]
  edges$linetype <- ifelse(from_kind == "unmeasured", "dashed", "solid")
  used <- names(kinds)[names(kinds) %in% nodes$kind]
  q <- box_arrow_plot(
    nodes,
    edges,
    box_width = box_width,
    box_height = box_height,
    corner = corner,
    text_size = text_size,
    label_size = NULL,
    xlim = xlim,
    ylim = ylim,
    arrow_length = arrow_length,
    arrow_linewidth = arrow_linewidth,
    fills = dag_fills,
    linetypes = dag_linetypes,
    legend_labels = kinds[used],
    base_size = base_size
  )
  q <- q +
    ggplot2::theme(
      legend.position = "bottom",
      legend.key.size = grid::unit(16, "pt"),
      legend.text = ggplot2::element_text(size = 12)
    )
  return(q)
}

#' Draw a fitted path diagram as rounded boxes and labelled arrows
#'
#' `plot_path_model()` draws a fitted path model: one rounded box for each
#' variable, and one arrow with its estimate for each path. For a causal
#' diagram with no estimates, use [plot_dag()].
#'
#' Each arrow runs on the line between two box centres, from the edge of one
#' box to the edge of the other. The two boxes of an arrow MUST NOT overlap
#' or touch.
#' Each `nodes$id` MUST be unique, and each `x` and `y` MUST be a number.
#' Each box has the fill `#EAF1F8`, and the figure has no legend.
#'
#' @param nodes A data.frame with one row for each box. The column `id` is a
#'   unique name, `x` and `y` are the centre of the box and `label` is its
#'   text. The optional column `h` is the half height of each box, and
#'   replaces `box_height` for that box.
#' @param edges A data.frame with one row for each arrow. The columns `from`
#'   and `to` are values of `nodes$id`. The column `label` is the estimate
#'   of the arrow, and MUST NOT be NA or empty. The optional columns
#'   `label_x` and `label_y` give the position of the text, and `hjust` and
#'   `vjust` its justification. Without them, the text is centred on the
#'   midpoint of the arrow. With the optional column `title`, ggtext draws
#'   the title in bold on the first line and `label` below it. A title can
#'   hold markdown, and a `&`, `<` or `*` in `label` prints as itself. An NA
#'   or blank title gives no title line.
#' @param label_size The size of the arrow text in mm, as in
#'   `ggplot2::geom_text()`.
#' @param xlim,ylim The limits of the plot. `NULL` gives the range of the
#'   boxes plus 0.2 on each side. An arrow text outside the limits is cut.
#' @inheritParams plot_dag
#' @returns A ggplot.
#' @family output
#' @export
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   nodes <- data.frame(
#'     id = c("a", "m", "y"),
#'     x = c(0, 2.5, 5),
#'     y = c(0, 1.5, 0),
#'     label = c("Exposure", "Mediator", "Outcome")
#'   )
#'   edges <- data.frame(
#'     from = c("a", "m", "a"),
#'     to = c("m", "y", "y"),
#'     label = c("0.50 (0.10 to 0.90)", "0.20 (0.05 to 0.35)", "0.10")
#'   )
#'   q <- plot_path_model(nodes, edges, ylim = c(-0.8, 2.2))
#' }
plot_path_model <- function(
  nodes,
  edges,
  box_width = 0.85,
  box_height = 0.32,
  corner = 0.1,
  text_size = 4.4,
  label_size = 3.6,
  xlim = NULL,
  ylim = NULL,
  arrow_length = 9,
  arrow_linewidth = 0.6,
  base_size = 13
) {
  check_path_model(nodes, edges, box_width, box_height)
  nodes$kind <- rep("box", nrow(nodes))
  edges$linetype <- rep("solid", nrow(edges))
  q <- box_arrow_plot(
    nodes,
    edges,
    box_width = box_width,
    box_height = box_height,
    corner = corner,
    text_size = text_size,
    label_size = label_size,
    xlim = xlim,
    ylim = ylim,
    arrow_length = arrow_length,
    arrow_linewidth = arrow_linewidth,
    fills = c(box = "#EAF1F8"),
    linetypes = c(box = "solid"),
    legend_labels = NULL,
    base_size = base_size
  )
  return(q)
}

# The backbone of plot_dag() and plot_path_model(). `nodes` has id, x, y,
# label and kind, and MAY have h. `edges` has from, to and linetype, and MAY
# have label, label_x, label_y, hjust and vjust. `fills` and `linetypes` map
# a kind to the fill and the border linetype of its box. `legend_labels`
# names the kinds of the legend, or is NULL for no legend.
box_arrow_plot <- function(
  nodes,
  edges,
  box_width,
  box_height,
  corner,
  text_size,
  label_size,
  xlim,
  ylim,
  arrow_length,
  arrow_linewidth,
  fills,
  linetypes,
  legend_labels,
  base_size
) {
  if (!"h" %in% names(nodes)) {
    nodes$h <- rep(box_height, nrow(nodes))
  }
  poly <- box_polygons(nodes, box_width, corner)
  arr <- box_arrows(nodes, edges, box_width)
  q <- ggplot2::ggplot()
  q <- q +
    ggplot2::geom_polygon(
      data = poly,
      ggplot2::aes(
        x = px,
        y = py,
        group = id,
        fill = kind,
        linetype = kind
      ),
      colour = "black",
      linewidth = 0.6
    )
  q <- q + kind_scales(fills, linetypes, legend_labels)
  q <- q +
    ggplot2::geom_text(
      data = nodes,
      ggplot2::aes(x = x, y = y, label = label),
      size = text_size,
      lineheight = 0.95
    )
  if (nrow(edges) > 0) {
    q <- q + arrow_layers(arr, edges, arrow_length, arrow_linewidth, label_size)
  }
  if (is.null(xlim)) {
    xlim <- range(nodes$x) + c(-1, 1) * (box_width + 0.2)
  }
  if (is.null(ylim)) {
    ylim <- range(nodes$y - nodes$h, nodes$y + nodes$h) + c(-0.2, 0.2)
  }
  q <- q + ggplot2::coord_fixed(xlim = xlim, ylim = ylim, expand = FALSE)
  q <- q + ggplot2::theme_void(base_size = base_size)
  return(q)
}

# The arrows, and the arrow text when `edges` has a label.
arrow_layers <- function(arr, edges, arrow_length, arrow_linewidth, label_size) {
  out <- list(ggplot2::geom_segment(
    data = arr,
    ggplot2::aes(x = xs, y = ys, xend = xe, yend = ye),
    linetype = arr$line,
    arrow = grid::arrow(
      length = grid::unit(arrow_length, "pt"),
      type = "closed"
    ),
    arrow.fill = "black",
    linewidth = arrow_linewidth,
    linejoin = "mitre"
  ))
  if ("label" %in% names(edges)) {
    out[[2]] <- ggplot2::geom_text(
      data = arr,
      ggplot2::aes(
        x = xl,
        y = yl,
        label = text,
        hjust = hjust,
        vjust = vjust
      ),
      size = label_size,
      lineheight = 1
    )
  }
  if ("title" %in% names(edges)) {
    out[[2]] <- ggtext::geom_richtext(
      data = arr,
      ggplot2::aes(
        x = xl,
        y = yl,
        label = text,
        hjust = hjust,
        vjust = vjust
      ),
      size = label_size,
      fill = NA,
      label.colour = NA,
      label.padding = grid::unit(0, "pt")
    )
  }
  return(out)
}

# The markdown of a rich arrow label: the title in bold on the first line,
# and the label below it. An NA or blank title gives no title line. Each
# newline of the label becomes a line break. A `&`, `<` or `*` of the label
# prints as itself, so `&` is escaped first.
rich_label <- function(title, label) {
  label <- gsub("&", "&amp;", label, fixed = TRUE)
  label <- gsub("<", "&lt;", label, fixed = TRUE)
  label <- gsub("*", "\\*", label, fixed = TRUE)
  label <- gsub("\n", "<br>", label, fixed = TRUE)
  no_title <- is.na(title) | !nzchar(trimws(title))
  head <- ifelse(no_title, "", paste0("**", title, "**<br>"))
  return(paste0(head, label))
}

# The fill and linetype scales of the boxes. One legend shows both when the
# two scales have the same title, breaks and labels. The limits are the
# kinds of the legend, so that the legend shows only those kinds.
kind_scales <- function(fills, linetypes, legend_labels) {
  if (is.null(legend_labels)) {
    return(list(
      ggplot2::scale_fill_manual(values = fills, guide = "none"),
      ggplot2::scale_linetype_manual(values = linetypes, guide = "none")
    ))
  }
  return(list(
    ggplot2::scale_fill_manual(
      NULL,
      values = fills,
      limits = names(legend_labels),
      breaks = names(legend_labels),
      labels = legend_labels
    ),
    ggplot2::scale_linetype_manual(
      NULL,
      values = linetypes,
      limits = names(legend_labels),
      breaks = names(legend_labels),
      labels = legend_labels
    )
  ))
}

# The outline of each box: a rectangle with a quarter circle of radius
# `corner` at each corner, 10 points for each quarter circle.
box_polygons <- function(nodes, box_width, corner) {
  w <- box_width
  r <- corner
  quarter <- seq(0, pi / 2, length.out = 10)
  out <- lapply(seq_len(nrow(nodes)), function(i) {
    h <- nodes$h[i]
    dx <- c(
      w - r + r * cos(quarter),
      -w + r - r * sin(quarter),
      -w + r - r * cos(quarter),
      w - r + r * sin(quarter)
    )
    dy <- c(
      h - r + r * sin(quarter),
      h - r + r * cos(quarter),
      -h + r - r * sin(quarter),
      -h + r - r * cos(quarter)
    )
    return(data.frame(
      id = nodes$id[i],
      kind = nodes$kind[i],
      px = nodes$x[i] + dx,
      py = nodes$y[i] + dy
    ))
  })
  return(do.call(rbind, out))
}

# The point where the line from the centre of box `a` to the centre of box
# `b` leaves box `a`.
at_box_edge <- function(a, b, box_width) {
  d <- c(b$x - a$x, b$y - a$y)
  s <- min(box_width / abs(d[1]), a$h / abs(d[2]))
  return(c(a$x, a$y) + s * d)
}

# One row for each arrow: its start, its end, its linetype and, when `edges`
# has a label, the text and its position.
box_arrows <- function(nodes, edges, box_width) {
  out <- lapply(seq_len(nrow(edges)), function(k) {
    a <- nodes[match(edges$from[k], nodes$id), ]
    b <- nodes[match(edges$to[k], nodes$id), ]
    s <- at_box_edge(a, b, box_width)
    e <- at_box_edge(b, a, box_width)
    return(data.frame(
      xs = s[1],
      ys = s[2],
      xe = e[1],
      ye = e[2],
      line = edges$linetype[k]
    ))
  })
  arr <- do.call(rbind, out)
  if ("label" %in% names(edges)) {
    arr$text <- edges$label
    if ("title" %in% names(edges)) {
      arr$text <- rich_label(edges$title, edges$label)
    }
    arr$xl <- edge_column(edges, "label_x", (arr$xs + arr$xe) / 2)
    arr$yl <- edge_column(edges, "label_y", (arr$ys + arr$ye) / 2)
    arr$hjust <- edge_column(edges, "hjust", 0.5)
    arr$vjust <- edge_column(edges, "vjust", 0.5)
  }
  return(arr)
}

# The column `name` of `edges`, or `default` when `edges` has no such column.
edge_column <- function(edges, name, default) {
  if (name %in% names(edges)) {
    return(edges[[name]])
  }
  return(rep_len(default, nrow(edges)))
}

# The input check that plot_dag() and plot_path_model() share. It stops on
# a duplicated id, a missing or non-numeric centre, an unknown node, an
# arrow from a node to itself, and an arrow between two boxes that overlap.
check_diagram <- function(nodes, edges, box_width, box_height) {
  dup <- unique(nodes$id[duplicated(nodes$id)])
  if (length(dup) > 0) {
    stop(
      "`nodes$id` MUST be unique. Duplicated: ",
      paste(dup, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  bad_xy <- !is.numeric(nodes$x) | !is.numeric(nodes$y)
  bad_xy <- bad_xy | is.na(nodes$x) | is.na(nodes$y)
  if (any(bad_xy)) {
    stop(
      "`nodes$x` and `nodes$y` MUST be numbers and not NA. Bad node: ",
      paste(nodes$id[bad_xy], collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  check_edge_nodes(nodes, edges)
  if (!"h" %in% names(nodes)) {
    nodes$h <- rep(box_height, nrow(nodes))
  }
  check_edge_boxes(nodes, edges, box_width)
  return(invisible(TRUE))
}

# Stops on an arrow from a node to itself, on an arrow between two boxes
# with the same centre, and on an arrow between two boxes that overlap or
# touch. An arrow between overlapping boxes would point backwards, and an
# arrow between touching boxes would have zero length.
check_edge_boxes <- function(nodes, edges, box_width) {
  loop <- edges$from == edges$to
  if (any(loop)) {
    stop(
      "An arrow MUST NOT go from a node to itself: ",
      paste(edges$from[loop], collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  a <- match(edges$from, nodes$id)
  b <- match(edges$to, nodes$id)
  dx <- abs(nodes$x[a] - nodes$x[b])
  dy <- abs(nodes$y[a] - nodes$y[b])
  pair <- paste(edges$from, "and", edges$to)
  same <- dx == 0 & dy == 0
  if (any(same)) {
    stop(
      "The two boxes of an arrow MUST NOT have the same centre: ",
      paste(pair[same], collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  overlap <- dx <= 2 * box_width & dy <= nodes$h[a] + nodes$h[b]
  if (any(overlap)) {
    stop(
      "The two boxes of an arrow MUST NOT overlap or touch: ",
      paste(pair[overlap], collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  return(invisible(TRUE))
}

# Stops on the inputs of plot_path_model() that would draw a wrong path
# diagram: those of check_diagram(), and an arrow with no estimate.
check_path_model <- function(nodes, edges, box_width, box_height) {
  check_diagram(nodes, edges, box_width, box_height)
  if (!"label" %in% names(edges)) {
    stop(
      "`edges` MUST have a column label: a path model carries an estimate ",
      "on each arrow. Use plot_dag() for a diagram with no estimates.",
      call. = FALSE
    )
  }
  no_label <- is.na(edges$label) | !nzchar(trimws(edges$label))
  if (any(no_label)) {
    stop(
      "Each arrow MUST have an estimate in `edges$label`. No estimate: ",
      paste(edges$from[no_label], "->", edges$to[no_label], collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  return(invisible(TRUE))
}

# Stops on an edge that names a node that `nodes$id` does not have.
check_edge_nodes <- function(nodes, edges) {
  unknown <- setdiff(c(edges$from, edges$to), nodes$id)
  if (length(unknown) > 0) {
    stop(
      "`edges$from` and `edges$to` MUST be values of `nodes$id`. Unknown: ",
      paste(unknown, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  return(invisible(TRUE))
}

# Stops on the inputs of plot_dag() that do not describe a DAG.
check_dag <- function(nodes, edges, kinds, box_width, box_height) {
  if ("label" %in% names(edges)) {
    stop(
      "`edges` MUST NOT have a column label: a DAG carries no estimates. ",
      "Use plot_path_model() for a path diagram with estimates.",
      call. = FALSE
    )
  }
  not_house <- setdiff(names(kinds), names(dag_fills))
  if (length(not_house) > 0) {
    stop(
      "The names of `kinds` MUST be house kinds: ",
      paste(names(dag_fills), collapse = ", "),
      ". Unknown: ",
      paste(not_house, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  bad_kind <- setdiff(nodes$kind, names(kinds))
  if (length(bad_kind) > 0) {
    stop(
      "`nodes$kind` MUST be one of names(kinds): ",
      paste(names(kinds), collapse = ", "),
      ". Unknown: ",
      paste(bad_kind, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  check_diagram(nodes, edges, box_width, box_height)
  cycle <- cycle_nodes(nodes$id, edges$from, edges$to)
  if (length(cycle) > 0) {
    stop(
      "The graph MUST NOT have a cycle: a DAG is acyclic. ",
      "These nodes are on a cycle or after one: ",
      paste(cycle, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  return(invisible(TRUE))
}

# The nodes that a topological sort cannot reach: those on a cycle, and
# those that come after a cycle. Zero length when the graph is acyclic.
cycle_nodes <- function(ids, from, to) {
  left <- ids
  roots <- ids
  while (length(roots) > 0) {
    open <- to %in% left & from %in% left
    roots <- setdiff(left, to[open])
    left <- setdiff(left, roots)
  }
  return(left)
}
