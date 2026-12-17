systemic_to_cytoscape <- function(x) {
  list(
    elements = c(cytoscape_nodes(x), cytoscape_edges(x)),
    style = c(
      cytoscape_default_styles(),
      cytoscape_global_styles(x),
      cytoscape_type_styles(x, "entityTypes", "node", node_aesthetics),
      cytoscape_type_styles(x, "relationshipTypes", "edge", edge_aesthetics),
      cytoscape_selection_styles()
    ),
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
        type = as_text(entity$entity_type)
      )
    )
    position <- entity$entity_position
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
    list(
      group = "edges",
      data = list(
        id = ids[[i]],
        source = relationship$relationship_from,
        target = relationship$relationship_to,
        label = as_text(relationship$relationship_label),
        type = as_text(relationship$relationship_type)
      )
    )
  })
}

# SYSTEMIC aesthetics (Dot attributes) and their Cytoscape.js equivalent.
node_aesthetics <- c(
  fillcolor = "background-color",
  fgcolor   = "color",
  color     = "border-color",
  shape     = "shape",
  fontsize  = "font-size",
  fontname  = "font-family",
  penwidth  = "border-width"
)

edge_aesthetics <- c(
  color    = "line-color",
  fgcolor  = "color",
  style    = "line-style",
  arrowhead = "target-arrow-shape",
  arrowtail = "source-arrow-shape",
  fontsize = "font-size",
  fontname = "font-family",
  penwidth = "width"
)

# The draft of the standard and the SYSTEMplate have other names for the same
# things. The name that a map uses is kept when it is edited.
aesthetic_aliases <- c(fgcolor = "fontcolor", color = "pencolor")

# Which name `aesthetics` use for `name`: the one that has a value, or else one
# that is there without a value.
aesthetic_name <- function(aesthetics, name) {
  if (!is_mapping(aesthetics)) return(name)
  known <- c(name, aesthetic_aliases[names(aesthetic_aliases) == name])
  present <- unname(known[known %in% names(aesthetics)])
  set <- present[vapply(present, function(name) nzchar(as_text(aesthetics[[name]])), logical(1))]
  c(set, present, name)[[1]]
}

get_aesthetic <- function(aesthetics, name) {
  if (is_mapping(aesthetics)) aesthetics[[aesthetic_name(aesthetics, name)]]
}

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
  # Cytoscape.js ignores colors that have an alpha channel: leave it out.
  sub("^(#[0-9a-fA-F]{6})[0-9a-fA-F]{2}$", "\\1", value)
}

cytoscape_aesthetics <- function(aesthetics, mapping) {
  if (!is_mapping(aesthetics)) return(list())
  values <- lapply(stats::setNames(nm = names(mapping)), get_aesthetic, aesthetics = aesthetics)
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

cytoscape_global_styles <- function(x) {
  styles <- list(
    list(
      selector = "node",
      style = cytoscape_node_style(
        x, NULL, cytoscape_aesthetics(x$global_aesthetics$aesthetics_node, node_aesthetics)
      )
    ),
    list(
      selector = "edge",
      style = cytoscape_aesthetics(x$global_aesthetics$aesthetics_edge, edge_aesthetics)
    )
  )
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
      selector = sprintf('%s[type = "%s"]', element, gsub('(["\\\\])', "\\\\\\1", ids[[i]])),
      style = style
    )
  })
  Filter(function(style) length(style$style) > 0L, styles)
}

cytoscape_default_styles <- function() {
  list(
    list(
      selector = "node",
      style = list(
        "label" = "data(label)",
        "shape" = "hexagon",
        "background-color" = "#ffffff",
        "border-color" = "#333333",
        "border-width" = 1,
        "color" = "#333333",
        "font-size" = 13,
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
        "font-size" = 11,
        "text-background-color" = "#f8f9fa",
        "text-background-opacity" = 1,
        "text-background-padding" = 2
      )
    ),
    list(
      selector = "edge",
      style = list(
        "width" = 2,
        "line-color" = "#777777",
        "target-arrow-color" = "#777777",
        "target-arrow-shape" = "triangle",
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
