# The articles of pbn in vignettes/, and the two tables that send a reader to them.

# The lines of the article `name` of pbn. Those of vignettes/articles/ are in the repository only.
source_lines <- function(name) {
  if (name %in% names(manual_articles)) {
    return(article_lines(name))
  }
  file <- test_path("../../vignettes/articles", paste0(name, ".Rmd"))
  return(readLines(file, encoding = "UTF-8"))
}

# The headings of the article `name` below its title, and the ids that the website gives them.
article_headings <- function(name) {
  lines <- source_lines(name)
  inside <- cumsum(startsWith(lines, "```")) %% 2 == 1
  return(sub("^#+ ", "", grep("^##+ ", lines[!inside], value = TRUE)))
}

heading_ids <- function(headings) {
  return(gsub(" ", "-", gsub("[^a-z0-9 _.-]", "", tolower(headings))))
}

test_that("pbn has the eight articles, no other, and ships none of them as a file", {
  skip_if_not(in_repository(), "not in the repository")
  expect_setequal(
    list.files(test_path("../../vignettes"), "[.](Rmd|qmd)$", recursive = TRUE),
    c(
      paste0(names(manual_articles), ".Rmd"),
      paste0("articles/", other_articles, ".Rmd")
    )
  )
  expect_false(dir.exists(test_path("../../inst/docs")))
})

test_that("each article but the first opens with one paragraph on its reader and the state of the project", {
  for (name in names(manual_articles)[-1]) {
    lead <- article_parts(name)$lead
    fence <- cumsum(startsWith(lead, "```"))
    lead <- lead[nzchar(lead) & fence == 2 & !startsWith(lead, "```")]
    expect_length(lead, 1)
    expect_match(lead, "^This article is for the person who ", info = name)
    expect_match(lead, "[Get started with pbn](pbn.html)", fixed = TRUE)
  }
})

test_that("each link between two articles names an article and a heading that are there", {
  skip_if_not(in_repository(), "not in the repository")
  all <- c(names(manual_articles), other_articles)
  places <- unlist(lapply(all, function(name) {
    page <- paste0(name, ".html")
    return(c(page, paste0(page, "#", heading_ids(article_headings(name)))))
  }))
  found <- unlist(lapply(all, function(name) {
    lines <- source_lines(name)
    links <- regmatches(
      lines,
      gregexpr("(?<=\\]\\()[^)]+(?=\\))", lines, perl = TRUE)
    )
    links <- unlist(links)
    links <- links[!startsWith(links, "https://")]
    here <- startsWith(links, "#")
    links[here] <- paste0(name, ".html", links[here])
    return(links)
  }))
  expect_gt(length(found), 40)
  expect_identical(setdiff(found, places), character(0))
})

# Each task with its sections, written by hand: as `<file>: <section>`. The first seven tasks
# are those of the table of pbn 2027.1.15, and keep each section that they had.
expected_tasks <- list(
  "Start a project or a version" = c(
    "pbn: Creating a project",
    "change-verify-freeze: Freezing a version",
    "change-verify-freeze: Starting a new version"
  ),
  "Change the data or a fake scenario" = c(
    "pbn: The data steps",
    "check-on-fake-data: The checks of the fake scenarios",
    "check-on-fake-data: Traps in simulated data"
  ),
  "Change an analysis or an assertion" = c(
    "pbn: The analyses and the controls",
    "check-on-fake-data: The checks"
  ),
  "Change a figure or a table" = c(
    "manuscripts: The figures and the tables",
    "manuscripts: The output"
  ),
  "Correct a finding of `check_all()`" = "change-verify-freeze: Checking the project",
  "Write or build a draft" = "manuscripts: Manuscripts",
  "Run the real data on a server" = "air-gapped-server: Running on an air-gapped server",
  "Read what a run did" = "check-on-fake-data: The run log",
  "Choose the style of a descriptive table" = "table1: The installed styles",
  "Give the work to an AI agent" = "agents: What the checks do not catch",
  "Choose between pbn, writeit, checkit and swereg" = "stack: Where to start"
)

# The same for AGENTS.md. The first six are those of the template of pbn 2027.1.15.
expected_agent_tasks <- list(
  "Data, fake scenarios" = c(
    "pbn-*/pbn: The data steps",
    "pbn-*/check-on-fake-data: Traps in simulated data"
  ),
  "Analyses, assertions" = c(
    "pbn-*/pbn: The analyses and the controls",
    "pbn-*/check-on-fake-data: The checks"
  ),
  "Figures, tables" = c(
    "pbn-*/manuscripts: The figures and the tables",
    "writeit-*/methods-results-and-displays: Displays"
  ),
  "Text" = c(
    "writeit-*/writing-a-manuscript: The fixed rules",
    "writeit-*/prose-patterns: Prose patterns"
  ),
  "Drafts" = c(
    "pbn-*/manuscripts: Manuscripts",
    "writeit-*/build-and-check-a-draft: Check the draft"
  ),
  "Server run" = "pbn-*/air-gapped-server: Running on an air-gapped server"
)

# The names in quotation marks in `x`.
quoted <- function(x) {
  return(gsub("\"", "", regmatches(x, gregexpr("\"[^\"]+\"", x))[[1]]))
}

test_that("the table of tasks of the first article gives each task its articles and sections, and names each article", {
  lines <- source_lines("pbn")
  at <- which(lines == "| For this task | Read this article | Section |")
  expect_length(at, 1)
  rows <- lines[seq(at + 2, length(lines))]
  rows <- rows[seq_len(which(!startsWith(rows, "|"))[1] - 1)]
  cells <- strsplit(rows, " *[|] *")
  expect_identical(lengths(cells), rep(4L, length(rows)))
  link <- vapply(cells, `[`, character(1), 3)
  expect_match(link, "^\\[[^]]+\\]\\([a-z0-9-]+[.]html\\)$")
  name <- sub("^.*\\(([a-z0-9-]+)[.]html\\)$", "\\1", link)
  found <- Map(
    function(cell, name) return(paste0(name, ": ", quoted(cell[4]))),
    cells,
    name
  )
  task <- vapply(cells, `[`, character(1), 2)
  found <- lapply(
    split(found, factor(task, unique(task))),
    unlist,
    use.names = FALSE
  )
  expect_mapequal(found, expected_tasks)
  expect_setequal(name, c(names(manual_articles), other_articles))
  # The text of each link is the title of its article.
  skip_if_not(in_repository(), "not in the repository")
  for (i in seq_along(name)) {
    title <- grep("^title:", source_lines(name[i]), value = TRUE)[1]
    expect_identical(
      sub("^\\[([^]]+)\\].*$", "\\1", link[i]),
      gsub("^title: \"|\"$", "", title)
    )
  }
  for (place in unlist(expected_tasks)) {
    part <- strsplit(place, ": ", fixed = TRUE)[[1]]
    expect_true(part[2] %in% article_headings(part[1]), label = place)
  }
})

test_that("the table of tasks of AGENTS.md gives each task its files and sections of docs/, in at most 8 lines", {
  template <- readLines(system.file("templates/AGENTS.md", package = "pbn"))
  rows <- template[startsWith(template, "|")]
  expect_identical(rows[1], "| Task | Section |")
  expect_lte(length(rows), 8)
  cells <- strsplit(rows[-(1:2)], " *[|] *")
  found <- lapply(cells, function(cell) {
    parts <- strsplit(cell[3], "(?<=\")[.] (?=`)", perl = TRUE)[[1]]
    return(unlist(lapply(parts, function(part) {
      expect_match(part, "^`(pbn|writeit)-[*]/[a-z0-9-]+[.]md`: \"")
      return(paste0(sub("^`(.*)[.]md`.*$", "\\1", part), ": ", quoted(part)))
    })))
  })
  names(found) <- vapply(cells, `[`, character(1), 2)
  expect_mapequal(found, expected_agent_tasks)
  # The headings of the articles of writeit are on its website only.
  places <- unlist(expected_agent_tasks)
  for (place in places[startsWith(places, "pbn-*/")]) {
    part <- strsplit(sub("^pbn-[*]/", "", place), ": ", fixed = TRUE)[[1]]
    expect_true(part[2] %in% article_headings(part[1]), label = place)
  }
})
