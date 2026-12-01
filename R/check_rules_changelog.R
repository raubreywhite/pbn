# The rules of check_project() that keep the explanations of a project in
# README.md and CHANGELOG.md: readme_and_changelog, changelog_with_code and
# comment_share. The set house_2026_11_19 brought them.

# The versions of the project in `path`: each vNN of a vNN_run.R or a
# vNN_functions/ at the top level, sorted.
project_versions <- function(path) {
  versions <- unique(substr(
    c(run_scripts(path), functions_folders(path)),
    1,
    3
  ))
  return(sort(versions, method = "radix"))
}

# The newest version of project_versions(), or character(0) when the project
# has no version.
newest_version <- function(path) {
  return(utils::tail(project_versions(path), 1))
}

# The versions that need a section "## vNN" in CHANGELOG.md under the set
# `set`: those of project_versions(). From the set house_2026_11_20, the
# versions of manuscript/manual/vNN_<INITIALS>.docx too.
changelog_versions <- function(path, set) {
  versions <- project_versions(path)
  if (set_is_from(set, "house_2026_11_20")) {
    versions <- c(versions, manual_versions(path))
  }
  return(sort(unique(versions), method = "radix"))
}

# The rule readme_and_changelog: README.md and CHANGELOG.md are at the top
# level, and CHANGELOG.md has a line "## vNN" for each version of
# changelog_versions(). From the set house_2026_12_02 of `set`, the section
# "## vNN" also names each manual file of vNN, see changelog_manual_rows().
rule_readme_and_changelog <- function(path, set = "house_2026_11_17") {
  rule <- "readme_and_changelog"
  entries <- project_entries(path)
  files <- c("README.md", "CHANGELOG.md")
  missing <- files[!files %in% entries | dir.exists(file.path(path, files))]
  out <- list(project_row(
    rule,
    "FAIL",
    missing,
    paste0(missing, ": missing", recycle0 = TRUE)
  ))
  if (!"CHANGELOG.md" %in% missing) {
    lines <- readLines(
      file.path(path, "CHANGELOG.md"),
      warn = FALSE,
      encoding = "UTF-8"
    )
    versions <- changelog_versions(path, set)
    has <- vapply(
      versions,
      function(v) {
        return(any(grepl(paste0("^## ", v, "([[:space:]]|$)"), lines)))
      },
      logical(1)
    )
    absent <- versions[!has]
    out[[2]] <- project_row(
      rule,
      "FAIL",
      rep("CHANGELOG.md", length(absent)),
      paste0("CHANGELOG.md: no section \"## ", absent, "\"", recycle0 = TRUE)
    )
    if (set_is_from(set, "house_2026_12_02")) {
      out[[3]] <- changelog_manual_rows(path, lines)
    }
  }
  found <- bind_rows(out)
  if (nrow(found) == 0 && set_is_from(set, "house_2026_12_02")) {
    return(project_row(rule, "PASS", "", changelog_pass_2026_12_02))
  }
  return(found)
}

# The PASS detail of readme_and_changelog from the set house_2026_12_02.
changelog_pass_2026_12_02 <- paste(
  "README.md and CHANGELOG.md exist, CHANGELOG.md has a section ## vNN for",
  "every version, and the section ## vNN names every",
  "manuscript/manual/vNN_<INITIALS>.docx"
)

# The start of the detail of a finding of changelog_manual_rows(). add_fix()
# gives such a finding the fix of changelog_manual_fix.
changelog_manual_detail <- "CHANGELOG.md: the section \"## "

changelog_manual_fix <- paste(
  "name the file in the section ## vNN of CHANGELOG.md, with what the hand",
  "edit changed"
)

# A regular expression that matches the file name `name` as a whole word:
# not after a letter, a digit, ".", "_" or "-", and not before one of these
# or before "." and one of these. So "v01_AB.docx." at the end of a sentence
# and "`v01_AB.docx`" name v01_AB.docx, and "v01_AB.docx.bak" and
# "xv01_AB.docx" do not.
whole_name_pattern <- function(name) {
  return(paste0(
    "(?<![A-Za-z0-9._-])",
    gsub(".", "\\.", name, fixed = TRUE),
    "(?![A-Za-z0-9_-]|\\.[A-Za-z0-9_-])"
  ))
}

# The findings of readme_and_changelog, from the set house_2026_12_02, on
# each file of manual_files() whose name is not in the section "## vNN" of
# its version in the lines `lines` of CHANGELOG.md. A section runs from its
# heading to the next heading of level 1 or 2. A version without a section
# gives no finding here, because the rule already has a finding on it.
changelog_manual_rows <- function(path, lines) {
  files <- manual_files(path)
  versions <- substr(basename(files), 1, 3)
  heading <- grepl("^#{1,2}[[:space:]]", lines)
  named <- vapply(
    seq_along(files),
    function(i) {
      start <- grep(paste0("^## ", versions[i], "([[:space:]]|$)"), lines)
      if (length(start) == 0) {
        return(TRUE)
      }
      ends <- which(heading & seq_along(lines) > start[1])
      end <- if (length(ends) == 0) length(lines) else ends[1] - 1
      section <- lines[seq(start[1], end)]
      return(any(grepl(whole_name_pattern(basename(files[i])), section, perl = TRUE)))
    },
    logical(1)
  )
  bad <- files[!named]
  return(project_row(
    "readme_and_changelog",
    "FAIL",
    rep("CHANGELOG.md", length(bad)),
    paste0(
      changelog_manual_detail,
      substr(basename(bad), 1, 3),
      "\" does not name ",
      bad,
      recycle0 = TRUE
    )
  ))
}

# The rule changelog_with_code: in a git repository, a run script or a file
# under a functions folder with an uncommitted change needs a change to
# CHANGELOG.md too. Outside git, it has nothing to compare.
rule_changelog_with_code <- function(path) {
  rule <- "changelog_with_code"
  git <- git_binary()
  if (!nzchar(git)) {
    return(project_row(
      rule,
      "PASS",
      "",
      "git is not installed, so nothing to compare"
    ))
  }
  if (!in_git_repository(git, path)) {
    return(project_row(
      rule,
      "PASS",
      "",
      "the project is not a git repository, so nothing to compare"
    ))
  }
  changed <- uncommitted_files(git, path)
  code <- changed[grepl("^v[0-9]{2}_run\\.R$|^v[0-9]{2}_functions/", changed)]
  if ("CHANGELOG.md" %in% changed) {
    code <- character(0)
  }
  return(project_row(
    rule,
    "WARN",
    code,
    paste0(
      code,
      ": changed since the last commit, and CHANGELOG.md did not change",
      recycle0 = TRUE
    )
  ))
}

# The files of the project in `path` that differ from the last commit,
# relative to `path` and sorted: the staged changes, the changes that are not
# staged, and the untracked files that git does not ignore. A deleted file
# counts. In a repository without a commit, every staged file counts.
uncommitted_files <- function(git, path) {
  args <- c("-c", "core.quotepath=off", "-C", shQuote(path))
  diff <- c("--name-only", "--relative", "--no-renames", "--", ".")
  files <- c(
    git_lines(git, c(args, "diff", "--cached", diff), path),
    git_lines(git, c(args, "diff", diff), path),
    git_lines(
      git,
      c(args, "ls-files", "--others", "--exclude-standard", "--", "."),
      path
    )
  )
  return(sort(unique(files), method = "radix"))
}

# The lines of the output of git with the arguments `args`. Stops when git
# ends with a status other than 0.
git_lines <- function(git, args, path) {
  out <- suppressWarnings(system2(git, args, stdout = TRUE, stderr = FALSE))
  if (!is.null(attr(out, "status"))) {
    stop("git ", args[5], " failed in ", path, call. = FALSE)
  }
  return(out)
}

# TRUE for each comment of `text` that is a section marker: text, and then
# four or more of = or - at the end, as in "# PART 1 ====".
is_section_marker <- function(text) {
  marker <- "[=-]{4,}[[:space:]]*$"
  before <- sub(marker, "", sub("^#+", "", text))
  return(grepl(marker, text) & grepl("[[:alnum:]]", before))
}

# The comment lines and the lines that are not blank of the file `file`, or
# NULL when R cannot parse it. The parse data decides what is a comment, so
# a "#" in a string does not count. A line with code and a comment counts as
# a comment line. A section marker does not.
comment_counts <- function(file) {
  exprs <- parse_or_null(file, keep_source = TRUE)
  if (is.null(exprs)) {
    return(NULL)
  }
  tokens <- utils::getParseData(exprs)
  comments <- tokens[tokens$token == "COMMENT", , drop = FALSE]
  comments <- comments[!is_section_marker(comments$text), , drop = FALSE]
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  return(c(
    comments = length(unique(comments$line1)),
    lines = sum(nzchar(trimws(lines)))
  ))
}

# A share as a percent for a detail, for example 25 or 26.7.
percent_text <- function(x) {
  return(paste0(format(round(100 * x, 1)), "%"))
}

# The rule comment_share: in a run script or an .R file at the top of a
# functions folder, the comment lines are at most the share `limit` of the
# lines that are not blank. A file that R cannot parse fails loc_per_file,
# so this rule skips it.
rule_comment_share <- function(path, limit) {
  rule <- "comment_share"
  out <- list()
  for (f in version_files(path)) {
    n <- comment_counts(file.path(path, f))
    if (is.null(n) || n[["lines"]] == 0) {
      next
    }
    share <- n[["comments"]] / n[["lines"]]
    if (share > limit) {
      out[[f]] <- project_row(
        rule,
        "WARN",
        f,
        paste0(
          f,
          ": ",
          n[["comments"]],
          " of ",
          n[["lines"]],
          " lines that are not blank are comments, ",
          percent_text(share),
          ", above the limit of ",
          percent_text(limit)
        )
      )
    }
  }
  return(bind_rows(out))
}

# The detail of the PASS line of comment_share, for the entry `entry` of the
# rules of the project.
comment_share_pass_detail <- function(entry) {
  return(paste0(
    "neither the run script nor an .R file of the functions folder of the newest version has more than ",
    percent_text(entry$limit),
    " comment lines"
  ))
}
