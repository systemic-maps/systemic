test_that("the example has no problem", {
  x <- read_systemic(example_systemic())
  expect_equal(nrow(validate_systemic(x)), 0)
})

test_that("levels that are not defined are warnings", {
  x <- read_systemic(example_systemic())
  x$levels <- NULL
  problems <- validate_systemic(x)
  expect_equal(problems$severity, rep("warning", 8))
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

test_that("a relationship with the identifier of an entity is reported", {
  x <- new_systemic()
  x$entities <- list(list(entity_id = "a"), list(entity_id = "b"), list(entity_label = "no id"))
  x$relationships <- list(
    list(relationship_id = "a", relationship_from = "a", relationship_to = "b"),
    list(relationship_id = "r", relationship_from = "a", relationship_to = "b"),
    list(relationship_from = "a", relationship_to = "b")
  )
  problems <- validate_systemic(x)
  same <- problems[grepl("same identifier", problems$message), ]
  expect_equal(same$id, "a")
  expect_equal(same$section, "relationships")
  expect_equal(same$severity, "error")
  expect_length(cytoscape_edges(x), 1)
})
