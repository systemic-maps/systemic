# A document is what the editor works on: a map, its versions, oldest first,
# and the name of its file. Each version has a number, a date, a message, the
# reasons of some of its changes, the count of its changes, and the text of the
# map, as a SYSTEMIC file.
#
# A .systemic file only has the map. A .sysmap file (provisional) has both. It
# is a zip archive:
#
#   map.systemic            the current map
#   history/index.yml       number, file, date, message and reasons of each
#                           version
#   history/0001.systemic   the first version, and so on
#
# A reason says why an entity or a relationship was added, removed or edited
# since the previous version:
#
#   reasons:
#     - section: entities
#       id: literacy_86798xl7
#       change: removed
#       reason: Covered by digital exclusion
#
# Only the changes that have a reason are there. All of them can be found by
# comparing the files of the versions.
#
# Versions are whole files rather than differences, so that they can be read
# without this package.
#
# Version 0.1 had no reasons.

sysmap_version <- "0.2"

new_document <- function() {
  list(map = new_systemic(), versions = list())
}

is_zip <- function(file) {
  identical(readBin(file, "raw", 4L), as.raw(c(0x50, 0x4b, 0x03, 0x04)))
}

read_document <- function(file, name = basename(file)) {
  check_file_exist(file)
  if (is_zip(file)) return(c(read_sysmap(file), list(name = name)))

  # The first version is the text as it was opened, with its comments.
  doc <- list(map = read_systemic(file), versions = list())
  text <- paste(readLines(file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  doc <- record_version(doc, gettextf("Opened %s", name), text = text)
  c(doc, list(name = name))
}

record_version <- function(doc, message, text = format_systemic(doc$map), reasons = list()) {
  numbers <- vapply(doc$versions, function(version) version$version, integer(1))
  previous <- last_version_map(doc)
  doc$versions <- c(doc$versions, list(list(
    version = max(0L, numbers) + 1L,
    date = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    message = message,
    reasons = label_reasons(sort_reasons(reasons, previous, doc$map), previous, doc$map),
    changes = count_changes(previous, doc$map),
    text = text
  )))
  doc
}

# NULL when there is no version, or when the last one cannot be read.
last_version_map <- function(doc) {
  if (length(doc$versions) == 0L) return(NULL)
  version_map(doc$versions[[length(doc$versions)]])
}

version_map <- function(version) {
  tryCatch(parse_systemic(version$text, "version"), error = function(e) NULL)
}

write_sysmap <- function(doc, file) {
  dir <- tempfile("sysmap")
  dir.create(file.path(dir, "history"), recursive = TRUE)
  on.exit(unlink(dir, recursive = TRUE))

  files <- sprintf("history/%04d.systemic", vapply(doc$versions, function(v) v$version, 1L))
  write_text <- function(text, path) {
    writeLines(enc2utf8(text), file.path(dir, path), useBytes = TRUE)
  }

  write_text(format_systemic(doc$map), "map.systemic")
  index <- Map(function(version, path) {
    write_text(version$text, path)
    reasons <- lapply(version$reasons, `[`, c("section", "id", "change", "reason"))
    c(
      version[c("version", "date", "message")], list(file = path),
      if (length(reasons)) list(reasons = reasons)
    )
  }, doc$versions, files)
  write_text(
    yaml_format(list(sysmap_version = sysmap_version, versions = unname(index))),
    "history/index.yml"
  )

  # zip writes next to its target, which must not exist.
  target <- tempfile(fileext = ".zip")
  zip::zip(target, c("map.systemic", "history/index.yml", files), root = dir)
  on.exit(unlink(target), add = TRUE)
  if (!file.copy(target, file, overwrite = TRUE)) {
    cli::cli_abort(gettext("Could not write {.file {file}}."))
  }
  invisible(file)
}

read_sysmap <- function(file) {
  dir <- tempfile("sysmap")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  archive <- utils::unzip(file, list = TRUE)$Name

  # Only files with an expected name are extracted, without their path.
  read_text <- function(path) {
    if (!path %in% archive) {
      cli::cli_abort(gettext("This is not a valid .sysmap file: it has no {.file {path}}."))
    }
    utils::unzip(file, files = path, exdir = dir, junkpaths = TRUE)
    paste(readLines(file.path(dir, basename(path)), encoding = "UTF-8", warn = FALSE), collapse = "\n")
  }

  map <- parse_systemic(read_text("map.systemic"), "map.systemic")
  index <- yaml_parse(read_text("history/index.yml"))
  # What a newer version adds would be lost when the file is saved again.
  version <- numeric_version(as_text(index$sysmap_version), strict = FALSE)
  if (is.na(version)) {
    cli::cli_abort(gettext("This is not a valid .sysmap file: its history cannot be read."))
  }
  if (version > sysmap_version) {
    cli::cli_abort(gettext("This file was saved by a newer version of systemic. Update the package to open it."))
  }
  versions <- lapply(index$versions, function(version) {
    path <- as_text(version$file)
    valid <- is.integer(version$version) && grepl("^history/[0-9]+[.]systemic$", path)
    if (!valid) {
      cli::cli_abort(gettext("This is not a valid .sysmap file: its history cannot be read."))
    }
    list(
      version = version$version,
      date = as_text(version$date),
      message = as_text(version$message),
      reasons = read_reasons(version$reasons),
      changes = NULL,
      text = read_text(path)
    )
  })
  previous <- NULL
  for (i in seq_along(versions)) {
    current <- version_map(versions[[i]])
    versions[[i]]["changes"] <- list(count_changes(previous, current))
    versions[[i]]$reasons <- label_reasons(versions[[i]]$reasons, previous, current)
    previous <- current
  }
  list(map = map, versions = versions)
}

# The ids of what was added, removed, restored, edited and moved. `old` can be
# NULL.
compare_items <- function(old, new, section) {
  items <- function(x) {
    ids <- item_ids(x, section)
    stats::setNames(as.list(x[[section]]), ids)[!is.na(ids) & !duplicated(ids)]
  }
  before <- items(without_removed(old))
  after <- items(without_removed(new))
  appeared <- setdiff(names(after), names(before))
  known <- item_ids(old, section)
  both <- intersect(names(before), names(after))
  without_position <- function(item) item[names(item) != "entity_layout"]
  edited <- !vapply(both, function(id) {
    identical(without_position(before[[id]]), without_position(after[[id]]))
  }, logical(1))
  moved <- vapply(both, function(id) {
    from <- before[[id]]$entity_layout
    to <- after[[id]]$entity_layout
    !is.null(from) && !is.null(to) && !identical(from, to)
  }, logical(1))

  list(
    added = setdiff(appeared, known),
    removed = setdiff(names(before), names(after)),
    restored = intersect(appeared, known),
    edited = both[edited],
    moved = both[moved]
  )
}

# Counts rather than text, so that they can be shown in any language.
# `total` is for a version that has no previous one to compare to.
count_changes <- function(old, new) {
  if (is.null(new)) return(list())
  if (is.null(old)) {
    return(list(total = count_items(new)))
  }

  others <- setdiff(union(names(old), names(new)), c("entities", "relationships"))
  list(
    entities = lengths(compare_items(old, new, "entities")),
    relationships = lengths(compare_items(old, new, "relationships")),
    # What was removed before, and is now deleted for good.
    deleted = sum(vapply(c("entities", "relationships"), function(section) {
      length(setdiff(removed_ids(old, section), item_ids(new, section)))
    }, integer(1))),
    others = Filter(function(section) !identical(old[[section]], new[[section]]), others)
  )
}

count_items <- function(x) {
  x <- without_removed(x)
  c(entities = length(x$entities), relationships = length(x$relationships))
}

has_changes <- function(changes) {
  sum(changes$entities, changes$relationships, changes$deleted, length(changes$others)) > 0L
}

# For example "1 entity added, 2 relationships removed, metadata edited".
format_changes <- function(changes) {
  if (length(changes) == 0L) return("")
  if (!is.null(changes$total)) {
    entities <- changes$total[["entities"]]
    relationships <- changes$total[["relationships"]]
    return(paste(
      c(
        sprintf(ngettext(entities, "%d entity", "%d entities"), entities),
        sprintf(ngettext(relationships, "%d relationship", "%d relationships"), relationships)
      ),
      collapse = ", "
    ))
  }

  e <- as.list(changes$entities)
  r <- as.list(changes$relationships)
  # Whole sentences, as languages differ in how they put words together.
  text <- c(
    if (e$added) sprintf(ngettext(e$added, "%d entity added", "%d entities added"), e$added),
    if (e$removed) sprintf(ngettext(e$removed, "%d entity removed", "%d entities removed"), e$removed),
    if (e$restored) sprintf(ngettext(e$restored, "%d entity restored", "%d entities restored"), e$restored),
    if (e$edited) sprintf(ngettext(e$edited, "%d entity edited", "%d entities edited"), e$edited),
    if (e$moved) sprintf(ngettext(e$moved, "%d entity moved", "%d entities moved"), e$moved),
    if (r$added) sprintf(ngettext(r$added, "%d relationship added", "%d relationships added"), r$added),
    if (r$removed) sprintf(ngettext(r$removed, "%d relationship removed", "%d relationships removed"), r$removed),
    if (r$restored) sprintf(ngettext(r$restored, "%d relationship restored", "%d relationships restored"), r$restored),
    if (r$edited) sprintf(ngettext(r$edited, "%d relationship edited", "%d relationships edited"), r$edited),
    if (changes$deleted) sprintf(ngettext(
      changes$deleted, "%d removed item deleted permanently", "%d removed items deleted permanently"
    ), changes$deleted),
    if (length(changes$others)) gettextf("%s edited", paste(changes$others, collapse = ", "))
  )
  if (length(text)) paste(text, collapse = ", ") else gettext("No change")
}

# The text of a version, with the lines that it removed from the version before.
# `marks` has "+" for the lines that are new, "-" for the removed ones, and "" for
# the others. Both texts are written the same way, as the first version is the file
# as it was opened. Entities that only moved are not marked: there can be many.
version_diff <- function(versions, index) {
  new <- version_map(versions[[index]])
  old <- if (index > 1L) version_map(versions[[index - 1L]])
  text <- if (is.null(new)) versions[[index]]$text else format_systemic(new)
  lines <- text_lines(text)
  if (is.null(old) || is.null(new)) {
    return(list(lines = lines, marks = rep("", length(lines))))
  }
  diff_lines(text_lines(format_systemic(with_layout_of(old, new))), lines)
}

text_lines <- function(text) strsplit(text, "\n", fixed = TRUE)[[1]]

# `x`, with its entities where they are in `other`.
with_layout_of <- function(x, other) {
  places <- match(item_ids(x, "entities"), item_ids(other, "entities"), incomparables = NA)
  for (i in which(!is.na(places))) {
    x$entities[[i]]$entity_layout <- other$entities[[places[[i]]]]$entity_layout
  }
  x
}

# The longest common subsequence of lines, one line of `old` at a time.
diff_lines <- function(old, new) {
  n <- min(length(old), length(new))
  start <- sum(cumprod(old[seq_len(n)] == new[seq_len(n)]))
  n <- n - start
  end <- sum(cumprod(rev(old)[seq_len(n)] == rev(new)[seq_len(n)]))
  before <- old[seq_len(length(old) - start - end) + start]
  after <- new[seq_len(length(new) - start - end) + start]

  i <- length(before)
  j <- length(after)
  # Too different to compare in a reasonable time: one replaces the other.
  kept <- if (as.double(i) * j <= 2e7) common_lines(before, after) else list(integer(), integer())
  # What is between two lines that were kept: first what was removed.
  from <- c(0L, kept[[1]])
  to <- c(kept[[1]], i + 1L)
  from_new <- c(0L, kept[[2]])
  to_new <- c(kept[[2]], j + 1L)
  parts <- lapply(seq_along(from), function(k) {
    removed <- before[seq_len(to[[k]] - from[[k]] - 1L) + from[[k]]]
    added <- after[seq_len(to_new[[k]] - from_new[[k]] - 1L) + from_new[[k]]]
    same <- if (k < length(from)) before[[to[[k]]]]
    list(
      lines = c(removed, added, same),
      marks = rep(c("-", "+", ""), c(length(removed), length(added), length(same)))
    )
  })
  list(
    lines = c(
      old[seq_len(start)], unlist(lapply(parts, `[[`, "lines")), new[seq_len(end) + length(new) - end]
    ),
    marks = c(rep("", start), unlist(lapply(parts, `[[`, "marks")), rep("", end))
  )
}

# The places in `x` and in `y` of the lines that they have in common, in order.
common_lines <- function(x, y) {
  lengths <- matrix(0L, length(x) + 1L, length(y) + 1L)
  for (i in seq_along(x)) {
    row <- lengths[i, ]
    matched <- row[-length(row)] + (y == x[[i]])
    lengths[i + 1L, ] <- cummax(pmax(row, c(0L, matched)))
  }
  i <- length(x)
  j <- length(y)
  in_x <- in_y <- integer()
  while (i > 0L && j > 0L) {
    if (x[[i]] == y[[j]]) {
      in_x <- c(i, in_x)
      in_y <- c(j, in_y)
      i <- i - 1L
      j <- j - 1L
    } else if (lengths[i + 1L, j] >= lengths[i, j + 1L]) {
      j <- j - 1L
    } else {
      i <- i - 1L
    }
  }
  list(in_x, in_y)
}
