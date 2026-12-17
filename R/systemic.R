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

#' Example SYSTEMIC files
#'
#' @param name `"loneliness"`, a small map that shows the parts of the
#'   format, or `"obesity"`, the core of the Foresight Obesity System Map: an
#'   excerpt with feedback loops, and positive and negative influences.
#'
#' @return The path to an example SYSTEMIC file.
#' @source `"obesity"` is from the [obesity system
#'   map](https://www.gov.uk/government/publications/reducing-obesity-obesity-system-map)
#'   of the Government Office for Science (2007). It contains public sector
#'   information licensed under the Open Government Licence v3.0.
#' @export
#'
#' @examples
#' example_systemic()
#' example_systemic("obesity")
example_systemic <- function(name = c("loneliness", "obesity")) {
  file <- switch(match.arg(name),
    loneliness = "example.systemic",
    obesity = "obesity.systemic"
  )
  system.file("examples", file, package = "systemic", mustWork = TRUE)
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
        entityType_aesthetics = list(fgcolor = "#222222", fillcolor = "#DCE8F2")
      )),
      relationshipTypes = list(list(
        relationshipType_id = "causal",
        relationshipType_label = gettext("Causal relationship"),
        relationshipType_aesthetics = list(color = "#555555")
      ))
    ),
    class = "systemic"
  )
}
