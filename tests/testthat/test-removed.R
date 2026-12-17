id <- "loneliness_86796mcc"
initial <- read_systemic(example_systemic())

test_that("a removed entity stays in the file, and out of the map with its relationships", {
  x <- mark_removed(initial, "entities", id, initial)
  expect_length(x$entities, 8)
  expect_identical(x$relationships, initial$relationships)
  expect_equal(get_at(x, c("entities", id))$entity_status, "removed")

  expect_equal(unname(count_items(x)), c(7, 0))
  expect_length(systemic_to_cytoscape(x)$elements, 7)
  expect_equal(
    format_changes(count_changes(initial, x)), "1 entity removed, 7 relationships removed"
  )
  expect_equal(sum(validate_systemic(x)$severity == "error"), 0)

  # Its identifier is not given to another entity.
  x <- add_entity(initial, list(x = 0, y = 0))$x
  x <- mark_removed(x, "entities", "entity_01", x)
  expect_equal(add_entity(x, list(x = 0, y = 0))$id, "entity_02")

  file <- withr::local_tempfile(fileext = ".systemic")
  write_systemic(x, file)
  expect_identical(read_systemic(file), x)
})

test_that("what is not in the last version is deleted", {
  x <- add_entity(initial, list(x = 0, y = 0))$x
  expect_identical(mark_removed(x, "entities", "entity_01", initial), initial)
  expect_identical(mark_removed(x, "entities", "entity_01", NULL), initial)
})

test_that("restoring undoes the removal", {
  with_status <- "employment_opportunities_86797rz1"
  for (item in list(c("entities", id), c("entities", with_status), c("relationships", "rel_01"))) {
    x <- mark_removed(initial, item[[1]], item[[2]], initial)
    expect_identical(restore_item(x, item[[1]], item[[2]], initial), initial)
  }

  # It was removed in an earlier version.
  removed <- mark_removed(initial, "entities", id, initial)
  x <- restore_item(removed, "entities", id, removed)
  expect_equal(get_at(x, c("entities", id))$entity_status, "updated")
  expect_equal(
    format_changes(count_changes(removed, x)), "1 entity restored, 7 relationships restored"
  )
  changes <- list_changes(removed, x)
  expect_length(changes, 1)
  expect_equal(changes[[1]]$change, "restored")
  expect_length(changes[[1]]$connected, 7)
})

test_that("a relationship removed on its own does not come back with its entity", {
  x <- mark_removed(initial, "relationships", "rel_01", initial)
  x <- mark_removed(x, "entities", id, initial)
  expect_equal(vapply(list_removed(x, list(), new_draft()), `[[`, "", "id"), id)
  x <- restore_item(x, "entities", id, initial)
  expect_length(without_removed(x)$relationships, 6)
  expect_equal(vapply(list_removed(x, list(), new_draft()), `[[`, "", "id"), "rel_01")
})

test_that("deleting what was removed is a change", {
  removed <- mark_removed(initial, "entities", id, initial)
  changes <- count_changes(removed, delete_item(removed, "entities", id))
  expect_true(has_changes(changes))
  expect_equal(format_changes(changes), "1 removed item deleted permanently")
})

test_that("items are removed, restored and deleted in the editor", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    session$setInputs(map_remove = id, remove_reason = "Too broad", confirm_remove = 1)
    expect_equal(output$size, "7 entities, 0 relationships")
    session$setInputs(version_record = "Less")
    expect_match(output$removed_title$html, "1")
    expect_match(output$removed$html, "Too broad")
    expect_match(output$removed$html, "To share the map without them")
    expect_equal(list_removed(map(), versions(), draft())[[1]]$reason, "Too broad")

    session$setInputs(item_restore = list(section = "entities", id = id))
    expect_equal(output$size, "8 entities, 7 relationships")
    expect_equal(selected()$id, id)
    expect_match(output$history$html, "With its 7 relationships")
    session$setInputs(version_record = "More")
    expect_match(output$removed$html, "Nothing is removed")

    session$setInputs(map_remove = id, remove_reason = "", confirm_remove = 2)
    session$setInputs(item_delete = list(section = "entities", id = id))
    expect_length(map()$entities, 8)
    session$setInputs(confirm_delete = 1)
    expect_length(map()$entities, 7)
    expect_length(map()$relationships, 0)

    # What is not removed cannot be deleted this way.
    session$setInputs(item_delete = list(section = "entities", id = "literacy_86798xl7"))
    session$setInputs(confirm_delete = 2)
    expect_length(map()$entities, 7)

    # The status can be edited as any other field.
    session$setInputs(map_select = "literacy_86798xl7")
    session$setInputs(field_add = list(
      path = list("entities", "literacy_86798xl7"), field = "entity_status", value = "removed"
    ))
    expect_null(selected())
    expect_equal(output$size, "6 entities, 0 relationships")
  })
})

test_that("an entity can be restored without its relationships", {
  x <- mark_removed(initial, "entities", id, initial)
  expect_length(list_removed(x, list(), new_draft())[[1]]$connected, 7)

  # They were in the last version: this removes them.
  alone <- restore_item(x, "entities", id, initial, alone = TRUE)
  expect_equal(unname(count_items(alone)), c(8, 0))
  expect_equal(format_changes(count_changes(initial, alone)), "7 relationships removed")
  removed <- list_removed(alone, list(), new_draft())
  expect_equal(unique(vapply(removed, `[[`, "", "section")), "relationships")
  expect_length(removed, 7)
  expect_length(without_removed(restore_item(alone, "relationships", "rel_01", initial))$relationships, 1)

  # They were removed with it before: only the entity comes back.
  alone <- restore_item(x, "entities", id, x, alone = TRUE)
  expect_equal(format_changes(count_changes(x, alone)), "1 entity restored")

  # What would not come back is not counted.
  x <- mark_removed(x, "entities", "literacy_86798xl7", initial)
  expect_equal(lengths(lapply(list_removed(x, list(), new_draft()), `[[`, "connected")), c(6, 0))

  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en", map_remove = id, confirm_remove = 1)
    expect_match(output$removed$html, "Restore alone")
    session$setInputs(item_restore = list(section = "entities", id = id, alone = TRUE))
    expect_equal(output$size, "8 entities, 0 relationships")
  })
})
