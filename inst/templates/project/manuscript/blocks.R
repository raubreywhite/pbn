draw_effect <- function(x) {
  return(
    ggplot2::ggplot(x, ggplot2::aes(x = est, y = term, xmin = lo, xmax = hi)) +
      ggplot2::geom_pointrange() +
      ggplot2::labs(x = "Risk difference", y = NULL)
  )
}

effect <- function(results) {
  x <- results$risk_difference
  return(data.frame(
    term = x$term,
    est = x$estimate,
    lo = x$estimate - 1.96 * x$se,
    hi = x$estimate + 1.96 * x$se
  ))
}

blocks <- list(
  effect_plot = writeit::block(
    effect,
    figure = writeit::figure("fig_1_effect", draw_effect, formats = "png")
  ),
  effect_estimate = writeit::block(
    effect,
    format = "effect_table",
    table = writeit::table_sheet("tab_1_effect")
  )
)
