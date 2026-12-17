# Why entities and relationships were added, removed or edited. A reason is a
# list of `section`, `id`, `change` and `reason`. See R/sysmap.R for how they
# are saved.

explained_changes <- c("added", "removed", "restored", "edited")

same_change <- function(a, b) {
  identical(a[c("section", "id", "change")], b[c("section", "id", "change")])
}

# The reason of a change, "" when there is none.
find_reason <- function(reasons, change) {
  found <- Find(function(reason) same_change(reason, change), reasons)
  if (is.null(found)) "" else found$reason
}

# An empty reason removes the one that was there.
set_reason <- function(reasons, section, id, change, reason) {
  new <- list(section = section, id = id, change = change, reason = trimws(reason))
  c(
    Filter(function(reason) !same_change(reason, new), reasons),
    if (nzchar(new$reason)) list(new)
  )
}

# Without the reasons of changes that were undone since, so that they do not
# come back with another item that gets the same id.
current_reasons <- function(reasons, old, new) {
  if (length(reasons) == 0L) return(list())
  changes <- list(
    entities = compare_items(old, new, "entities"),
    relationships = compare_items(old, new, "relationships")
  )
  Filter(function(reason) {
    reason$change %in% explained_changes &&
      reason$id %in% changes[[reason$section]][[reason$change]]
  }, reasons)
}

# From a file, where anything can be missing.
read_reasons <- function(x) {
  reasons <- lapply(Filter(is_mapping, as.list(x)), function(item) {
    list(
      section = as_text(item$section), id = as_text(item$id),
      change = as_text(item$change), reason = as_text(item$reason)
    )
  })
  Filter(function(reason) nzchar(reason$reason), reasons)
}

# Labels are not saved, they are in the maps.
label_reasons <- function(reasons, old, new) {
  lapply(reasons, function(reason) {
    x <- if (reason$change == "removed") old else new
    c(reason, list(label = item_label(x, reason$section, reason$id)))
  })
}

# What an item is called: its label, or the ends of a relationship, or its id.
item_label <- function(x, section, id) {
  if (!section %in% c("entities", "relationships")) return(id)
  index <- match(id, item_ids(x, section))
  if (is.na(index)) return(id)
  item <- x[[section]][[index]]
  label <- as_text(item[[paste0(item_prefixes[[section]], "_label")]])
  if (nzchar(label)) return(label)
  if (section == "entities") return(id)
  paste(
    item_label(x, "entities", as_text(item$relationship_from)), "\u2192",
    item_label(x, "entities", as_text(item$relationship_to))
  )
}

# The changes that can be given a reason, with their label. Relationships that
# were removed or restored with an entity are `connected` to it, and have no reason of
# their own, unless one was given before. The others come after the entity that
# they are `beside`, if one of their ends changed too.
list_changes <- function(old, new, reasons = list()) {
  in_section <- function(section) {
    ids <- compare_items(old, new, section)[explained_changes]
    unlist(lapply(explained_changes, function(change) {
      x <- if (change == "removed") old else new
      lapply(ids[[change]], function(id) {
        list(
          section = section, id = id, change = change,
          label = item_label(x, section, id), connected = character()
        )
      })
    }), recursive = FALSE)
  }
  entities <- in_section("entities")
  relationships <- in_section("relationships")

  with_entity <- vapply(relationships, function(change) {
    moves <- change$change %in% c("removed", "restored")
    if (!moves || nzchar(find_reason(reasons, change))) return(NA_character_)
    item <- get_at(if (change$change == "removed") old else new, c("relationships", change$id))
    ends <- c(as_text(item$relationship_from), as_text(item$relationship_to))
    same <- Filter(function(entity) entity$change == change$change, entities)
    intersect(ends, vapply(same, `[[`, "", "id"))[1]
  }, character(1))

  entities <- lapply(entities, function(change) {
    change$connected <- vapply(relationships[with_entity %in% change$id], `[[`, "", "label")
    change
  })
  group_changes(entities, relationships[is.na(with_entity)], old, new)
}

group_changes <- function(entities, relationships, old, new) {
  ids <- vapply(entities, `[[`, "", "id")
  kinds <- vapply(entities, `[[`, "", "change")
  relationships <- lapply(relationships, function(change) {
    item <- get_at(if (change$change == "removed") old else new, c("relationships", change$id))
    ends <- c(as_text(item$relationship_from), as_text(item$relationship_to))
    # Rather an entity that changed in the same way.
    change$beside <- c(
      intersect(ends, ids[kinds == change$change]), intersect(ends, ids), NA_character_
    )[1]
    change
  })
  beside <- vapply(relationships, `[[`, "", "beside")
  groups <- lapply(entities, function(entity) c(list(entity), relationships[beside %in% entity$id]))
  c(unlist(groups, recursive = FALSE), relationships[is.na(beside)])
}

# In the order of list_changes(), without those that are not current.
sort_reasons <- function(reasons, old, new) {
  if (length(reasons) == 0L) return(list())
  sorted <- lapply(list_changes(old, new, reasons), function(change) {
    Find(function(reason) same_change(reason, change), reasons)
  })
  Filter(Negate(is.null), sorted)
}

change_name <- function(change) {
  switch(change,
    added = gettext("Added"),
    removed = gettext("Removed"),
    restored = gettext("Restored"),
    edited = gettext("Edited"),
    change
  )
}
