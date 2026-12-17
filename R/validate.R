#' Check the identifiers and references of a SYSTEMIC map
#'
#' Missing, malformed or duplicated identifiers, and relationships to
#' entities that do not exist are errors. So are relationships that have the
#' identifier of an entity. References to types or levels that are not defined
#' are warnings.
#'
#' @param x A `systemic` object, see [read_systemic()].
#'
#' @return A tibble with one row per problem, and columns `severity`
#'   (`"error"` or `"warning"`), `section`, `id` and `message`.
#' @export
#'
#' @examples
#' validate_systemic(read_systemic(example_systemic()))
validate_systemic <- function(x) {
  problems <- list()
  report <- function(severity, section, id, message) {
    problems[[length(problems) + 1L]] <<- tibble::tibble(
      severity = severity, section = section, id = id, message = message
    )
  }

  for (section in names(item_prefixes)) {
    ids <- item_ids(x, section)
    for (i in which(is.na(ids))) {
      report("error", section, NA_character_, gettextf("Item %d has no %s.", i, id_field(section)))
    }
    for (id in unique(ids[duplicated(ids) & !is.na(ids)])) {
      report("error", section, id, gettext("Identifier is used more than once."))
    }
    for (id in unique(ids[!is.na(ids) & !grepl("^[a-zA-Z][a-zA-Z0-9_]*$", ids)])) {
      report("error", section, id, gettext("Identifier must be letters, digits and _, starting with a letter."))
    }
  }

  # They would be the same element of the map, so the relationship is not drawn.
  for (id in intersect(item_ids(x, "relationships"), item_ids(x, "entities"))) {
    if (!is.na(id)) report("error", "relationships", id, gettext("An entity has the same identifier."))
  }

  # What was removed still has identifiers, but its references do not matter.
  current <- without_removed(x)
  check_reference <- function(section, field, target, severity) {
    known <- item_ids(x, target)
    ids <- item_ids(current, section)
    for (i in seq_along(ids)) {
      value <- current[[section]][[i]][[field]]
      if (is.null(value)) {
        if (severity == "error") report(severity, section, ids[[i]], gettextf("%s is missing.", field))
      } else if (!is.atomic(value) || length(value) != 1L || !value %in% known) {
        report(severity, section, ids[[i]], gettextf(
          "%s \"%s\" is not defined in %s.", field, paste(unlist(value), collapse = ", "), target
        ))
      }
    }
  }
  check_reference("relationships", "relationship_from", "entities", "error")
  check_reference("relationships", "relationship_to", "entities", "error")
  check_reference("relationships", "relationship_type", "relationshipTypes", "warning")
  check_reference("entities", "entity_type", "entityTypes", "warning")
  check_reference("entities", "entity_level", "levels", "warning")

  if (length(problems) == 0L) {
    return(tibble::tibble(
      severity = character(), section = character(), id = character(), message = character()
    ))
  }
  do.call(rbind, problems)
}
