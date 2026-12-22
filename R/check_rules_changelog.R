# The rule readme_and_changelog of check_all().

# The names that need a section in CHANGELOG.md: each version, each version of a file
# manuscript/manual/vNNN_mKK_<INITIALS>.docx, and each draft manuscript/built/vNNN_mKK/.
changelog_sections <- function(path, files) {
  entries <- files$entries
  manual <- basename(entries[is_manual_file(path, entries)])
  draft <- entries[
    grepl("^manuscript/built/v[0-9]{3}_m[0-9]{2}$", entries) &
      dir.exists(file.path(path, entries))
  ]
  out <- c(files$versions, substr(manual, 1, 4), basename(draft))
  return(sort(unique(out), method = "radix"))
}

# The line numbers of the headings "## <name>" in the lines `lines`.
section_start <- function(lines, name) {
  return(grep(paste0("^## ", name, "([[:space:]]|$)"), lines))
}

# The lines of the first section "## <name>" of `lines`, up to the next heading of
# level 1 or 2. character(0) without the section.
section_lines <- function(lines, name) {
  start <- section_start(lines, name)
  if (length(start) == 0) {
    return(character(0))
  }
  end <- which(grepl("^#{1,2}[[:space:]]", lines) & seq_along(lines) > start[1])
  end <- c(end - 1, length(lines))[1]
  return(lines[seq(start[1], end)])
}

# The rule readme_and_changelog: README.md and CHANGELOG.md are at the top
# level, and CHANGELOG.md has a line "## vNNN" for each name of
# changelog_sections(). The section "## vNNN" also names each manual file of
# vNNN, see changelog_manual_rows().
rule_readme_and_changelog <- function(path, files) {
  rule <- "readme_and_changelog"
  wanted <- c("README.md", "CHANGELOG.md")
  missing <- wanted[
    !wanted %in% files$entries | dir.exists(file.path(path, wanted))
  ]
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
    wanted <- changelog_sections(path, files)
    absent <- wanted[
      !vapply(
        wanted,
        function(v) return(length(section_start(lines, v)) > 0),
        logical(1)
      )
    ]
    out[[2]] <- project_row(
      rule,
      "FAIL",
      rep("CHANGELOG.md", length(absent)),
      paste0("CHANGELOG.md: no section \"## ", absent, "\"", recycle0 = TRUE)
    )
    out[[3]] <- changelog_manual_rows(path, files, lines)
  }
  return(bind_rows(out))
}

# The start of the detail of a finding of changelog_manual_rows().
changelog_manual_detail <- "CHANGELOG.md: the section \"## "

# The fix of a finding of readme_and_changelog with the detail `detail`.
changelog_fix <- function(detail) {
  if (startsWith(detail, changelog_manual_detail)) {
    return(paste(
      "name the file in the section ## vNNN or ## vNNN_mKK of CHANGELOG.md, with",
      "what the hand edit changed"
    ))
  }
  return(paste(
    "create the missing file, or add the missing section ## vNNN or ## vNNN_mKK",
    "to CHANGELOG.md"
  ))
}

# A regular expression that matches the file name `name` as a whole word:
# not after a letter, a digit, ".", "_" or "-", and not before one of these
# or before "." and one of these. So "v001_m01_AB.docx." at the end of a sentence
# and "`v001_m01_AB.docx`" name v001_m01_AB.docx, and "v001_m01_AB.docx.bak" and
# "xv01_AB.docx" do not.
whole_name_pattern <- function(name) {
  return(paste0(
    "(?<![A-Za-z0-9._-])",
    gsub(".", "\\.", name, fixed = TRUE),
    "(?![A-Za-z0-9_-]|\\.[A-Za-z0-9_-])"
  ))
}

# The findings of readme_and_changelog on each file of manuscript/manual/ whose name is
# in neither the section "## vNNN" of its version nor the section "## vNNN_mKK" of its
# draft, in the lines `lines` of CHANGELOG.md. A version without a section gives no
# finding here, because the rule already has a finding on it.
changelog_manual_rows <- function(path, files, lines) {
  manual <- files$entries[is_manual_file(path, files$entries)]
  version <- substr(basename(manual), 1, 4)
  draft <- substr(basename(manual), 1, 8)
  named <- vapply(
    seq_along(manual),
    function(i) {
      if (length(section_start(lines, version[i])) == 0) {
        return(TRUE)
      }
      text <- c(
        section_lines(lines, version[i]),
        section_lines(lines, draft[i])
      )
      return(any(grepl(
        whole_name_pattern(basename(manual[i])),
        text,
        perl = TRUE
      )))
    },
    logical(1)
  )
  bad <- manual[!named]
  return(project_row(
    "readme_and_changelog",
    "FAIL",
    rep("CHANGELOG.md", length(bad)),
    paste0(
      changelog_manual_detail,
      substr(basename(bad), 1, 4),
      "\" does not name ",
      bad,
      recycle0 = TRUE
    )
  ))
}
