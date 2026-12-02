cytoscape_nodes <- function(x) {
  x$entities |>
    dplyr::transmute(
      id = entity_id,
      label = entity_label,
      type = entity_type,
      level = entity_level
    )
}

cytoscape_edges <- function(x) {
  x$relationships |>
    dplyr::transmute(
      id = relationship_id,
      source = relationship_from,
      target = relationship_to,
      type = relationship_type
    )
}

cytoscape_elements <- function(data, group) {
  lapply(seq_len(nrow(data)), function(i) {
    list(
      group = group,
      data = as.list(data[i, , drop = FALSE])
    )
  })
}

systemic_to_cytoscape <- function(x) {
  jsonlite::toJSON(c(
    cytoscape_elements(cytoscape_nodes(x), "nodes"),
    cytoscape_elements(cytoscape_edges(x), "edges")
  ), auto_unbox = TRUE, pretty = TRUE)
}

cytoscape_node_styles <- function(system) {
  types <- system$entityTypes

  lapply(seq_len(nrow(types)), function(i) {
    list(
      selector = sprintf(
        'node[type = "%s"]',
        types$entityType_id[[i]]
      ),
      style = list(
        "background-color" =
          types$entityType_aesthetics.fillcolor[[i]],
        "color" =
          types$entityType_aesthetics.fgcolor[[i]]
      )
    )
  })
}

systemic_to_cytoscape <- function(system) {
  list(
    elements = c(
      cytoscape_elements(cytoscape_nodes(system), "nodes"),
      cytoscape_elements(cytoscape_edges(system), "edges")
    ),
    style = c(
      cytoscape_default_styles(),
      cytoscape_node_styles(system),
      cytoscape_edge_styles(system)
    ),
    layout = list(
      name = "breadthfirst",
      directed = TRUE
    )
  )
}

cytoscape_default_styles <- function() {
  list(
    list(
      selector = "node",
      style = list(
        "label" = "data(label)",
        "shape" = "round-rectangle",
        "background-color" = "#ffffff",
        "border-color" = "#333333",
        "border-width" = 1,
        "color" = "#333333",
        "font-size" = 12,
        "text-valign" = "center",
        "text-halign" = "center",
        "text-wrap" = "wrap",
        "text-max-width" = 150,
        "width" = "label",
        "height" = "label",
        "padding" = 10
      )
    ),
    list(
      selector = "edge",
      style = list(
        "width" = 1.5,
        "line-color" = "#999999",
        "target-arrow-color" = "#999999",
        "target-arrow-shape" = "triangle",
        "curve-style" = "bezier",
        "arrow-scale" = 1
      )
    ),
    list(
      selector = "node:selected",
      style = list(
        "border-width" = 3,
        "overlay-opacity" = 0
      )
    ),
    list(
      selector = "edge:selected",
      style = list(
        "width" = 3,
        "overlay-opacity" = 0
      )
    )
  )
}

cytoscape_aesthetics <- function(data, prefix, mapping) {
  columns <- startsWith(names(data), prefix)

  aesthetics <- as.list(data[, columns, drop = FALSE])

  names(aesthetics) <- substring(
    names(aesthetics),
    nchar(prefix) + 1L
  )

  style <- list()

  for (name in names(mapping)) {
    value <- aesthetics[[name]]

    if (!is.null(value) && length(value) == 1L && !is.na(value)) {
      style[[mapping[[name]]]] <- value
    }
  }

  style
}


cytoscape_node_styles <- function(x) {
  types <- x$entityTypes

  lapply(seq_len(nrow(types)), function(i) {
    type <- types[i, ]

    list(
      selector = sprintf(
        'node[type = "%s"]',
        type$entityType_id
      ),
      style = cytoscape_aesthetics(
        type,
        prefix = "entityType_aesthetics.",
        mapping = c(
          fillcolor = "background-color",
          fgcolor   = "color",
          color     = "border-color",
          fontsize  = "font-size",
          fontname  = "font-family",
          penwidth  = "border-width"
        )
      )
    )
  })
}

cytoscape_edge_styles <- function(x) {
  types <- x$relationshipTypes

  lapply(seq_len(nrow(types)), function(i) {
    type <- types[i, ]

    style <- cytoscape_aesthetics(
      type,
      prefix = "relationshipType_aesthetics.",
      mapping = c(
        color    = "line-color",
        fgcolor  = "color",
        fontsize = "font-size",
        fontname = "font-family",
        penwidth = "width"
      )
    )

    style[["target-arrow-color"]] <- style[["line-color"]]

    list(
      selector = sprintf(
        'edge[type = "%s"]',
        type$relationshipType_id
      ),
      style = style
    )
  })
}

