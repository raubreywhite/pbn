effect_table <- function(x) {
  return(data.frame(
    Term = x$term,
    Difference = writeit::house_formatters()$ci(x)
  ))
}
