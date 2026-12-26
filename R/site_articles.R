# The articles of a package from its website, as pkgdown publishes them for a reader without a
# browser: one Markdown file for each article. pbn holds no list of the articles.

# What this R session knows about the websites: `failed` is TRUE after a connection that failed,
# and `asked` names the packages whose website gave no articles. Nothing is asked twice.
site_memory <- new.env(parent = emptyenv())

# The addresses in the field URL of the installed package `package`, and its version.
installed_package <- function(package) {
  url <- utils::packageDescription(package, fields = "URL")
  return(list(
    version = utils::packageVersion(package),
    urls = trimws(strsplit(url, "[,[:space:]]+")[[1]])
  ))
}

# Stops with a condition that write_docs() turns into its message. `connection` is TRUE when no
# website answered, so that another package needs no try. `absent` is TRUE when the website
# answered that it has no such page.
stop_site <- function(..., connection = FALSE, absent = FALSE) {
  stop(structure(
    class = c("pbn_site_error", "error", "condition"),
    list(
      message = paste0(...),
      call = NULL,
      connection = connection,
      absent = absent
    )
  ))
}

# Downloads `url`, and returns its lines. It waits for at most `seconds`, and tries once. The
# request holds the address only.
read_page <- function(url, seconds) {
  old <- options(timeout = seconds)
  on.exit(options(old))
  file <- tempfile("page_")
  on.exit(unlink(file), add = TRUE)
  # The warnings give the reason, and the error after them only says that it failed.
  said <- character(0)
  status <- tryCatch(
    withCallingHandlers(
      utils::download.file(
        url,
        file,
        method = if (startsWith(url, "file://")) "internal" else "libcurl",
        quiet = TRUE,
        mode = "wb"
      ),
      warning = function(w) {
        said <<- c(said, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) {
      said <<- c(conditionMessage(e), said)
      return(1L)
    }
  )
  if (!identical(as.integer(status), 0L) || length(said) > 0) {
    # A website that answers with a status such as 404 is there.
    is_file <- startsWith(url, "file://")
    answered <- is_file || any(grepl("'[45][0-9][0-9] ", said))
    absent <- any(grepl("'404 ", said)) ||
      (is_file && !file.exists(sub("file://", "", url, fixed = TRUE)))
    stop_site(
      url,
      ": ",
      utils::tail(said, 1),
      connection = !answered,
      absent = absent
    )
  }
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  if (!any(nzchar(trimws(lines)))) {
    stop_site(url, ": the file is empty")
  }
  return(lines)
}

# The website of a package: the first address of `urls` that has a pkgdown.yml, without a "/" at
# its end, and the content of that file. Only an address without that page leads to the next
# one. A file that cannot be read or names no article is a fault of the website.
find_site <- function(urls, seconds) {
  for (url in sub("/+$", "", urls)) {
    page <- paste0(url, "/pkgdown.yml")
    lines <- tryCatch(
      read_page(page, seconds),
      pbn_site_error = function(e) return(if (e$absent) NULL else stop(e))
    )
    if (is.null(lines)) {
      next
    }
    config <- tryCatch(
      yaml::yaml.load(paste(lines, collapse = "\n")),
      error = function(e) return(stop_site(page, ": ", conditionMessage(e)))
    )
    if (!is.list(config) || length(config[["articles"]]) == 0) {
      stop_site(page, " names no article")
    }
    return(list(url = url, config = config))
  }
  return(stop_site("no address in its DESCRIPTION has a pkgdown.yml"))
}

# The version of `package` on the website `url`, from its news. pandoc writes that page, so the
# first level 2 heading is exactly "## <package> <version>". Another heading there, in any form
# of Markdown, means that the version is not known, and an older heading never gives it. So does
# a code block or HTML before the heading, which could hide one.
site_version <- function(url, package, seconds) {
  news <- read_page(paste0(url, "/news/index.md"), seconds)
  first <- which(
    grepl("^ {0,3}(##([ \t]|$)|```|~~~|<)", news) |
      # The line above a line of dashes is a level 2 heading too.
      (grepl("[^ \t]", news) & c(grepl("^ {0,3}-+[ \t]*$", news[-1]), FALSE))
  )
  heading <- c(news[first], "")[1]
  start <- paste0("## ", package, " ")
  version <- substring(heading, nchar(start) + 1)
  if (!startsWith(heading, start) || !is_version(version)) {
    stop_site(
      url,
      "/news/index.md: the first heading does not name ",
      package,
      " and a version"
    )
  }
  return(package_version(version))
}

# TRUE when the text `x` is a version, such as "2027.1.9", and nothing else.
is_version <- function(x) {
  return(grepl("^[0-9]+([.-][0-9]+)+$", x))
}

# The path of the Markdown file of each article below <site>/articles/, named by its file in
# docs/, from the field `articles` of pkgdown.yml. Each entry gives one file. An entry without
# one simple name, or two entries for one file, is a fault of the website.
article_paths <- function(articles) {
  part <- "[A-Za-z0-9_-][A-Za-z0-9._-]*"
  simple <- function(x, end) {
    return(
      is.character(x) &&
        length(x) == 1 &&
        grepl(paste0("^(", part, "/)*", part, end, "$"), x)
    )
  }
  entries <- names(articles)
  good <- vapply(
    seq_along(articles),
    function(i) {
      return(simple(entries[i], "") && simple(articles[[i]], "[.]html"))
    },
    logical(1)
  )
  if (is.null(entries) || !all(good)) {
    stop_site("pkgdown.yml has an article without one simple file name")
  }
  paths <- sub("[.]html$", ".md", unlist(articles, use.names = FALSE))
  names(paths) <- basename(paths)
  # Two names that differ in capital letters only are one file on some computers.
  if (anyDuplicated(tolower(names(paths))) > 0) {
    stop_site("pkgdown.yml has two articles with the same file name")
  }
  return(paths[order(names(paths), method = "radix")])
}

# The lines `x` with a link to the file beside it for each link to one of the articles
# `paths` below the address `base`. A line of a code block stays as it is.
local_links <- function(x, paths, base) {
  prose <- !in_code_block(x)
  for (name in names(paths)) {
    page <- paste0("](", base, "/", sub("[.]md$", "", paths[[name]]))
    for (end in c(".html", ".md")) {
      for (after in c("#", ")")) {
        x[prose] <- gsub(
          paste0(page, end, after),
          paste0("](", name, after),
          x[prose],
          fixed = TRUE
        )
      }
    }
  }
  return(x)
}

# TRUE for each line of `x` in a code block. A fence closes at a line with as many marks.
in_code_block <- function(x) {
  marks <- nchar(sub("^ *(`*).*$", "\\1", x))
  inside <- logical(length(x))
  open <- 0
  for (i in seq_along(x)) {
    inside[i] <- open > 0 || marks[i] >= 3
    if (open == 0 && marks[i] >= 3) {
      open <- marks[i]
    } else if (open > 0 && marks[i] >= open) {
      open <- 0
    }
  }
  return(inside)
}

# The articles of the website of `package` as a list of lines, named by their files in docs/,
# with the address and the version of the website. Without `urls`, the addresses are those of
# the installed package. When the website has another version, there are no articles.
site_articles <- function(package, urls, version, seconds) {
  site <- find_site(urls, seconds)
  there <- site_version(site$url, package, seconds)
  out <- list(url = site$url, version = there, articles = NULL)
  if (there != version) {
    return(out)
  }
  paths <- article_paths(site$config$articles)
  base <- site$config[["urls"]][["article"]]
  if (is.null(base)) {
    base <- paste0(site$url, "/articles")
  }
  out$articles <- lapply(paths, function(path) {
    url <- paste0(site$url, "/articles/", path)
    lines <- read_page(url, seconds)
    if (!startsWith(lines[nzchar(trimws(lines))][1], "# ")) {
      stop_site(url, ": the page is no Markdown file with a title")
    }
    return(local_links(lines, paths, base))
  })
  return(out)
}
