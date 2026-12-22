# The reader of the YAML files of the table 1 styles. checkit reads pbn.yml.

# Reads a YAML file. A word that YAML reads as a boolean, such as off, yes, no, on, y,
# true and false, stays its text with the class pbn_yaml_bool. A sequence stays a
# list, so that each element keeps its class.
read_yaml_file <- function(file) {
  bool <- function(x) return(structure(x, class = "pbn_yaml_bool"))
  text <- readLines(file, warn = FALSE, encoding = "UTF-8")
  return(yaml::yaml.load(
    paste(text, collapse = "\n"),
    handlers = list(
      "bool#yes" = bool,
      "bool#no" = bool,
      seq = function(x) return(x)
    )
  ))
}

# TRUE when YAML read `x` as a boolean word.
is_yaml_bool <- function(x) {
  return(inherits(x, "pbn_yaml_bool"))
}
