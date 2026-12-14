example <- function() read_systemic(example_systemic())

test_that("fields are set, added and removed", {
  x <- example()
  id <- "loneliness_86796mcc"
  x <- set_field(x, c("entities", id), "entity_label", "Loneliness")
  x <- set_field(x, c("entities", id), "my_field", list(a = 1L, b = list("x")))
  expect_equal(get_at(x, c("entities", id))$entity_label, "Loneliness")
  expect_equal(get_at(x, c("entities", id, "my_field"))$a, 1L)

  x <- set_field(x, c("entities", id), "my_field", NULL)
  expect_true("my_field" %in% names(get_at(x, c("entities", id))))
  x <- set_field(x, c("entities", id), "my_field", NULL, remove = TRUE)
  expect_false("my_field" %in% names(get_at(x, c("entities", id))))

  x <- set_field(x, "metadata", "project_title", "Other")
  expect_equal(x$metadata$project_title, "Other")
  expect_s3_class(x, "systemic")
  expect_error(set_field(x, c("entities", "nope"), "a", 1), "no \"nope\"")
})

test_that("nested mappings are created when missing", {
  x <- new_systemic()
  x$entityTypes[[1]]$entityType_aesthetics <- NULL
  path <- c("entityTypes", "entity", "entityType_aesthetics")
  x <- set_field(x, path, "fillcolor", "#ffffff")
  expect_equal(get_at(x, path), list(fillcolor = "#ffffff"))
})

test_that("entities and relationships are added and removed", {
  added <- add_entity(example(), list(x = 10.123, y = 20))
  x <- added$x
  expect_equal(get_at(x, c("entities", added$id))$entity_position, list(x = 10.1, y = 20))

  rel <- add_relationship(x, added$id, "loneliness_86796mcc")
  expect_equal(rel$id, "rel_08")
  expect_error(add_relationship(x, added$id, "nope"))

  x <- remove_item(rel$x, "entities", added$id)
  expect_identical(x, example())

  x <- remove_item(example(), "entities", "loneliness_86796mcc")
  expect_length(x$entities, 7)
  expect_length(x$relationships, 0)
})

test_that("an empty map can be edited", {
  x <- new_systemic()
  expect_equal(nrow(validate_systemic(x)), 0)
  expect_length(systemic_to_cytoscape(x)$elements, 0)
  added <- add_entity(x, list(x = 0, y = 0))
  expect_length(systemic_to_cytoscape(added$x)$elements, 1)
})

test_that("positions are stored with entities and drawn", {
  x <- set_positions(example(), list(loneliness_86796mcc = list(x = 1, y = 2)))
  expect_equal(x$entities[[1]]$entity_position, list(x = 1, y = 2))
  nodes <- cytoscape_nodes(x)
  expect_equal(nodes[[1]]$position, list(x = 1, y = 2))
  expect_null(nodes[[2]]$position)
})
