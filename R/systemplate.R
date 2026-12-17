# A SYSTEMplate says how maps look when they do not say it themselves. It is the
# first layer of aesthetics: what the map sets, for itself, a type or an entity,
# comes on top, see systemic_to_cytoscape().
#
# A map can say which one it uses in its metadata. This is provisional, as the
# standard has no place for it yet:
#
#   metadata:
#     project_systemplate:
#       systemplate_id: some_id
#       systemplate_version: "1.0"

read_systemplate <- function(file) {
  template <- yaml_parse(readLines(file, encoding = "UTF-8", warn = FALSE))
  template <- if (is_mapping(template)) template[["SYSTEMplate"]]
  if (!is_mapping(template)) {
    cli::cli_abort(
      gettext("{.file {file}} is not a SYSTEMplate: it has no {.field SYSTEMplate} node.")
    )
  }
  id <- as_text(template$identifier)
  if (!nzchar(id)) {
    cli::cli_abort(gettext("The SYSTEMplate {.file {file}} has no {.field identifier}."))
  }
  label <- as_text(template$label)

  # As in the `global_aesthetics` of a map. Line styles have another name there.
  relationships <- template$relationships
  if (is_mapping(relationships)) {
    names(relationships)[names(relationships) == "linetype"] <- "style"
  }
  list(
    id = id, version = as_text(template$version), label = if (nzchar(label)) label else id,
    aesthetics = list(
      aesthetics_graph = template$graph,
      aesthetics_node = template$entities,
      aesthetics_edge = relationships
    )
  )
}

# Those of the package, then those of a folder. Named by identifier. The one that
# comes last is used if two have the same.
find_systemplates <- function(dir = NULL) {
  folders <- c(system.file("systemplates", package = "systemic", mustWork = TRUE), dir)
  files <- unlist(lapply(folders, list.files, pattern = "[.]ya?ml$", full.names = TRUE))
  templates <- lapply(files, read_systemplate)
  names(templates) <- vapply(templates, `[[`, "", "id")
  templates <- templates[!duplicated(names(templates), fromLast = TRUE)]
  templates[order(names(templates) != default_systemplate_id)]
}

default_systemplate_id <- "systemic_default"

default_systemplate <- local({
  template <- NULL
  function() {
    if (is.null(template)) {
      template <<- read_systemplate(
        system.file("systemplates", "default.yml", package = "systemic", mustWork = TRUE)
      )
    }
    template
  }
})

# The identifier of the template that a map asks for, or "".
systemplate_id <- function(x) {
  asked <- x$metadata$project_systemplate
  if (is_mapping(asked)) as_text(asked$systemplate_id) else ""
}

# The default one when the map asks for none, or for one that is not known.
map_systemplate <- function(x, templates) {
  id <- systemplate_id(x)
  if (id %in% names(templates)) templates[[id]] else default_systemplate()
}

# A map can have no template. It is then drawn with the default one, which is never
# written in the map.
set_systemplate <- function(x, template) {
  remove <- template$id == default_systemplate_id
  if (remove && is.null(x$metadata$project_systemplate)) return(x)
  set_field(x, "metadata", "project_systemplate", remove = remove, list(
    systemplate_id = template$id, systemplate_version = template$version
  ))
}

# The map, with what its global aesthetics leave out taken from the template. Only
# to draw it: this is never saved.
with_systemplate <- function(x, template = default_systemplate()) {
  layers <- list(default_systemplate()$aesthetics, template$aesthetics, x$global_aesthetics)
  merge <- function(part) {
    Reduce(function(below, layer) {
      above <- if (is_mapping(layer) && is_mapping(layer[[part]])) layer[[part]] else list()
      above <- above[vapply(above, function(value) nzchar(as_text(value)), logical(1))]
      below[names(above)] <- above
      below
    }, layers, list())
  }
  parts <- c("aesthetics_graph", "aesthetics_node", "aesthetics_edge")
  x$global_aesthetics <- lapply(stats::setNames(nm = parts), merge)
  x
}

# As validate_systemic(), which does not know which templates there are.
validate_systemplate <- function(x, templates) {
  id <- systemplate_id(x)
  message <- if (!nzchar(id)) {
    NULL
  } else if (!id %in% names(templates)) {
    gettextf("The SYSTEMplate \"%s\" was not found, the default one is used.", id)
  } else {
    asked <- as_text(x$metadata$project_systemplate$systemplate_version)
    if (nzchar(asked) && asked != templates[[id]]$version) gettextf(
      "The map asks for version %s of the SYSTEMplate \"%s\", this is version %s.",
      asked, id, templates[[id]]$version
    )
  }
  tibble::tibble(
    severity = rep("warning", length(message)), section = rep("metadata", length(message)),
    id = rep(NA_character_, length(message)), message = as.character(message)
  )
}
