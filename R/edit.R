# Sections that hold a sequence of items, and the prefix of their fields.
item_prefixes <- c(
  entities = "entity",
  relationships = "relationship",
  entityTypes = "entityType",
  relationshipTypes = "relationshipType",
  levels = "level",
  clusters = "cluster",
  sources = "source"
)

id_field <- function(section) paste0(item_prefixes[[section]], "_id")

item_ids <- function(x, section) {
  field <- id_field(section)
  vapply(x[[section]], function(item) {
    id <- item[[field]]
    if (length(id) == 1L) as.character(id) else NA_character_
  }, character(1))
}

# `path` starts with a section. In sections that hold items, the second
# element is the id of the item. The rest are names of nested mappings.
resolve_path <- function(x, path) {
  path <- as.list(path)
  if (length(path) >= 2L && path[[1]] %in% names(item_prefixes)) {
    index <- match(path[[2]], item_ids(x, path[[1]]))
    if (is.na(index)) {
      cli::cli_abort(gettext("There is no {.val {path[[2]]}} in {.field {path[[1]]}}."))
    }
    path[[2]] <- index
  }
  # Contributors and repositories are known by their place: identifiers can be
  # missing, or shared.
  if (length(path) >= 3L && path[[1]] == "metadata" && path[[2]] %in% names(project_lists)) {
    path[[3]] <- as.integer(path[[3]])
  }
  path
}

# The lists of the project that have a form, and the field that names their items.
project_lists <- c(project_contributors = "person_name", project_repositories = "repo_label")

get_at <- function(x, path) {
  Reduce(function(x, key) x[[key]], resolve_path(x, path), unclass(x))
}

# Sets a field, or removes it with `remove = TRUE`. NULL is a valid value.
set_field <- function(x, path, field, value, remove = FALSE) {
  update <- function(node, path) {
    if (length(path) == 0L) {
      if (remove) {
        node[[field]] <- NULL
      } else {
        node[field] <- list(value)
      }
      return(node)
    }
    child <- node[[path[[1]]]]
    node[[path[[1]]]] <- update(if (is.null(child)) list() else child, path[-1])
    node
  }
  structure(update(unclass(x), resolve_path(x, path)), class = "systemic")
}

# Continues from the highest number in use: rel_06, rel_7 -> rel_08.
new_id <- function(x, prefix) {
  used <- c(item_ids(x, "entities"), item_ids(x, "relationships"))
  pattern <- sprintf("^%s_([0-9]{1,8})$", prefix)
  numbers <- as.integer(sub(pattern, "\\1", grep(pattern, used, value = TRUE)))
  sprintf("%s_%02d", prefix, max(0L, numbers) + 1L)
}

first_type <- function(x, section) {
  ids <- item_ids(x, section)
  ids <- ids[!is.na(ids)]
  if (length(ids)) ids[[1]]
}

add_entity <- function(x, position, label = gettext("New entity")) {
  id <- new_id(x, "entity")
  entity <- list(entity_id = id, entity_label = label)
  entity$entity_type <- first_type(x, "entityTypes")
  entity$entity_layout <- as_position(position)
  x$entities <- c(x$entities, list(entity))
  list(x = x, id = id)
}

add_relationship <- function(x, from, to) {
  stopifnot(c(from, to) %in% item_ids(x, "entities"))
  id <- new_id(x, "rel")
  relationship <- list(
    relationship_id = id,
    relationship_from = from,
    relationship_to = to
  )
  relationship$relationship_type <- first_type(x, "relationshipTypes")
  x$relationships <- c(x$relationships, list(relationship))
  list(x = x, id = id)
}

add_type <- function(x, section, id) {
  prefix <- item_prefixes[[section]]
  if (!grepl("^[a-zA-Z][a-zA-Z0-9_]*$", id)) {
    cli::cli_abort(gettext("An identifier must be letters, digits and _, starting with a letter."))
  }
  if (id %in% item_ids(x, section)) {
    cli::cli_abort(gettext("{.val {id}} already exists."))
  }
  type <- list(id, id)
  names(type) <- paste0(prefix, c("_id", "_label"))
  x[[section]] <- c(x[[section]], list(type))
  x
}

# Deletes an item for good, and the relationships of an entity with it. See
# mark_removed() to keep it in the map.
delete_item <- function(x, section, id) {
  x[[section]] <- x[[section]][!item_ids(x, section) %in% id]
  if (section == "entities") {
    connected <- vapply(x$relationships, function(rel) {
      id %in% c(rel$relationship_from, rel$relationship_to)
    }, logical(1))
    x$relationships <- x$relationships[!connected]
  }
  x
}

add_listed <- function(x, field, name) {
  field <- match.arg(field, names(project_lists))
  if (!nzchar(name)) {
    cli::cli_abort(switch(field,
      project_contributors = gettext("Give the contributor a name."),
      project_repositories = gettext("Give the repository a label.")
    ))
  }
  item <- stats::setNames(list(name), project_lists[[field]])
  set_field(x, "metadata", field, c(x$metadata[[field]], list(item)))
}

# The field goes with the last item.
remove_listed <- function(x, field, index) {
  field <- match.arg(field, names(project_lists))
  items <- x$metadata[[field]]
  stopifnot(index %in% seq_along(items))
  items <- items[-index]
  set_field(x, "metadata", field, items, remove = length(items) == 0L)
}

as_position <- function(position) {
  list(x = round(as.numeric(position$x), 1), y = round(as.numeric(position$y), 1))
}

# `positions` is a list of x and y, named by entity id.
set_positions <- function(x, positions) {
  ids <- item_ids(x, "entities")
  for (i in which(ids %in% names(positions))) {
    x$entities[[i]]$entity_layout <- as_position(positions[[ids[[i]]]])
  }
  x
}
