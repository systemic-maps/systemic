# A document is what the editor works on: a map and its versions, oldest
# first. Each version has a number, a date, a message, a summary of the
# changes, and the text of the map, as a SYSTEMIC file.
#
# A .systemic file only has the map. A .sysmap file (provisional) has both. It
# is a zip archive:
#
#   map.systemic            the current map
#   history/index.yml       number, file, date, message and changes of each version
#   history/0001.systemic   the first version, and so on
#
# Versions are whole files rather than differences, so that they can be read
# without this package.

new_document <- function() {
  list(map = new_systemic(), versions = list())
}

is_zip <- function(file) {
  identical(readBin(file, "raw", 4L), as.raw(c(0x50, 0x4b, 0x03, 0x04)))
}

read_document <- function(file, name = basename(file)) {
  check_file_exist(file)
  if (is_zip(file)) return(read_sysmap(file))

  # The first version is the text as it was opened, with its comments.
  doc <- list(map = read_systemic(file), versions = list())
  text <- paste(readLines(file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  record_version(doc, paste("Opened", name), text = text)
}

record_version <- function(doc, message, text = format_systemic(doc$map)) {
  numbers <- vapply(doc$versions, function(version) version$version, integer(1))
  previous <- last_version_map(doc)
  doc$versions <- c(doc$versions, list(list(
    version = max(0L, numbers) + 1L,
    date = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    message = message,
    changes = describe_changes(previous, doc$map),
    text = text
  )))
  doc
}

# NULL when there is no version, or when the last one cannot be read.
last_version_map <- function(doc) {
  if (length(doc$versions) == 0L) return(NULL)
  text <- doc$versions[[length(doc$versions)]]$text
  tryCatch(parse_systemic(text, "version"), error = function(e) NULL)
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
    c(version[c("version", "date", "message", "changes")], list(file = path))
  }, doc$versions, files)
  write_text(
    yaml_format(list(sysmap_version = "0.1", versions = unname(index))),
    "history/index.yml"
  )

  # zip writes next to its target, which must not exist.
  target <- tempfile(fileext = ".zip")
  zip::zip(target, c("map.systemic", "history/index.yml", files), root = dir)
  on.exit(unlink(target), add = TRUE)
  if (!file.copy(target, file, overwrite = TRUE)) {
    cli::cli_abort("Could not write {.file {file}}.")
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
      cli::cli_abort("This is not a valid .sysmap file: it has no {.file {path}}.")
    }
    utils::unzip(file, files = path, exdir = dir, junkpaths = TRUE)
    paste(readLines(file.path(dir, basename(path)), encoding = "UTF-8", warn = FALSE), collapse = "\n")
  }

  map <- parse_systemic(read_text("map.systemic"), "map.systemic")
  index <- yaml_parse(read_text("history/index.yml"))
  versions <- lapply(index$versions, function(version) {
    path <- as_text(version$file)
    valid <- is.integer(version$version) && grepl("^history/[0-9]+[.]systemic$", path)
    if (!valid) {
      cli::cli_abort("This is not a valid .sysmap file: its history cannot be read.")
    }
    list(
      version = version$version,
      date = as_text(version$date),
      message = as_text(version$message),
      changes = as_text(version$changes),
      text = read_text(path)
    )
  })
  list(map = map, versions = versions)
}

# For example "1 entity added, 2 relationships removed, 3 entities moved".
describe_changes <- function(old, new) {
  if (is.null(old)) {
    return(paste(
      count_of(length(new$entities), "entity", "entities"), "and",
      count_of(length(new$relationships), "relationship", "relationships")
    ))
  }

  compare <- function(section, one, many) {
    items <- function(x) {
      ids <- item_ids(x, section)
      stats::setNames(x[[section]], ids)[!is.na(ids) & !duplicated(ids)]
    }
    before <- items(old)
    after <- items(new)
    both <- intersect(names(before), names(after))
    without_position <- function(item) item[names(item) != "entity_position"]
    edited <- !vapply(both, function(id) {
      identical(without_position(before[[id]]), without_position(after[[id]]))
    }, logical(1))
    moved <- vapply(both, function(id) {
      from <- before[[id]]$entity_position
      to <- after[[id]]$entity_position
      !is.null(from) && !is.null(to) && !identical(from, to)
    }, logical(1))

    counts <- c(
      added = length(setdiff(names(after), names(before))),
      removed = length(setdiff(names(before), names(after))),
      edited = sum(edited),
      moved = sum(moved)
    )
    counts <- counts[counts > 0L]
    sprintf("%s %s", vapply(counts, count_of, "", one, many), names(counts))
  }

  others <- setdiff(union(names(old), names(new)), c("entities", "relationships"))
  others <- Filter(function(section) !identical(old[[section]], new[[section]]), others)
  changes <- c(
    compare("entities", "entity", "entities"),
    compare("relationships", "relationship", "relationships"),
    if (length(others)) paste(paste(others, collapse = ", "), "edited")
  )
  if (length(changes)) paste(changes, collapse = ", ") else "No change"
}

count_of <- function(n, one, many) paste(n, if (n == 1L) one else many)
