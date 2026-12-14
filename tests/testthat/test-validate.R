test_that("the example only has undefined levels", {
  problems <- validate_systemic(read_systemic(example_systemic()))
  expect_setequal(problems$severity, "warning")
  expect_match(problems$message, "entity_level", all = TRUE)
})

test_that("identifier and reference problems are reported, and not drawn", {
  x <- new_systemic()
  x$entities <- list(
    list(entity_id = "a"), list(entity_id = "a"), list(entity_id = "1 b"),
    list(entity_label = "no id")
  )
  x$relationships <- list(
    list(relationship_id = "r1", relationship_from = "a", relationship_to = "gone"),
    list(relationship_id = "r2", relationship_from = "a")
  )
  problems <- validate_systemic(x)
  expect_equal(sum(problems$severity == "error"), 5)
  expect_length(cytoscape_nodes(x), 2)
  expect_length(cytoscape_edges(x), 0)
})
