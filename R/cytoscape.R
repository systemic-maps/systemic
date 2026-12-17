systemic_to_cytoscape <- function(x, template = default_systemplate()) {
  x <- with_systemplate(without_removed(x), template)
  background <- cytoscape_value(x$global_aesthetics$aesthetics_graph$bgcolor, "bgcolor")
  list(
    elements = c(cytoscape_nodes(x), cytoscape_edges(x)),
    # The last style that sets a property wins. This is the order of the standard.
    style = c(
      cytoscape_default_styles(background),
      cytoscape_global_styles(x, background),
      cytoscape_group_styles(x, "levels", "level", "level_aesthetics"),
      cytoscape_group_styles(x, "clusters", "cluster", "entity_cluster_aesthetics"),
      cytoscape_type_styles(x, "entityTypes", "node", node_aesthetics),
      cytoscape_type_styles(x, "relationshipTypes", "edge", edge_aesthetics),
      cytoscape_entity_styles(x),
      cytoscape_relationship_styles(x),
      cytoscape_selection_styles()
    ),
    background = background,
    curved = identical(x$global_aesthetics$aesthetics_graph$splines, "curved")
  )
}

as_text <- function(x) {
  if (is.atomic(x) && length(x) == 1L && !is.na(x)) as.character(x) else ""
}

# Items that cannot be drawn (no id, duplicated id, dangling relationship)
# are left out. validate_systemic() reports them.
cytoscape_nodes <- function(x) {
  ids <- item_ids(x, "entities")
  lapply(which(!is.na(ids) & !duplicated(ids)), function(i) {
    entity <- x$entities[[i]]
    label <- as_text(entity$entity_label)
    node <- list(
      group = "nodes",
      data = list(
        id = ids[[i]],
        label = if (nzchar(label)) label else ids[[i]],
        type = as_text(entity$entity_type),
        level = as_text(entity$entity_level),
        cluster = as_text(entity$entity_cluster)
      )
    )
    position <- entity$entity_layout
    if (is.numeric(position$x) && is.numeric(position$y)) {
      node$position <- list(x = position$x, y = position$y)
    }
    node
  })
}

cytoscape_edges <- function(x) {
  entities <- item_ids(x, "entities")
  ids <- item_ids(x, "relationships")
  drawable <- vapply(x$relationships, function(rel) {
    as_text(rel$relationship_from) %in% entities && as_text(rel$relationship_to) %in% entities
  }, logical(1))

  lapply(which(drawable & !is.na(ids) & !duplicated(ids) & !ids %in% entities), function(i) {
    relationship <- x$relationships[[i]]
    # The label of the type is for relationships that have none. An empty label
    # is one: it hides that of the type.
    label <- relationship$relationship_label
    if (is.null(label)) {
      type <- find_item(x, "relationshipTypes", relationship$relationship_type)
      label <- type$relationshipType_label
    }
    list(
      group = "edges",
      data = list(
        id = ids[[i]],
        source = relationship$relationship_from,
        target = relationship$relationship_to,
        label = as_text(label),
        type = as_text(relationship$relationship_type)
      )
    )
  })
}

# NULL when there is none.
find_item <- function(x, section, id) {
  index <- match(as_text(id), item_ids(x, section))
  if (!is.na(index)) x[[section]][[index]]
}

# SYSTEMIC aesthetics and their Cytoscape.js equivalent. They are Dot attributes,
# except that the standard has `pencolor` for all borders and lines.
node_aesthetics <- c(
  fillcolor = "background-color",
  fontcolor = "color",
  pencolor  = "border-color",
  shape     = "shape",
  fontsize  = "font-size",
  fontname  = "font-family",
  penwidth  = "border-width"
)

edge_aesthetics <- c(
  pencolor  = "line-color",
  fontcolor = "color",
  style     = "line-style",
  arrowhead = "target-arrow-shape",
  arrowtail = "source-arrow-shape",
  fontsize  = "font-size",
  fontname  = "font-family",
  penwidth  = "width"
)

# Values that Cytoscape.js names differently: those of Dot, and those of the
# SYSTEMplate. Others are used as is.
cytoscape_values <- list(
  shape = c(
    box = "rectangle", rect = "rectangle", square = "rectangle", oval = "ellipse",
    circle = "ellipse", "round rectangle" = "round-rectangle"
  ),
  arrow = c(
    normal = "triangle", arrow = "chevron", open = "chevron", dot = "circle", box = "square"
  )
)

cytoscape_value <- function(value, name) {
  known <- switch(name,
    shape = cytoscape_values$shape,
    arrowhead = ,
    arrowtail = cytoscape_values$arrow
  )
  value <- as_text(value)
  if (value %in% names(known)) return(known[[value]])
  # The font may not be on this computer.
  if (name == "fontname") return(paste0(value, ", Helvetica Neue, Helvetica, sans-serif"))
  # Cytoscape.js ignores colors that have an alpha channel: leave it out.
  sub("^(#[0-9a-fA-F]{6})[0-9a-fA-F]{2}$", "\\1", value)
}

cytoscape_aesthetics <- function(aesthetics, mapping) {
  if (!is_mapping(aesthetics)) return(list())
  values <- aesthetics[intersect(names(mapping), names(aesthetics))]
  values <- values[vapply(values, function(value) nzchar(as_text(value)), logical(1))]
  values <- Map(cytoscape_value, values, names(values))
  names(values) <- mapping[names(values)]
  if (!is.null(values[["line-color"]])) {
    values[["target-arrow-color"]] <- values[["line-color"]]
    values[["source-arrow-color"]] <- values[["line-color"]]
  }
  values
}

# Node styles always set the color of the text, to what is readable.
cytoscape_node_style <- function(x, aesthetics, style) {
  colors <- entity_colors(x, aesthetics)
  style[["color"]] <- readable_color(colors$text, colors$fill)
  style
}

# The template is in the global aesthetics here, see with_systemplate(). The text
# of relationships is on the background of the map.
cytoscape_global_styles <- function(x, background) {
  edge <- cytoscape_aesthetics(x$global_aesthetics$aesthetics_edge, edge_aesthetics)
  edge[["color"]] <- readable_color(edge[["color"]], background)
  styles <- list(
    list(
      selector = "node",
      style = cytoscape_node_style(
        x, NULL, cytoscape_aesthetics(x$global_aesthetics$aesthetics_node, node_aesthetics)
      )
    ),
    list(
      selector = "edge",
      style = edge
    )
  )
  Filter(function(style) length(style$style) > 0L, styles)
}

# For example node[type = "some_id"].
data_selector <- function(element, field, id) {
  sprintf('%s[%s = "%s"]', element, field, gsub('(["\\\\])', "\\\\\\1", id))
}

# Entities of a level or of a cluster. The color of their text also depends on
# their type, see cytoscape_entity_styles().
cytoscape_group_styles <- function(x, section, data, field) {
  ids <- item_ids(x, section)
  styles <- lapply(which(!is.na(ids)), function(i) {
    list(
      selector = data_selector("node", data, ids[[i]]),
      style = cytoscape_aesthetics(x[[section]][[i]][[field]], node_aesthetics)
    )
  })
  Filter(function(style) length(style$style) > 0L, styles)
}

# What an entity sets itself. Its text must be readable on its fill, and each can
# come from another place: if one is not from the type, the color is found here.
cytoscape_entity_styles <- function(x) {
  ids <- item_ids(x, "entities")
  styles <- lapply(which(!is.na(ids) & !duplicated(ids)), function(i) {
    entity <- x$entities[[i]]
    own <- entity$entity_aesthetics
    type <- find_item(x, "entityTypes", entity$entity_type)$entityType_aesthetics
    cluster <- find_item(x, "clusters", entity$entity_cluster)$entity_cluster_aesthetics
    level <- find_item(x, "levels", entity$entity_level)$level_aesthetics

    style <- cytoscape_aesthetics(own, node_aesthetics)
    set <- unlist(lapply(list(own, cluster, level), function(aesthetics) {
      names(cytoscape_aesthetics(aesthetics, node_aesthetics))
    }))
    if (any(c("background-color", "color") %in% set)) {
      colors <- entity_colors(x, own, type, cluster, level)
      style[["color"]] <- readable_color(colors$text, colors$fill)
    }
    list(selector = data_selector("node", "id", ids[[i]]), style = style)
  })
  Filter(function(style) length(style$style) > 0L, styles)
}

cytoscape_relationship_styles <- function(x) {
  ids <- item_ids(x, "relationships")
  styles <- lapply(which(!is.na(ids) & !duplicated(ids)), function(i) {
    list(
      selector = data_selector("edge", "id", ids[[i]]),
      style = cytoscape_aesthetics(x$relationships[[i]]$relationship_aesthetics, edge_aesthetics)
    )
  })
  Filter(function(style) length(style$style) > 0L, styles)
}

cytoscape_type_styles <- function(x, section, element, mapping) {
  field <- paste0(item_prefixes[[section]], "_aesthetics")
  ids <- item_ids(x, section)
  styles <- lapply(which(!is.na(ids)), function(i) {
    aesthetics <- x[[section]][[i]][[field]]
    style <- cytoscape_aesthetics(aesthetics, mapping)
    if (element == "node") style <- cytoscape_node_style(x, aesthetics, style)
    list(
      selector = data_selector(element, "type", ids[[i]]),
      style = style
    )
  })
  Filter(function(style) length(style$style) > 0L, styles)
}

# What a template cannot say.
cytoscape_default_styles <- function(background) {
  list(
    list(
      selector = "node",
      style = list(
        "label" = "data(label)",
        "text-valign" = "center",
        "text-halign" = "center",
        "text-wrap" = "wrap",
        "text-max-width" = 115,
        "width" = 170,
        "height" = 90
      )
    ),
    list(
      selector = "edge[label]",
      style = list(
        "label" = "data(label)",
        "text-background-color" = background,
        "text-background-opacity" = 1,
        "text-background-padding" = 2
      )
    ),
    list(
      selector = "edge",
      style = list(
        "curve-style" = "bezier",
        "arrow-scale" = 1.2
      )
    )
  )
}

# Selection and connection styles come last, so that they always show.
cytoscape_selection_styles <- function() {
  accent <- "#e8590c"
  list(
    list(
      selector = "node:selected, node.eh-source, node.eh-target",
      style = list("border-width" = 4, "border-color" = accent)
    ),
    list(
      selector = "edge:selected, edge.eh-preview, edge.eh-ghost-edge",
      style = list(
        "width" = 4, "line-color" = accent, "target-arrow-color" = accent
      )
    ),
    list(
      selector = "node.eh-ghost",
      style = list("label" = "", "width" = 1, "height" = 1, "opacity" = 0)
    ),
    list(
      selector = "edge.eh-ghost-edge.eh-preview-active",
      style = list("opacity" = 0)
    )
  )
}
