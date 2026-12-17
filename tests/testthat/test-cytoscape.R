test_that("aesthetics are drawn with the names of Dot or of the SYSTEMplate", {
  edge <- function(...) cytoscape_aesthetics(list(...), edge_aesthetics)
  expect_equal(edge(arrowhead = "box", style = "dashed")[["target-arrow-shape"]], "square")
  expect_equal(edge(arrowhead = "square")[["target-arrow-shape"]], "square")
  expect_equal(edge(arrowhead = "normal")[["target-arrow-shape"]], "triangle")
  expect_equal(edge(style = "dashed")[["line-style"]], "dashed")
  expect_equal(edge(pencolor = "red")[["target-arrow-color"]], "red")

  node <- function(...) cytoscape_aesthetics(list(...), node_aesthetics)
  expect_equal(node(shape = "round rectangle")$shape, "round-rectangle")
  expect_equal(node(shape = "hexagon")$shape, "hexagon")
  expect_equal(node(fillcolor = "#11223344")[["background-color"]], "#112233")
  expect_equal(node(pencolor = "red", fontcolor = "blue"), list(color = "blue", "border-color" = "red"))
})

test_that("relationships are curved when the map asks for it", {
  x <- read_systemic(example_systemic())
  expect_false(systemic_to_cytoscape(x)$curved)
  x <- set_field(x, c("global_aesthetics", "aesthetics_graph"), "splines", "curved")
  expect_true(systemic_to_cytoscape(x)$curved)
})

# What is drawn for an element, from the styles in their order.
drawn <- function(x, id) {
  drawing <- systemic_to_cytoscape(x)
  element <- Filter(function(element) element$data$id == id, drawing$elements)[[1]]
  kind <- if (element$group == "nodes") "node" else "edge"
  selectors <- c(kind, vapply(names(element$data), function(field) {
    data_selector(kind, field, element$data[[field]])
  }, ""))
  styles <- Filter(function(style) style$selector %in% selectors, drawing$style)
  Reduce(utils::modifyList, lapply(styles, `[[`, "style"))
}

layered <- function() {
  x <- new_systemic()
  x$levels <- list(list(level_id = "l", level_aesthetics = list(
    pencolor = "#000001", shape = "diamond", penwidth = 5, fontsize = 20
  )))
  x$clusters <- list(list(cluster_id = "c", entity_cluster_aesthetics = list(
    pencolor = "#000002", shape = "octagon", penwidth = 6
  )))
  x$entityTypes[[1]]$entityType_aesthetics <- list(pencolor = "#000003", shape = "triangle")
  x$entities <- list(
    list(
      entity_id = "a", entity_type = "entity", entity_level = "l", entity_cluster = "c",
      entity_aesthetics = list(pencolor = "#000004", shape = NULL)
    ),
    list(entity_id = "b", entity_type = "entity", entity_level = "undefined")
  )
  x$relationships <- list(
    list(
      relationship_id = "r", relationship_from = "a", relationship_to = "b",
      relationship_type = "causal", relationship_aesthetics = list(pencolor = "red")
    ),
    list(
      relationship_id = "s", relationship_from = "b", relationship_to = "a",
      relationship_type = "causal"
    )
  )
  x
}

test_that("aesthetics have the precedence of the standard", {
  a <- drawn(layered(), "a")
  expect_equal(a[["border-color"]], "#000004") # itself
  expect_equal(a$shape, "triangle")            # type: null is inherited
  expect_equal(a[["border-width"]], "6")        # cluster
  expect_equal(a[["font-size"]], "20")          # level
  b <- drawn(layered(), "b")
  expect_equal(b[["border-color"]], "#000003")
  expect_equal(b[["border-width"]], "1")

  expect_equal(drawn(layered(), "r")[c("line-color", "target-arrow-color")],
    list("line-color" = "red", "target-arrow-color" = "red"))
  expect_equal(drawn(layered(), "s")[["line-color"]], "#555555")
})

test_that("text is readable when its color and the fill come from different places", {
  x <- layered()
  x$entityTypes[[1]]$entityType_aesthetics <- list(fontcolor = "#222222")
  expect_equal(drawn(x, "a")$color, "#222222")
  x$levels[[1]]$level_aesthetics$fillcolor <- "#111111"
  expect_equal(drawn(x, "a")$color, "#ffffff")
  expect_equal(drawn(x, "b")$color, "#222222")
  x$entities[[1]]$entity_aesthetics$fillcolor <- "#ffffff"
  expect_equal(drawn(x, "a")$color, "#222222")
  x$entities[[1]]$entity_aesthetics$fontcolor <- "#000055"
  expect_equal(drawn(x, "a")$color, "#000055")
})

test_that("a relationship without a label has the one of its type", {
  x <- layered()
  x$relationshipTypes[[1]]$relationshipType_label <- "causes"
  label <- function(x) cytoscape_edges(x)[[1]]$data$label
  expect_equal(label(x), "causes")
  x$relationships[[1]]["relationship_label"] <- list(NULL)
  expect_equal(label(x), "causes")
  x$relationships[[1]]$relationship_label <- "own"
  expect_equal(label(x), "own")
  x$relationships[[1]]$relationship_label <- ""
  expect_equal(label(x), "")
  x$relationships[[1]]$relationship_label <- NULL
  x$relationships[[1]]$relationship_type <- "undefined"
  expect_equal(label(x), "")
})
