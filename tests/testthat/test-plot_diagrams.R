# plot_dag() and plot_path_model(): rounded boxes and arrows.

dag_nodes <- function() {
  return(data.frame(
    id = c("a", "m", "y", "u"),
    x = c(0, 2.5, 5, 5),
    y = c(0, 1.5, 0, 2),
    label = c("Exposure", "Mediator", "Outcome", "Unmeasured"),
    kind = c("main", "adjusted", "main", "unmeasured")
  ))
}

dag_edges <- function() {
  return(data.frame(
    from = c("a", "m", "a", "u"),
    to = c("m", "y", "y", "y")
  ))
}

path_nodes <- function() {
  return(data.frame(
    id = c("a", "m", "y"),
    x = c(0, 2.5, 5),
    y = c(0, 1.5, 0),
    label = c("Exposure", "Mediator", "Outcome")
  ))
}

path_edges <- function() {
  return(data.frame(
    from = c("a", "m", "a"),
    to = c("m", "y", "y"),
    label = c("0.50", "0.20", "0.10")
  ))
}

test_that("plot_dag draws boxes, text and arrows, with a dashed arrow from an unmeasured node", {
  q <- plot_dag(dag_nodes(), dag_edges())
  expect_s3_class(q, "ggplot")
  expect_identical(length(q$layers), 3L)
  built <- ggplot2::ggplot_build(q)
  expect_identical(
    built$data[[3]]$linetype,
    c("solid", "solid", "solid", "dashed")
  )
  polygons <- built$data[[1]]
  expect_identical(unique(polygons$linetype[polygons$group == 3L]), "dashed")
})

test_that("plot_dag has one legend with only the kinds that the nodes use", {
  q <- plot_dag(dag_nodes(), dag_edges())
  fill <- ggplot2::get_guide_data(q, "fill")
  linetype <- ggplot2::get_guide_data(q, "linetype")
  expect_identical(
    as.vector(fill$.label),
    c("Exposure, mediator, outcome", "Adjusted for", "Unmeasured")
  )
  expect_identical(as.vector(linetype$.label), as.vector(fill$.label))
})

test_that("plot_dag stops on an arrow label, an unknown kind, an unknown node and a cycle", {
  e <- dag_edges()
  e$label <- "0.5"
  expect_error(plot_dag(dag_nodes(), e), "carries no estimates")
  n <- dag_nodes()
  n$kind[2] <- "other"
  expect_error(plot_dag(n, dag_edges()), "Unknown: other")
  e <- dag_edges()
  e$to[1] <- "z"
  expect_error(plot_dag(dag_nodes(), e), "Unknown: z")
  e <- rbind(dag_edges(), data.frame(from = "y", to = "a"))
  expect_error(plot_dag(dag_nodes(), e), "MUST NOT have a cycle")
})

test_that("plot_path_model draws each arrow label at its position, or at the midpoint", {
  e <- path_edges()
  q <- plot_path_model(path_nodes(), e)
  expect_identical(length(q$layers), 4L)
  labels <- ggplot2::ggplot_build(q)$data[[4]]
  arrows <- ggplot2::ggplot_build(q)$data[[3]]
  expect_identical(labels$label, e$label)
  expect_equal(labels$x, (arrows$x + arrows$xend) / 2)
  expect_equal(labels$y, (arrows$y + arrows$yend) / 2)
  e$label_x <- c(1, 4, 2.5)
  e$label_y <- c(1.2, 1.2, -0.3)
  e$hjust <- c(1, 0, 0.5)
  e$vjust <- c(0.5, 0.5, 1)
  labels <- ggplot2::ggplot_build(plot_path_model(path_nodes(), e))$data[[4]]
  expect_identical(labels$x, c(1, 4, 2.5))
  expect_identical(labels$y, c(1.2, 1.2, -0.3))
  expect_identical(labels$hjust, c(1, 0, 0.5))
  expect_identical(labels$vjust, c(0.5, 0.5, 1))
})

test_that("plot_path_model stops on an unknown node", {
  e <- path_edges()
  e$from[2] <- "z"
  expect_error(plot_path_model(path_nodes(), e), "Unknown: z")
})

test_that("plot_dag and plot_path_model stop on a duplicated id, and name it", {
  n <- dag_nodes()
  n$id[3] <- "m"
  expect_error(plot_dag(n, dag_edges()), "Duplicated: m\\.")
  n <- path_nodes()
  n$id[3] <- "a"
  expect_error(plot_path_model(n, path_edges()), "Duplicated: a\\.")
})

test_that("plot_dag and plot_path_model stop on a self-loop and on two boxes with the same centre", {
  e <- rbind(path_edges(), data.frame(from = "a", to = "a", label = "0.3"))
  expect_error(plot_path_model(path_nodes(), e), "from a node to itself: a\\.")
  e <- rbind(dag_edges(), data.frame(from = "a", to = "a"))
  expect_error(plot_dag(dag_nodes(), e), "from a node to itself: a\\.")
  n <- path_nodes()
  n$x[2] <- 0
  n$y[2] <- 0
  expect_error(
    plot_path_model(n, path_edges()),
    "MUST NOT have the same centre: a and m\\."
  )
  n <- dag_nodes()
  n$x[2] <- 0
  n$y[2] <- 0
  expect_error(
    plot_dag(n, dag_edges()),
    "MUST NOT have the same centre: a and m\\."
  )
})

test_that("plot_dag and plot_path_model stop when the two boxes of an arrow overlap or touch", {
  n <- path_nodes()
  n$x[2] <- 1
  n$y[2] <- 0
  expect_error(
    plot_path_model(n, path_edges()),
    "MUST NOT overlap or touch: a and m\\."
  )
  n <- dag_nodes()
  n$x[2] <- 1
  n$y[2] <- 0.5
  expect_error(plot_dag(n, dag_edges()), "MUST NOT overlap or touch: a and m\\.")
  n <- path_nodes()
  n$x[2] <- 1.7
  n$y[2] <- 0
  expect_error(
    plot_path_model(n, path_edges()),
    "MUST NOT overlap or touch: a and m\\."
  )
  n$x[2] <- 1.71
  expect_s3_class(plot_path_model(n, path_edges()), "ggplot")
})

test_that("plot_path_model stops on an arrow with no estimate", {
  e <- path_edges()
  e$label <- NULL
  expect_error(plot_path_model(path_nodes(), e), "MUST have a column label")
  e <- path_edges()
  e$label[2] <- NA
  expect_error(plot_path_model(path_nodes(), e), "No estimate: m -> y\\.")
  e <- path_edges()
  e$label[3] <- " "
  expect_error(plot_path_model(path_nodes(), e), "No estimate: a -> y\\.")
})

test_that("plot_dag and plot_path_model stop on an NA or non-numeric centre, and name the node", {
  n <- dag_nodes()
  n$y[4] <- NA
  expect_error(plot_dag(n, dag_edges()), "Bad node: u\\.")
  n <- path_nodes()
  n$x[2] <- NA
  expect_error(plot_path_model(n, path_edges()), "Bad node: m\\.")
  n <- path_nodes()
  n$x <- as.character(n$x)
  expect_error(plot_path_model(n, path_edges()), "Bad node: a, m, y\\.")
})

test_that("plot_dag with zero edges draws the boxes and the legend with no arrow", {
  e <- data.frame(from = character(), to = character())
  q <- plot_dag(dag_nodes(), e)
  expect_identical(length(q$layers), 2L)
  expect_no_error(ggplot2::ggplot_build(q))
  expect_identical(
    as.vector(ggplot2::get_guide_data(q, "fill")$.label),
    c("Exposure, mediator, outcome", "Adjusted for", "Unmeasured")
  )
})

# The text of each text grob in a grob tree.
grob_text <- function(x) {
  out <- character()
  if (inherits(x, "text")) {
    out <- x$label
  }
  for (ch in c(x$children, x$grobs)) {
    out <- c(out, grob_text(ch))
  }
  return(out)
}

test_that("plot_path_model draws a title as rich text, and a < or * of a label prints as itself", {
  e <- path_edges()
  e$title <- c("Ta", "Tb", "Tc")
  e$label <- c("p < 0.001", "2*3*4", "<i>0.10</i>")
  q <- plot_path_model(path_nodes(), e, ylim = c(-1, 2.5))
  expect_s3_class(q$layers[[4]]$geom, "GeomRichText")
  withr::local_pdf(NULL)
  text <- grob_text(ggplot2::ggplotGrob(q))
  expect_true(all(c("Ta", "Tb", "Tc") %in% text))
  expect_true("<" %in% text)
  expect_true("<i>0.10</i>" %in% text)
  expect_true("2*3*4" %in% text)
})

test_that("plot_path_model prints a & of a label as itself, also in a literal &lt;", {
  e <- path_edges()
  e$title <- c("Ta", "Tb", "Tc")
  e$label <- c("&lt;", "a & b", "0.10")
  q <- plot_path_model(path_nodes(), e, ylim = c(-1, 2.5))
  withr::local_pdf(NULL)
  text <- grob_text(ggplot2::ggplotGrob(q))
  expect_true("&lt;" %in% text)
  expect_true("&" %in% text)
})

test_that("plot_path_model draws an arrow with an NA or blank title without a title line", {
  e <- path_edges()
  e$title <- c("Ta", NA, " ")
  e$label <- c("0.50", "0.20", "0.10")
  q <- plot_path_model(path_nodes(), e, ylim = c(-1, 2.5))
  withr::local_pdf(NULL)
  text <- grob_text(ggplot2::ggplotGrob(q))
  expect_true("Ta" %in% text)
  expect_false("NA" %in% text)
  labels <- ggplot2::ggplot_build(q)$data[[4]]$label
  expect_identical(labels, c("**Ta**<br>0.50", "0.20", "0.10"))
})
