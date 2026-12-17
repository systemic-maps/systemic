#' Read and write SYSTEMIC files
#'
#' `read_systemic()` reads the `SYSTEMIC` node of a YAML file as a nested
#' list that mirrors the file, so that fields unknown to this package are
#' kept. `write_systemic()` writes it back, with any other node that was next to
#' `SYSTEMIC` in the file. YAML comments are not preserved.
#'
#' Use [systemic_tables()] to get entities, relationships, etc. as tibbles.
#'
#' @param file Path to a SYSTEMIC file.
#' @param x A `systemic` object.
#'
#' @return `read_systemic()` returns an object of class `systemic`.
#'   `write_systemic()` returns `file`, invisibly.
#' @export
#'
#' @examples
#' system <- read_systemic(example_systemic())
#' system$metadata$project_title
#'
#' file <- tempfile(fileext = ".systemic")
#' write_systemic(system, file)
read_systemic <- function(file) {
  check_file_exist(file)
  parse_systemic(readLines(file, encoding = "UTF-8", warn = FALSE), file)
}

parse_systemic <- function(text, file) {
  data <- yaml_parse(text)

  if (!is.list(data) || !is.list(data[["SYSTEMIC"]]) || is.null(names(data[["SYSTEMIC"]]))) {
    cli::cli_abort(
      gettext("{.file {file}} is not a SYSTEMIC file: it has no {.field SYSTEMIC} node.")
    )
  }
  nodes <- data
  data <- data[["SYSTEMIC"]]

  for (section in intersect(names(item_prefixes), names(data))) {
    items <- data[[section]]
    ok <- is.null(items) ||
      (is.list(items) && is.null(names(items)) && all(vapply(items, is_mapping, logical(1))))
    if (!ok) {
      cli::cli_abort(gettext("{.field {section}} must be a sequence of mappings in {.file {file}}."))
    }
  }

  x <- structure(data, class = "systemic")
  # What is next to the map is not ours, but is written back. The map itself is
  # left empty here: it only marks the place.
  if (length(nodes) > 1L) {
    nodes[["SYSTEMIC"]] <- list()
    attr(x, "nodes") <- nodes
  }
  x
}

#' @rdname read_systemic
#' @export
write_systemic <- function(x, file) {
  con <- file(file, open = "wb")
  on.exit(close(con))
  writeLines(enc2utf8(format_systemic(x)), con, useBytes = TRUE)
  invisible(file)
}

format_systemic <- function(x) {
  nodes <- attr(x, "nodes")
  attr(x, "nodes") <- NULL
  nodes[["SYSTEMIC"]] <- unclass(x)
  yaml_format(nodes)
}

#' A SYSTEMIC map as tibbles
#'
#' @param x A `systemic` object, see [read_systemic()].
#'
#' @return A list with the same sections as `x`, where sequences of
#'   items (entities, relationships, types, ...) are tibbles. Nested
#'   mappings are flattened into columns with names separated by dots.
#' @export
#'
#' @examples
#' tables <- systemic_tables(read_systemic(example_systemic()))
#' tables$entities
#' tables$relationships
systemic_tables <- function(x) {
  data <- jsonlite::fromJSON(
    jsonlite::toJSON(unclass(x), auto_unbox = TRUE, null = "null", digits = NA),
    simplifyDataFrame = TRUE,
    flatten = TRUE
  )

  tables <- vapply(data, is.data.frame, logical(1))
  data[tables] <- lapply(data[tables], tibble::as_tibble)
  data
}

#' Example SYSTEMIC file
#'
#' A small map about loneliness, that shows the parts of the format.
#'
#' @return The path to the file.
#' @export
#'
#' @examples
#' example_systemic()
example_systemic <- function() {
  system.file("examples", "example.systemic", package = "systemic", mustWork = TRUE)
}

new_systemic <- function() {
  structure(
    list(
      systemic_version = "1.0",
      metadata = list(project_title = gettext("Untitled map")),
      entities = list(),
      relationships = list(),
      entityTypes = list(list(
        entityType_id = "entity",
        entityType_label = gettext("Entity"),
        entityType_aesthetics = list(fontcolor = "#222222", fillcolor = "#DCE8F2")
      )),
      relationshipTypes = list(list(
        relationshipType_id = "causal",
        relationshipType_label = gettext("Causal relationship"),
        relationshipType_aesthetics = list(pencolor = "#555555")
      ))
    ),
    class = "systemic"
  )
}
