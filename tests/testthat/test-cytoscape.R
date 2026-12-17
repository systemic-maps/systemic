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
