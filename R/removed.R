# Removed entities and relationships stay in the map, with the status
# "removed", so that they can be restored. `entity_status` and
# `relationship_status` are in the draft of the SYSTEMIC standard.
#
# The relationships of a removed entity are not marked. They are out of the map
# as long as one of their ends is, and come back with it.

status_field <- function(section) paste0(item_prefixes[[section]], "_status")

is_removed <- function(x, section) {
  field <- status_field(section)
  vapply(x[[section]], function(item) identical(item[[field]], "removed"), logical(1))
}

removed_ids <- function(x, section) {
  ids <- item_ids(x, section)[is_removed(x, section)]
  ids[!is.na(ids)]
}

# The map without what was removed: what is drawn, counted and compared.
without_removed <- function(x) {
  if (is.null(x)) return(NULL)
  gone <- removed_ids(x, "entities")
  loose <- vapply(x$relationships, function(rel) {
    any(c(as_text(rel$relationship_from), as_text(rel$relationship_to)) %in% gone)
  }, logical(1))
  x$relationships <- x$relationships[!is_removed(x, "relationships") & !loose]
  x$entities <- x$entities[!is_removed(x, "entities")]
  x
}

# What is not in the last version is deleted: it has no history to keep.
mark_removed <- function(x, section, id, recorded) {
  if (!id %in% item_ids(recorded, section)) return(delete_item(x, section, id))
  set_field(x, c(section, id), status_field(section), "removed")
}

relationships_of <- function(x, id) {
  ids <- vapply(x$relationships, function(rel) {
    ends <- c(as_text(rel$relationship_from), as_text(rel$relationship_to))
    if (id %in% ends) as_text(rel$relationship_id) else ""
  }, character(1))
  ids[nzchar(ids)]
}

# Back to the status of the last version, or "updated" if it was removed there.
# An entity comes back with its relationships, or `alone`: they are then
# removed on their own, and can be restored one by one.
restore_item <- function(x, section, id, recorded, alone = FALSE) {
  if (alone) {
    for (rel in setdiff(relationships_of(x, id), removed_ids(x, "relationships"))) {
      x <- mark_removed(x, "relationships", rel, recorded)
    }
  }
  field <- status_field(section)
  status <- "updated"
  if (id %in% item_ids(recorded, section) && !id %in% removed_ids(recorded, section)) {
    status <- get_at(recorded, c(section, id))[[field]]
  }
  set_field(x, c(section, id), field, status, remove = is.null(status))
}

# What can be restored, with why it was removed, if that was said, and the
# relationships that would be `connected` to it again. A relationship is left
# out as long as one of its ends is removed.
list_removed <- function(x, versions, draft) {
  gone <- removed_ids(x, "entities")
  relationships <- Filter(function(id) {
    rel <- get_at(x, c("relationships", id))
    !any(c(as_text(rel$relationship_from), as_text(rel$relationship_to)) %in% gone)
  }, removed_ids(x, "relationships"))

  # The last reason comes first.
  reasons <- c(draft$reasons, unlist(lapply(rev(versions), `[[`, "reasons"), recursive = FALSE))
  describe <- function(section) {
    function(id) {
      item <- list(section = section, id = id, change = "removed")
      back <- if (section == "entities") {
        relationships_of(without_removed(restore_item(x, section, id, NULL)), id)
      }
      c(item, list(
        label = item_label(x, section, id), reason = find_reason(reasons, item),
        connected = vapply(back, function(rel) item_label(x, "relationships", rel), "", USE.NAMES = FALSE)
      ))
    }
  }
  c(lapply(gone, describe("entities")), lapply(relationships, describe("relationships")))
}
