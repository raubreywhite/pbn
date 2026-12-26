# docs/ in a project: the articles of pbn and of writeit from their websites, each package in the
# folder docs/<package>-<version>/. A folder that is there is complete. git tracks the folders, and
# no rule of check_all() reads them.

docs_folder <- "docs"

# The packages whose articles a project gets.
docs_packages <- c("pbn", "writeit")

# The one file of each package that an older pbn wrote directly into docs/, and the end of the
# first line of such a file, after the package and its version.
old_docs <- c(pbn = "pbn.md", writeit = "writing-a-manuscript.md")
old_docs_mark <- ": copied by pbn, do not edit."

# The versions of the folders docs/<package>-<version>/ of the project in `home`, named by the
# folder.
docs_versions <- function(home, package) {
  names <- list.files(file.path(home, docs_folder))
  names <- names[is_docs_folder(names, package)]
  names <- names[dir.exists(file.path(home, docs_folder, names))]
  versions <- package_version(substring(names, nchar(package) + 2))
  return(stats::setNames(as.list(versions), names))
}

# TRUE for each name of `names` that is `package`, a hyphen and a version, and nothing else.
is_docs_folder <- function(names, package) {
  start <- paste0(package, "-")
  return(
    startsWith(names, start) & is_version(substring(names, nchar(start) + 1))
  )
}

# The folder that holds the temporary folder of each R session of this computer.
temporary_folder <- function() {
  return(dirname(tempdir()))
}

# TRUE when `home` is in the temporary folder of this computer, such as the project of an example,
# of a test or of an article. Such a project gets no articles.
is_temporary <- function(home) {
  path <- function(x) return(paste0(normalizePath(x, winslash = "/"), "/"))
  return(startsWith(path(home), path(temporary_folder())))
}

# Brings docs/ of the project in `home` up to the installed packages. It asks the website of a
# package only when the installed version is newer than each folder of the package, and it never
# stops. `sites` holds the addresses of the website of each package in place of those in its
# DESCRIPTION, for a test. `seconds` is the time limit of one file.
write_docs <- function(home, sites = NULL, seconds = 10) {
  if (!is.null(sites) || !is_temporary(home)) {
    for (package in docs_packages) {
      tryCatch(
        write_package_docs(package, home, sites[[package]], seconds),
        error = function(e) {
          message(
            "pbn could not write the articles of ",
            package,
            " into ",
            docs_folder,
            "/: ",
            conditionMessage(e)
          )
          return(NULL)
        }
      )
    }
  }
  tryCatch(report_old_names(home), error = function(e) return(NULL))
  return(invisible(NULL))
}

# Downloads the articles of `package` when the installed version is newer than each of its
# folders, and says in one message what it did.
write_package_docs <- function(package, home, urls, seconds) {
  installed <- installed_package(package)
  there <- docs_versions(home, package)
  current <- vapply(
    there,
    function(version) return(version >= installed$version),
    logical(1)
  )
  if (
    any(current) ||
      isTRUE(site_memory$failed) ||
      package %in% site_memory$asked
  ) {
    return(invisible(NULL))
  }
  if (is.null(urls)) {
    urls <- installed$urls
  }
  site <- ask_site(package, urls, installed$version, seconds)
  if (is.null(site)) {
    return(invisible(NULL))
  }
  folder <- paste0(package, "-", site$version)
  write_folder(file.path(home, docs_folder), folder, site$articles)
  old <- c(paste0(names(there), "/", recycle0 = TRUE), old_doc(package, home))
  unlink(
    file.path(home, docs_folder, sub("/$", "", old)),
    recursive = TRUE,
    expand = FALSE
  )
  left <- file.exists(file.path(home, docs_folder, sub("/$", "", old)))
  message(
    "pbn: wrote ",
    docs_folder,
    "/",
    folder,
    "/ from ",
    site$url,
    ": ",
    toString(names(site$articles)),
    say_files("removed", old[!left]),
    say_files("could not remove", old[left]),
    "."
  )
  return(invisible(NULL))
}

# "; <verb> docs/<file> and docs/<file>", or "" without a file.
say_files <- function(verb, files) {
  if (length(files) == 0) {
    return("")
  }
  files <- paste0(docs_folder, "/", files)
  return(paste0("; ", verb, " ", paste(files, collapse = " and ")))
}

# site_articles() of `package`, or NULL with one message when the website does not answer, misses
# a file or has another version. Then this session does not ask it again.
ask_site <- function(package, urls, installed, seconds) {
  stays <- paste0(", so ", docs_folder, "/ stays as it is. ")
  site <- tryCatch(
    site_articles(package, urls, installed, seconds),
    pbn_site_error = function(e) return(e)
  )
  if (!inherits(site, "condition") && !is.null(site$articles)) {
    return(site)
  }
  site_memory$asked <- c(site_memory$asked, package)
  if (inherits(site, "condition")) {
    site_memory$failed <- isTRUE(site_memory$failed) || site$connection
    message(
      "pbn: could not download the articles of ",
      package,
      stays,
      "The next R session tries again. ",
      conditionMessage(site)
    )
  } else if (site$version > installed) {
    message(
      "pbn: ",
      site$url,
      " has the articles of ",
      package,
      " ",
      site$version,
      ", and ",
      installed,
      " is installed here",
      stays,
      "Update ",
      package,
      "."
    )
  } else {
    message(
      "pbn: ",
      site$url,
      " still has the articles of ",
      package,
      " ",
      site$version,
      ", and ",
      installed,
      " is installed here",
      stays,
      "The next R session tries again."
    )
  }
  return(NULL)
}

# Writes the files `articles` into the new folder `name` of the folder `docs`. The files stand in a
# hidden folder beside it first, and one step gives that folder its name.
write_folder <- function(docs, name, articles) {
  dir.create(docs, showWarnings = FALSE)
  ready <- tempfile(".pbn-", docs)
  if (!dir.create(ready, showWarnings = FALSE)) {
    stop("no folder can be created there", call. = FALSE)
  }
  on.exit(unlink(ready, recursive = TRUE))
  for (file in names(articles)) {
    writeLines(articles[[file]], file.path(ready, file), useBytes = TRUE)
  }
  to <- file.path(docs, name)
  # Another R session can have written the same folder in the meantime.
  done <- suppressWarnings(file.rename(ready, to)) || dir.exists(to)
  if (!done) {
    stop("the folder ", name, " cannot be created", call. = FALSE)
  }
  return(invisible(NULL))
}

# The name of the file of `package` that an older pbn wrote directly into docs/, when it is there
# with its first line. Without that line, the file is of a person.
old_doc <- function(package, home) {
  file <- old_docs[[package]]
  path <- file.path(home, docs_folder, file)
  if (!file.exists(path) || dir.exists(path)) {
    return(NULL)
  }
  top <- c(readLines(path, n = 1, warn = FALSE), "")[1]
  start <- paste0(package, " ")
  # The text before and after the version is compared as it is, and not as a pattern.
  version <- substring(
    top,
    nchar(start) + 1,
    nchar(top) - nchar(old_docs_mark)
  )
  if (
    !startsWith(top, start) ||
      !endsWith(top, old_docs_mark) ||
      !is_version(version)
  ) {
    return(NULL)
  }
  return(file)
}

# Says which lines of AGENTS.md of the project name a file of old_docs that is not there while its
# articles are, and gives the lines of the template that take their place. It changes no file.
report_old_names <- function(home) {
  agents <- file.path(home, "AGENTS.md")
  is_gone <- vapply(
    names(old_docs),
    function(package) {
      old <- file.path(home, docs_folder, old_docs[[package]])
      return(!file.exists(old) && length(docs_versions(home, package)) > 0)
    },
    logical(1)
  )
  gone <- old_docs[is_gone]
  if (!file.exists(agents) || length(gone) == 0) {
    return(invisible(NULL))
  }
  # The name alone or in docs/, and not in a folder of docs/ or in a web address.
  pattern <- paste0(
    "(?<![\\w./-])(\\./)?(",
    docs_folder,
    "/)?(",
    paste(gsub(".", "\\.", gone, fixed = TRUE), collapse = "|"),
    ")(?!\\w)"
  )
  at <- grep(pattern, readLines(agents, warn = FALSE), perl = TRUE)
  if (length(at) > 0) {
    template <- readLines(
      system.file("templates", "AGENTS.md", package = "pbn", mustWork = TRUE)
    )
    from <- which(startsWith(template, "Before you change code,"))
    to <- max(which(startsWith(template, "|")))
    message(
      "pbn: AGENTS.md names ",
      paste(gone, collapse = " or "),
      " in line ",
      toString(at),
      ". Each article is now a file of its own in docs/pbn-<version>/ or docs/writeit-<version>/. ",
      "Put these lines in the place of the table and of the paragraph before it:\n\n",
      paste(template[seq(from, to)], collapse = "\n"),
      "\n"
    )
  }
  return(invisible(NULL))
}

# The entries of `entries` that belong to the articles in docs/ of the project in `path`: each
# folder docs/<package>-<version>/ with its files, and the two files of an older pbn.
docs_entries <- function(path, entries) {
  parts <- strsplit(entries, "/", fixed = TRUE)
  folder <- vapply(parts, function(x) return(c(x, "")[2]), character(1))
  own <- startsWith(entries, paste0(docs_folder, "/")) &
    Reduce(`|`, lapply(docs_packages, is_docs_folder, names = folder)) &
    dir.exists(file.path(path, docs_folder, folder))
  old <- entries %in% file.path(docs_folder, old_docs)
  return(entries[own | old])
}
