test_that("aesthetics are drawn with the names of Dot or of the SYSTEMplate", {
  edge <- function(...) cytoscape_aesthetics(list(...), edge_aesthetics)
  expect_equal(edge(arrowhead = "box", style = "dashed")[["target-arrow-shape"]], "square")
  expect_equal(edge(arrowhead = "square")[["target-arrow-shape"]], "square")
  expect_equal(edge(arrowhead = "normal")[["target-arrow-shape"]], "triangle")
  expect_equal(edge(style = "dashed")[["line-style"]], "dashed")
  expect_equal(edge(color = "red")[["target-arrow-color"]], "red")

  node <- function(...) cytoscape_aesthetics(list(...), node_aesthetics)
  expect_equal(node(shape = "round rectangle")$shape, "round-rectangle")
  expect_equal(node(shape = "hexagon")$shape, "hexagon")
  expect_equal(node(fillcolor = "#11223344")[["background-color"]], "#112233")
})

test_that("relationships are curved when the map asks for it", {
  x <- read_systemic(example_systemic())
  expect_false(systemic_to_cytoscape(x)$curved)
  x <- set_field(x, c("global_aesthetics", "aesthetics_graph"), "splines", "curved")
  expect_true(systemic_to_cytoscape(x)$curved)
})

test_that("colors can have the names of the standard, or ours", {
  node <- function(...) cytoscape_aesthetics(list(...), node_aesthetics)
  edge <- function(...) cytoscape_aesthetics(list(...), edge_aesthetics)
  expect_identical(node(pencolor = "red", fontcolor = "blue"), node(color = "red", fgcolor = "blue"))
  expect_identical(edge(pencolor = "red", fontcolor = "blue"), edge(color = "red", fgcolor = "blue"))
  expect_equal(edge(pencolor = "red")[["target-arrow-color"]], "red")

  # One that has no value does not hide the other. Ours is used if both have one.
  expect_equal(edge(color = NULL, pencolor = "red")[["line-color"]], "red")
  expect_equal(edge(pencolor = "red", color = "blue")[["line-color"]], "blue")
  expect_equal(aesthetic_name(list(pencolor = NULL), "color"), "pencolor")
  expect_equal(aesthetic_name(list(), "color"), "color")
  expect_equal(aesthetic_name(NULL, "color"), "color")
})

test_that("the text of a map that uses the names of the standard is readable", {
  x <- new_systemic()
  x$global_aesthetics$aesthetics_node <- list(fontcolor = "white", pencolor = "red")
  x$entityTypes[[1]]$entityType_aesthetics <- list(fillcolor = "#443399", fontcolor = "black")
  expect_equal(cytoscape_global_styles(x)[[1]]$style[["border-color"]], "red")
  expect_equal(entity_colors(x)$text, "white")
  styles <- cytoscape_type_styles(x, "entityTypes", "node", node_aesthetics)
  expect_equal(styles[[1]]$style$color, "#ffffff")
})

test_that("the form edits the name that the map uses", {
  x <- new_systemic()
  x$entityTypes[[1]]$entityType_aesthetics <- list(fontcolor = "#112233", fillcolor = "#ffffff")
  html <- as.character(types_form(x))
  expect_match(html, 'data-field="fontcolor"[^>]*value="#112233"')
  # The border is not set: it is added with our name.
  expect_match(html, 'data-field="color"')
  expect_no_match(html, "pencolor")
})
