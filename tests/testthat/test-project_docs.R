# docs/ of a project: the articles of pbn and of writeit, which pbn downloads from their
# websites. The tests use a small website in a folder or on this computer, and never the internet.

# The messages of `code`.
messages_of <- function(code) {
  return(vapply(
    testthat::capture_messages(code),
    trimws,
    character(1),
    USE.NAMES = FALSE
  ))
}

# The files below docs/ of the project in `home`.
docs_files_of <- function(home) {
  return(list.files(file.path(home, "docs"), recursive = TRUE))
}

# Writes the website of `package` with the version `version` into the folder `folder`, as pkgdown
# does it. `articles` holds the lines of each article below its title, named by its path below
# articles/. The links of the pages name the address https://example.org/<package>. Returns the
# address of the folder.
write_site <- function(folder, package, version, articles) {
  html <- paste0(names(articles), ".html")
  write_lines(
    folder,
    "pkgdown.yml",
    c(
      "pkgdown: 2.2.1",
      "pkgdown_sha: ~",
      "articles:",
      paste0("  articles/", names(articles), ": ", html),
      "urls:",
      paste0("  reference: https://example.org/", package, "/reference"),
      paste0("  article: https://example.org/", package, "/articles")
    )
  )
  write_lines(
    folder,
    "news/index.md",
    c(
      "# Changelog",
      "",
      paste("##", package, version),
      "",
      "- A change.",
      "",
      paste("##", package, "0.0.1")
    )
  )
  for (name in names(articles)) {
    write_lines(
      folder,
      paste0("articles/", name, ".md"),
      c(paste("# Title of", name), "", articles[[name]])
    )
  }
  return(paste0("file://", folder))
}

# Forgets what this R session knows about the websites, as a new session does.
new_session <- function() {
  rm(list = ls(site_memory), envir = site_memory)
  return(invisible(NULL))
}

# An empty project in `home`, with the websites of pbn 2.0.0 and writeit 3.0.0, which are the
# installed versions. `sites` is the argument of write_docs().
fixture <- function(
  pbn = list(a = "text a", b = "text b"),
  env = parent.frame()
) {
  root <- normalizePath(
    withr::local_tempdir(.local_envir = env),
    winslash = "/"
  )
  home <- file.path(root, "project")
  dir.create(home)
  sites <- list(
    pbn = write_site(file.path(root, "pbn"), "pbn", "2.0.0", pbn),
    writeit = write_site(
      file.path(root, "writeit"),
      "writeit",
      "3.0.0",
      list(w = "text w")
    )
  )
  local_installed(c(pbn = "2.0.0", writeit = "3.0.0"), env)
  new_session()
  withr::defer(new_session(), envir = env)
  return(list(root = root, home = home, sites = sites))
}

# The versions `versions` are installed. An address outside the test is an error.
local_installed <- function(versions, env = parent.frame()) {
  testthat::local_mocked_bindings(
    installed_package = function(package) {
      return(list(
        version = package_version(versions[[package]]),
        urls = "http://127.0.0.1:1/no-address-of-this-test"
      ))
    },
    .package = "pbn",
    .env = env
  )
}

# The messages of a first run of the fixture. `pbn` and `writeit` stand after the list of files.
first_run <- function(f, pbn = "", writeit = "") {
  return(c(
    paste0(
      "pbn: wrote docs/pbn-2.0.0/ from ",
      f$sites$pbn,
      ": a.md, b.md",
      pbn,
      "."
    ),
    paste0(
      "pbn: wrote docs/writeit-3.0.0/ from ",
      f$sites$writeit,
      ": w.md",
      writeit,
      "."
    )
  ))
}

# The files of a first run of the fixture.
first_files <- c("pbn-2.0.0/a.md", "pbn-2.0.0/b.md", "writeit-3.0.0/w.md")

test_that("a new project gets each article of the two websites, and the second run asks no website", {
  f <- fixture()
  expect_identical(messages_of(write_docs(f$home, f$sites)), first_run(f))
  expect_setequal(docs_files_of(f$home), first_files)
  expect_identical(
    list.files(file.path(f$home, "docs"), all.files = TRUE, no.. = TRUE),
    c("pbn-2.0.0", "writeit-3.0.0")
  )
  expect_identical(
    readLines(file.path(f$home, "docs/pbn-2.0.0/a.md")),
    c("# Title of a", "", "text a")
  )
  # A person changes a file and removes one. In a new session and without the websites, nothing
  # is said and nothing is asked.
  write_lines(f$home, "docs/pbn-2.0.0/a.md", "own text")
  unlink(file.path(f$home, "docs/pbn-2.0.0/b.md"))
  new_session()
  local_mocked_bindings(read_page = function(url, seconds) stop("asked ", url))
  before <- file_states(f$home)
  expect_identical(messages_of(write_docs(f$home, f$sites)), character(0))
  expect_identical(file_states(f$home), before)
})

test_that("a newer installed version brings a new folder, and the older folders of the package go", {
  f <- fixture()
  suppressMessages(write_docs(f$home, f$sites))
  write_lines(f$home, "docs/pbn-1.9.30/old.md", "x")
  new_session()
  # The version has two digits in its last part, so it sorts before 2.0.9 as text.
  write_lines(f$home, "docs/pbn-2.0.9/a.md", "x")
  write_site(
    file.path(f$root, "pbn"),
    "pbn",
    "2.0.10",
    list(a = "new text", "folder/new-article" = "text")
  )
  local_installed(c(pbn = "2.0.10", writeit = "3.0.0"))
  expect_identical(
    messages_of(write_docs(f$home, f$sites)),
    paste0(
      "pbn: wrote docs/pbn-2.0.10/ from ",
      f$sites$pbn,
      ": a.md, new-article.md; removed docs/pbn-1.9.30/ and docs/pbn-2.0.0/ and docs/pbn-2.0.9/."
    )
  )
  expect_setequal(
    docs_files_of(f$home),
    c("pbn-2.0.10/a.md", "pbn-2.0.10/new-article.md", "writeit-3.0.0/w.md")
  )
  expect_identical(
    readLines(file.path(f$home, "docs/pbn-2.0.10/a.md"))[3],
    "new text"
  )
})

test_that("a folder of the installed version or of a newer one means no connection", {
  # Each one alone, and with an older folder beside it.
  for (version in c("2.0.0", "2.0.1", "2.0.0.1", "10.0.0")) {
    f <- fixture()
    write_lines(f$home, paste0("docs/pbn-", version, "/a.md"), "x")
    write_lines(f$home, "docs/pbn-1.0.0/a.md", "x")
    write_lines(f$home, "docs/writeit-3.0.0/w.md", "x")
    local_mocked_bindings(read_page = function(url, seconds) {
      stop("asked ", url)
    })
    before <- file_states(f$home)
    expect_identical(
      messages_of(write_docs(f$home, f$sites)),
      character(0),
      label = version
    )
    expect_identical(file_states(f$home), before, label = version)
  }
})

test_that("a website with another version than the installed one changes no file, and one message says both versions", {
  for (installed in c("1.9.0", "2.0.1")) {
    f <- fixture()
    write_lines(f$home, "docs/pbn-1.0.0/a.md", "x")
    write_lines(f$home, "docs/pbn.md", "pbn 1.0.0: copied by pbn, do not edit.")
    write_lines(f$home, "docs/writeit-3.0.0/w.md", "x")
    local_installed(c(pbn = installed, writeit = "3.0.0"))
    before <- file_states(f$home)
    has <- if (installed == "1.9.0") "has" else "still has"
    end <- if (installed == "1.9.0") {
      "Update pbn."
    } else {
      "The next R session tries again."
    }
    expect_identical(
      messages_of(write_docs(f$home, f$sites)),
      paste0(
        "pbn: ",
        f$sites$pbn,
        " ",
        has,
        " the articles of pbn 2.0.0, and ",
        installed,
        " is installed here, so docs/ stays as it is. ",
        end
      ),
      label = installed
    )
    expect_identical(file_states(f$home), before, label = installed)
    # The same session does not ask again.
    expect_identical(
      messages_of(write_docs(f$home, f$sites)),
      character(0),
      label = installed
    )
  }
})

test_that("a website that misses a file, or gives an empty file or an HTML page, changes no file of its package", {
  broken <- list(
    "a missing article" = function(site) {
      unlink(file.path(site, "articles/b.md"))
    },
    "an empty article" = function(site) {
      write_lines(site, "articles/b.md", c("", " "))
    },
    "an HTML page" = function(site) {
      write_lines(site, "articles/b.md", c("<!DOCTYPE html>", "<html>", "# x"))
    },
    "no news" = function(site) {
      unlink(file.path(site, "news"), recursive = TRUE)
    },
    "news whose first heading has no version" = function(site) {
      write_lines(
        site,
        "news/index.md",
        c("# Changelog", "", "## pbn (development version)", "", "## pbn 2.0.0")
      )
    },
    "news whose first heading has another name" = function(site) {
      write_lines(site, "news/index.md", c("## Changes", "## pbn 2.0.0"))
    },
    "news whose first heading has more than a version" = function(site) {
      write_lines(site, "news/index.md", c("## pbn 2.0.0 beta", "## pbn 2.0.0"))
    },
    "news whose first heading is indented" = function(site) {
      write_lines(site, "news/index.md", c("  ## Changes", "", "## pbn 2.0.0"))
    },
    "news whose first heading is empty" = function(site) {
      write_lines(site, "news/index.md", c("##", "", "## pbn 2.0.0"))
    },
    "news whose first heading has a tab" = function(site) {
      write_lines(site, "news/index.md", c("##\tChanges", "", "## pbn 2.0.0"))
    },
    "news whose first heading stands above dashes" = function(site) {
      write_lines(
        site,
        "news/index.md",
        c("# Changelog", "", "Changes", "  ---", "", "## pbn 2.0.0")
      )
    },
    "news with the version in a code block" = function(site) {
      write_lines(site, "news/index.md", c("~~~", "## pbn 2.0.0", "~~~"))
    },
    "news with a space after the version" = function(site) {
      write_lines(site, "news/index.md", "## pbn 2.0.0 ")
    },
    "a pkgdown.yml without articles" = function(site) {
      write_lines(site, "pkgdown.yml", "pkgdown: 2.2.1")
    },
    "a pkgdown.yml that is no YAML" = function(site) {
      write_lines(site, "pkgdown.yml", "articles: [")
    },
    "an empty pkgdown.yml" = function(site) {
      write_lines(site, "pkgdown.yml", "")
    },
    "an article without a value" = function(site) {
      write_lines(site, "pkgdown.yml", c("articles:", "  a: a.html", "  b:"))
    },
    "an article with two values" = function(site) {
      write_lines(
        site,
        "pkgdown.yml",
        c("articles:", "  a: a.html", "  b: [b.html, b.html]")
      )
    },
    "an article with a number" = function(site) {
      write_lines(site, "pkgdown.yml", c("articles:", "  a: a.html", "  b: 1"))
    },
    "an article whose entry is a path out of the folder" = function(site) {
      write_lines(site, "pkgdown.yml", c("articles:", "  ../b: b.html"))
    },
    "an article that is there twice" = function(site) {
      write_lines(
        site,
        "pkgdown.yml",
        c("articles:", "  a: a.html", "  b: b.html", "  b: b.html")
      )
    },
    "two articles with one file name" = function(site) {
      write_lines(site, "articles/x/a.md", "# x")
      write_lines(
        site,
        "pkgdown.yml",
        c("articles:", "  a: a.html", "  x/a: x/a.html")
      )
    },
    "two articles whose names differ in a capital letter" = function(site) {
      write_lines(site, "articles/x/A.md", "# x")
      write_lines(
        site,
        "pkgdown.yml",
        c("articles:", "  a: a.html", "  x/A: x/A.html")
      )
    },
    "news without a version" = function(site) {
      write_lines(site, "news/index.md", "# Changelog")
    },
    "no pkgdown.yml" = function(site) unlink(file.path(site, "pkgdown.yml")),
    "a path out of the folder" = function(site) {
      write_lines(dirname(site), "a.md", "# This file is there")
      write_lines(site, "pkgdown.yml", c("articles:", "  a: ../../a.html"))
    }
  )
  for (name in names(broken)) {
    f <- fixture()
    broken[[name]](file.path(f$root, "pbn"))
    write_lines(f$home, "docs/pbn-1.0.0/a.md", "old text")
    said <- messages_of(write_docs(f$home, f$sites))
    expect_length(said, 2)
    expect_match(
      said[1],
      "^pbn: could not download the articles of pbn, so docs/ stays as it is[.] ",
      label = name
    )
    # writeit has its own website, which answers.
    expect_identical(said[2], first_run(f)[2], label = name)
    expect_identical(
      list.files(
        file.path(f$home, "docs"),
        recursive = TRUE,
        all.files = TRUE,
        include.dirs = TRUE
      ),
      c("pbn-1.0.0", "pbn-1.0.0/a.md", "writeit-3.0.0", "writeit-3.0.0/w.md"),
      label = name
    )
    expect_identical(
      messages_of(write_docs(f$home, f$sites)),
      character(0),
      label = name
    )
  }
})

test_that("the first failed connection ends it for both packages in this session, with one message and the time limit back", {
  f <- fixture()
  f$sites$pbn <- "http://127.0.0.1:1/pbn"
  withr::local_options(timeout = 77)
  said <- messages_of(write_docs(f$home, f$sites))
  expect_length(said, 1)
  expect_match(
    said,
    paste(
      "pbn: could not download the articles of pbn, so docs/ stays as it is.",
      "The next R session tries again. http://127.0.0.1:1/pbn/pkgdown.yml: "
    ),
    fixed = TRUE
  )
  expect_identical(getOption("timeout"), 77)
  expect_identical(docs_files_of(f$home), character(0))
  # No second try, also with a website that is there now.
  f$sites$pbn <- paste0("file://", f$root, "/pbn")
  expect_identical(messages_of(write_docs(f$home, f$sites)), character(0))
  new_session()
  expect_identical(messages_of(write_docs(f$home, f$sites)), first_run(f))
})

# A server on this computer in a new R session. It answers each request with the status line
# `status` and a page of 1000 bytes, of which it sends one byte in each 0.2 seconds for `seconds`,
# and with 0 seconds an empty page. Returns its address.
local_server <- function(status, seconds, env = parent.frame()) {
  process <- callr::r_bg(
    function(status, seconds) {
      # The first free port, so that two tests at the same time have two ports.
      port <- 20000 + Sys.getpid() %% 20000
      repeat {
        server <- tryCatch(
          suppressWarnings(serverSocket(port)),
          error = function(e) return(NULL)
        )
        if (!is.null(server)) {
          break
        }
        port <- port + 1
      }
      cat(port, "\n")
      size <- if (seconds == 0) 0 else 1000
      head <- paste0("HTTP/1.1 ", status, "\r\nContent-Length: ", size)
      repeat {
        con <- socketAccept(server, blocking = TRUE, open = "r+b", timeout = 60)
        try({
          readLines(con, 1)
          writeBin(
            charToRaw(paste0(head, "\r\nConnection: close\r\n\r\n")),
            con
          )
          for (i in seq_len(seconds * 5)) {
            writeBin(charToRaw("x"), con)
            flush(con)
            Sys.sleep(0.2)
          }
        })
        close(con)
      }
    },
    list(status = status, seconds = seconds),
    stdout = "|"
  )
  withr::defer(process$kill(), envir = env)
  # The process can have written a part of the line only, so wait for the whole one.
  port <- character(0)
  end <- Sys.time() + 60
  while (length(port) == 0 && process$is_alive() && Sys.time() < end) {
    process$poll_io(1000)
    port <- process$read_output_lines()
  }
  stopifnot(length(port) == 1)
  return(paste0("http://127.0.0.1:", trimws(port)))
}

test_that("a slow server ends at the time limit, also when it sends a byte now and then", {
  skip_if_not(exists("serverSocket", baseenv()), "this R has no serverSocket()")
  f <- fixture()
  f$sites$pbn <- local_server("200 OK", 20)
  took <- system.time(
    said <- messages_of(write_docs(f$home, f$sites, seconds = 1))
  )
  expect_length(said, 1)
  expect_match(said, "^pbn: could not download the articles of pbn, so docs/ ")
  expect_gte(took[["elapsed"]], 0.9)
  expect_lt(took[["elapsed"]], 8)
  expect_identical(docs_files_of(f$home), character(0))
})

test_that("the time limit is 10 seconds for a file", {
  expect_identical(formals(write_docs)$seconds, 10)
})

test_that("the website is the first address of the package with a pkgdown.yml, also when a later one has one too", {
  skip_if_not(exists("serverSocket", baseenv()), "this R has no serverSocket()")
  f <- fixture()
  dir.create(file.path(f$root, "repository"))
  # Without that page, in a folder and as the answer 404 of a server.
  before <- c(
    paste0("file://", f$root, "/repository"),
    local_server("404 Not Found", 0)
  )
  # A later website of the same package and version, with other articles.
  later <- write_site(
    file.path(f$root, "later"),
    "pbn",
    "2.0.0",
    list(later1 = "text", later2 = "text")
  )
  site <- f$sites$pbn
  f$sites$pbn <- c(before, paste0(site, "/"), later)
  said <- messages_of(write_docs(f$home, f$sites))
  expect_setequal(docs_files_of(f$home), first_files)
  f$sites$pbn <- site
  expect_identical(said, first_run(f))
})

test_that("a fault in the first pkgdown.yml ends it, and no later address is tried", {
  skip_if_not(exists("serverSocket", baseenv()), "this R has no serverSocket()")
  files <- list(
    "no articles" = "pkgdown: 2.2.1",
    "no YAML" = "articles: [",
    "an empty file" = "",
    "a key twice" = c("articles:", "  a: a.html", "  a: a.html"),
    "an article without a value" = c("articles:", "  a:")
  )
  sites <- lapply(files, function(lines) {
    folder <- withr::local_tempdir(.local_envir = parent.frame(2))
    write_lines(folder, "pkgdown.yml", lines)
    write_lines(folder, "news/index.md", "## pbn 2.0.0")
    return(paste0("file://", folder))
  })
  sites[["another status than 404"]] <- local_server(
    "500 Internal Server Error",
    0
  )
  for (name in names(sites)) {
    f <- fixture()
    f$sites$pbn <- c(sites[[name]], f$sites$pbn)
    said <- messages_of(write_docs(f$home, f$sites))
    expect_match(
      said[1],
      "^pbn: could not download the articles of pbn, so docs/ stays as it is[.] ",
      label = name
    )
    expect_identical(docs_files_of(f$home), "writeit-3.0.0/w.md", label = name)
  }
})

test_that("the addresses and the version come from the DESCRIPTION of the installed package", {
  for (package in c("pbn", "writeit")) {
    found <- installed_package(package)
    expect_identical(found$version, utils::packageVersion(package))
    expect_identical(
      found$urls,
      paste0(
        c("https://www.rwhite.no/", "https://github.com/raubreywhite/"),
        package,
        c("/", "")
      )
    )
  }
})

test_that("a link between two articles names the file beside it with its heading, and every other link and each code block stays", {
  site <- "https://example.org/pbn/"
  f <- fixture(list(
    a = c(
      paste0(
        "[one](",
        site,
        "articles/b.md), [two](",
        site,
        "articles/folder/c.html#part)."
      ),
      paste0(
        "[f](",
        site,
        "reference/f.md), [b2](",
        site,
        "articles/b2.html),"
      ),
      "[w](https://example.org/writeit/articles/b.md) and [here](#part).",
      "",
      "```` markdown",
      "```",
      paste0("[one](", site, "articles/b.md)"),
      "```",
      "````",
      "",
      paste0("[three](", site, "articles/b.html)")
    ),
    b = "text b",
    "folder/c" = "text c"
  ))
  suppressMessages(write_docs(f$home, f$sites))
  expect_identical(
    readLines(file.path(f$home, "docs/pbn-2.0.0/a.md"))[-(1:2)],
    c(
      "[one](b.md), [two](c.md#part).",
      paste0(
        "[f](",
        site,
        "reference/f.md), [b2](",
        site,
        "articles/b2.html),"
      ),
      "[w](https://example.org/writeit/articles/b.md) and [here](#part).",
      "",
      "```` markdown",
      "```",
      paste0("[one](", site, "articles/b.md)"),
      "```",
      "````",
      "",
      "[three](b.md)"
    )
  )
})

test_that("each other file and folder in docs/ stays, also one whose name only looks like a folder of pbn", {
  f <- fixture()
  others <- c(
    "docs/pbn/a.md",
    "docs/writeit-notes/a.md",
    "docs/pbn-1/a.md",
    "docs/pbn-1.0.0-old/a.md",
    "docs/my-pbn-1.0.0/a.md",
    "docs/pbn-1.0.x/a.md",
    "docs/plnr-1.0.0/a.md",
    "docs/pbn-1.0.0.md",
    "docs/other.md"
  )
  for (file in others) {
    write_lines(f$home, file, "own text")
  }
  # A file, and not a folder, with the name of an older and of a newer version.
  write_lines(f$home, "docs/pbn-1.0.0", "own text")
  write_lines(f$home, "docs/pbn-9.0.0", "own text")
  said <- messages_of(write_docs(f$home, f$sites))
  expect_setequal(
    paste0("docs/", docs_files_of(f$home)),
    c(others, "docs/pbn-1.0.0", "docs/pbn-9.0.0", paste0("docs/", first_files))
  )
  expect_identical(said, first_run(f))
})

old_files <- c(pbn = "docs/pbn.md", writeit = "docs/writing-a-manuscript.md")

test_that("a download removes the file of an older pbn when it has the version line, and leaves it without that line", {
  mark <- paste(names(old_files), "1.0.0: copied by pbn, do not edit.")
  names(mark) <- names(old_files)
  f <- fixture()
  for (package in names(old_files)) {
    write_lines(f$home, old_files[[package]], c(mark[[package]], "", "x"))
  }
  # Without a download, both stay.
  gone <- list(
    pbn = "http://127.0.0.1:1/pbn",
    writeit = "http://127.0.0.1:1/writeit"
  )
  suppressMessages(write_docs(f$home, gone))
  expect_true(all(file.exists(file.path(f$home, old_files))))
  new_session()
  expect_identical(
    messages_of(write_docs(f$home, f$sites)),
    first_run(
      f,
      "; removed docs/pbn.md",
      "; removed docs/writing-a-manuscript.md"
    )
  )
  expect_setequal(docs_files_of(f$home), first_files)
  # Without the line, with the line of the other package, and with a changed line.
  tops <- list(
    c(pbn = "# Mine", writeit = "# Mine"),
    c(pbn = mark[["writeit"]], writeit = mark[["pbn"]]),
    paste(mark, "I did."),
    sub(".$", "!", mark),
    sub(".$", "", mark),
    sub("copied by", "copied  by", mark),
    sub("1.0.0", "1.0.x", mark, fixed = TRUE),
    paste0(" ", mark)
  )
  for (top in tops) {
    names(top) <- names(old_files)
    f <- fixture()
    for (package in names(old_files)) {
      write_lines(f$home, old_files[[package]], c(top[[package]], "own text"))
    }
    expect_identical(
      messages_of(write_docs(f$home, f$sites)),
      first_run(f),
      label = top[[1]]
    )
    for (package in names(old_files)) {
      expect_identical(
        readLines(file.path(f$home, old_files[[package]])),
        c(top[[package]], "own text")
      )
    }
  }
})

test_that("while AGENTS.md names a file of an older pbn that is gone, one message gives the new lines of the template, and pbn does not change AGENTS.md", {
  f <- fixture()
  template <- readLines(system.file("templates/AGENTS.md", package = "pbn"))
  table <- which(startsWith(template, "|"))
  new <- template[seq(5, max(table))]
  expect_match(
    new[1],
    "in the newest `docs/pbn-*/` or `docs/writeit-*/`.",
    fixed = TRUE
  )
  old <- c(
    "# AGENTS.md",
    "",
    "Website: https://www.rwhite.no/pbn/articles/pbn.md.",
    "| Data | `pbn.md`: \"The data steps\" |",
    "| Text | `writing-a-manuscript.md`: \"The fixed rules\" |",
    "See docs/pbn.md."
  )
  write_lines(f$home, "AGENTS.md", old)
  # Without the new folders, there is nothing to name.
  local({
    local_installed(c(pbn = "9.0.0", writeit = "9.0.0"))
    said <- messages_of(write_docs(f$home, f$sites))
    expect_false(any(grepl("AGENTS.md", said, fixed = TRUE)))
  })
  new_session()
  suppressMessages(write_docs(f$home, f$sites))
  # The message comes again until a person changes the file.
  for (k in 1:2) {
    said <- messages_of(write_docs(f$home, f$sites))
    expect_length(said, 1)
    expect_match(
      said,
      "AGENTS.md names pbn.md or writing-a-manuscript.md in line 4, 5, 6.",
      fixed = TRUE
    )
    expect_match(said, paste(new, collapse = "\n"), fixed = TRUE)
    expect_identical(readLines(file.path(f$home, "AGENTS.md")), old)
  }
  # One name alone is enough.
  for (line in old[4:6]) {
    write_lines(f$home, "AGENTS.md", c("# AGENTS.md", line))
    said <- messages_of(write_docs(f$home, f$sites))
    expect_match(said, " in line 2. ", fixed = TRUE, label = line)
  }
  # The new lines, a web address and an absent file give no message.
  write_lines(f$home, "AGENTS.md", c(old[1:3], new))
  expect_identical(messages_of(write_docs(f$home, f$sites)), character(0))
  unlink(file.path(f$home, "AGENTS.md"))
  expect_identical(messages_of(write_docs(f$home, f$sites)), character(0))
  # A file of a person with the old name is there, so AGENTS.md is right.
  write_lines(f$home, "AGENTS.md", old[c(1, 4)])
  write_lines(f$home, "docs/pbn.md", c("# Mine", "own text"))
  expect_identical(messages_of(write_docs(f$home, f$sites)), character(0))
})

test_that("a folder that pbn cannot write gives one message for its package and no stop", {
  f <- fixture()
  write_lines(f$home, "docs", "a file")
  said <- messages_of(expect_no_error(write_docs(f$home, f$sites)))
  expect_identical(
    said,
    paste0(
      "pbn could not write the articles of ",
      c("pbn", "writeit"),
      " into docs/: no folder can be created there"
    )
  )
  # A file has the name of the folder: no hidden folder stays.
  f <- fixture()
  write_lines(f$home, "docs/pbn-2.0.0", "a file")
  said <- messages_of(expect_no_error(write_docs(f$home, f$sites)))
  expect_identical(
    said,
    c(
      "pbn could not write the articles of pbn into docs/: the folder pbn-2.0.0 cannot be created",
      first_run(f)[2]
    )
  )
  expect_identical(
    list.files(file.path(f$home, "docs"), all.files = TRUE, no.. = TRUE),
    c("pbn-2.0.0", "writeit-3.0.0")
  )
})

test_that("rules(), check_all() and initialize_project() bring docs/ up to the installed versions, and a project in the temporary folder asks no website", {
  f <- fixture()
  p <- local_project()
  calls <- list(
    rules = function() utils::capture.output(rules(p$home)),
    check_all = function() project_findings(p$home),
    initialize_project = function() {
      local_clean_state()
      env <- new.env(parent = globalenv())
      initialize_project("v001", p$home, p$data_default, env = env)
    }
  )
  # A connection would give the message of a failure.
  for (name in names(calls)) {
    expect_length(grep("docs", messages_of(calls[[name]]())), 0)
  }
  expect_false(dir.exists(file.path(p$home, "docs")))
  # A project elsewhere.
  versions <- c(pbn = "2.0.0", writeit = "3.0.0")
  local_mocked_bindings(
    is_temporary = function(home) return(FALSE),
    installed_package = function(package) {
      return(list(
        version = package_version(versions[[package]]),
        urls = f$sites[[package]]
      ))
    }
  )
  for (name in names(calls)) {
    unlink(file.path(p$home, "docs"), recursive = TRUE)
    said <- grep("docs", messages_of(calls[[name]]()), value = TRUE)
    expect_identical(said, first_run(f), label = name)
    expect_setequal(docs_files_of(p$home), first_files)
    expect_length(grep("docs", messages_of(calls[[name]]())), 0)
  }
})

test_that("a project beside the temporary folder gets its articles, and only one below that folder gets none", {
  f <- fixture()
  local_mocked_bindings(
    temporary_folder = function() return(file.path(f$root, "tmp")),
    installed_package = function(package) {
      versions <- c(pbn = "2.0.0", writeit = "3.0.0")
      return(list(
        version = package_version(versions[[package]]),
        urls = f$sites[[package]]
      ))
    }
  )
  for (project in c("tmp/Rtmp1/study", "tmp/study")) {
    dir.create(file.path(f$root, project), recursive = TRUE)
    said <- messages_of(write_docs(file.path(f$root, project)))
    expect_identical(said, character(0), label = project)
    expect_identical(docs_files_of(file.path(f$root, project)), character(0))
  }
  for (project in c("study", "tmp-2", "tmpstudy", "other/tmp/study")) {
    dir.create(file.path(f$root, project), recursive = TRUE)
    said <- messages_of(write_docs(file.path(f$root, project)))
    expect_identical(said, first_run(f), label = project)
    expect_setequal(docs_files_of(file.path(f$root, project)), first_files)
  }
})

test_that("in an R session with another temporary folder, only a project below that folder is temporary", {
  root <- withr::local_tempdir()
  projects <- c(
    "tmp/Rtmp1/study" = TRUE,
    "tmp/study" = TRUE,
    "study" = FALSE,
    "tmp-2" = FALSE,
    "other/tmp/study" = FALSE
  )
  for (project in names(projects)) {
    dir.create(file.path(root, project), recursive = TRUE)
  }
  # The two functions as they are, without a mock and without the installed pbn.
  code <- new.env(parent = baseenv())
  for (name in c("is_temporary", "temporary_folder")) {
    fn <- get(name, asNamespace("pbn"))
    environment(fn) <- code
    assign(name, fn, envir = code)
  }
  found <- callr::r(
    function(code, homes) return(vapply(homes, code$is_temporary, logical(1))),
    list(code = code, homes = file.path(root, names(projects))),
    env = c(callr::rcmd_safe_env(), TMPDIR = file.path(root, "tmp"))
  )
  expect_identical(unname(found), unname(projects))
})

test_that("only a folder below the temporary folder of this computer is temporary", {
  top <- dirname(tempdir())
  home <- withr::local_tempdir()
  expect_true(is_temporary(home))
  expect_true(is_temporary(tempdir()))
  expect_false(is_temporary(R.home()))
  expect_false(is_temporary(dirname(normalizePath(top))))
})

test_that("no rule and no stamp reads the folders of the articles in docs/, with and without git, and git tracks them", {
  f <- fixture()
  p <- local_project()
  before <- source_md5(p$home, "v001")
  suppressMessages(write_docs(p$home, f$sites))
  # The stamp of the results does not cover the folder.
  expect_identical(source_md5(p$home, "v001"), before)
  # The folder of a newer pbn of a coworker, and a file of a person with an old name.
  write_lines(p$home, "docs/pbn-9.1.1/New.md", "x")
  write_lines(p$home, "docs/pbn.md", "# Mine")
  expect_identical(open_findings(project_findings(p$home)), character(0))
  docs_scope <- function(home) {
    return(grep("^docs", pbn_scope(home)$entries, value = TRUE))
  }
  expect_identical(docs_scope(p$home), "docs")
  # Another file in docs/ is a file of the project.
  for (file in c(
    "docs/Notes.txt",
    "docs/pbn/Notes.md",
    "docs/writeit-notes/Notes.md"
  )) {
    write_lines(p$home, file, "x")
    open <- open_findings(project_findings(p$home))
    expect_match(open, file, fixed = TRUE)
    expect_false(any(grepl("unknown_path", open)))
    unlink(file.path(p$home, file))
  }
  skip_if_not(nzchar(Sys.which("git")), "git is not installed")
  home <- withr::local_tempdir()
  suppressMessages(create_project(home))
  git_in(home, "init", "-q")
  suppressMessages(write_docs(home, f$sites))
  git_in(home, "add", "-A")
  expect_setequal(
    grep("^docs/", git_in(home, "ls-files"), value = TRUE),
    paste0("docs/", first_files)
  )
  expect_identical(docs_scope(home), "docs")
  expect_false(any(grepl("docs/", open_findings(project_findings(home)))))
})

test_that("a new folder in docs/ keeps each result current", {
  f <- fixture()
  p <- local_project()
  save_run(p)
  results <- function() {
    return(tools::md5sum(list.files(
      file.path(p$home, "results"),
      recursive = TRUE,
      full.names = TRUE
    )))
  }
  before <- results()
  findings <- project_findings(p$home)
  suppressMessages(write_docs(p$home, f$sites))
  expect_identical(project_findings(p$home), findings)
  expect_identical(results(), before)
})

test_that("the file of to_one_file() asks no website and writes no docs on the server", {
  p <- local_project()
  init_server(p)
  utils::capture.output(file <- to_one_file())
  is_init <- function(e) {
    return(identical(e[[1]], quote(pbn::initialize_project)))
  }
  call <- Filter(is_init, as.list(parse(file)))[[1]]
  server <- file.path(p$root, "server")
  dir.create(server)
  local_clean_state()
  local_mocked_bindings(
    write_docs = function(home, ...) stop("the server asks a website")
  )
  env <- new.env(parent = globalenv())
  suppressMessages(initialize_project(
    "v001",
    server,
    p$data_default,
    env = env,
    generated = eval(call$generated)
  ))
  expect_identical(list.files(server), character(0))
  # Nor does the last step of the run check the project there.
  expect_silent(check_after_run())
})

test_that("a worker of run_plan() makes no connection", {
  skip_if_pbn_not_installed()
  skip_if_not_installed("doFuture")
  p <- local_project()
  sourced <- init(p)
  plan <- build_plan(sourced, scenarios(sourced$CFG))
  log <- withr::local_tempdir()
  # In the worker, before anything of pbn runs there: a function that writes its address into a
  # file of its own process in `log` and stops takes the place of the connection, and no project
  # counts as temporary.
  stand_in <- function(log) {
    put <- function(package, name, value) {
      ns <- loadNamespace(package)
      unlockBinding(name, ns)
      assign(name, value, envir = ns)
      return(lockBinding(name, ns))
    }
    put("utils", "download.file", function(url, ...) {
      cat(url, "\n", file = file.path(log, Sys.getpid()), append = TRUE)
      stop("a worker makes a connection")
    })
    put("pbn", "is_temporary", function(home) return(FALSE))
    return(Sys.getpid())
  }
  # The proof that the function is in place: write_docs() in the worker meets it.
  control <- function(home) {
    ns <- loadNamespace("pbn")
    suppressMessages(ns$write_docs(home))
    rm(list = ls(ns$site_memory), envir = ns$site_memory)
    return(NULL)
  }
  environment(stand_in) <- globalenv()
  environment(control) <- globalenv()
  # The addresses in the files of all processes.
  asked_in <- function(log) {
    files <- list.files(log, full.names = TRUE)
    return(trimws(as.character(unlist(lapply(files, readLines)))))
  }
  seen <- new.env()
  real_prepare <- prepare_workers
  local_mocked_bindings(prepare_workers = function(cl) {
    seen$workers <- unlist(parallel::clusterCall(cl, stand_in, log))
    parallel::clusterCall(cl, control, p$home)
    seen$control <- asked_in(log)
    unlink(list.files(log, full.names = TRUE))
    return(real_prepare(cl))
  })
  out <- run_plan(plan, workers = 2)
  expect_length(out, length(plan$analyses))
  expect_length(setdiff(seen$workers, Sys.getpid()), 2)
  expect_identical(
    seen$control,
    rep("https://www.rwhite.no/pbn/pkgdown.yml", 2)
  )
  expect_identical(asked_in(log), character(0))
})
