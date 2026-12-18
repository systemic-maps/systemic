id <- "loneliness_86796mcc"
initial <- read_systemic(example_systemic())
example_document <- function() read_document(example_systemic())

# A map of the user, to tell from the example.
own_document <- function() {
  x <- new_systemic()
  for (i in 1:3) x <- add_entity(x, list(x = i, y = 0))$x
  x <- add_relationship(x, "entity_01", "entity_02")$x
  record_version(list(map = x, versions = list(), name = "own.systemic"), "Own")
}

test_that("the map is edited from the inputs sent by the canvas and the forms", {
  server <- app_server(example_document)
  shiny::testServer(server, {
    session$setInputs(map_ready = "en")

    session$setInputs(map_add_entity = list(x = 1, y = 2))
    expect_equal(selected(), list(section = "entities", id = "entity_01"))

    session$setInputs(map_connect = list(from = "entity_01", to = id))
    expect_equal(selected(), list(section = "relationships", id = "rel_08"))

    path <- list("entities", "entity_01")
    session$setInputs(field_edit = list(
      path = path, field = "entity_label", kind = "text", value = "Trust"
    ))
    session$setInputs(field_add = list(path = path, field = "strength", value = "[1, b]"))
    entity <- get_at(map(), c("entities", "entity_01"))
    expect_equal(entity$entity_label, "Trust")
    expect_equal(entity$strength, list(1L, "b"))

    session$setInputs(map_remove = "entity_01")
    expect_length(map()$entities, 9)
    session$setInputs(confirm_remove = 1)
    expect_identical(map(), initial)

    file <- output$export
    expect_equal(basename(file), "loneliness.systemic")
    expect_identical(read_systemic(file), initial)
  })
})

test_that("bad input changes nothing and does not end the session", {
  shiny::testServer(app_server(example_document), {
    session$setInputs(map_ready = "en")
    path <- list("entities", id)
    session$setInputs(field_add = list(path = path, field = "a", value = "{["))
    session$setInputs(field_add = list(path = path, field = "", value = "1"))
    session$setInputs(field_add = list(path = path, field = "entity_label", value = "1"))
    session$setInputs(type_add = list(section = "entityTypes", id = "not valid"))
    session$setInputs(field_edit = list(
      path = list("entities", "gone"), field = "a", kind = "text", value = "1"
    ))
    session$setInputs(open_file = list(datapath = "missing", name = "missing"))
    expect_identical(map(), initial)
  })
})

test_that("versions are recorded and restored", {
  shiny::testServer(app_server(example_document), {
    session$setInputs(map_ready = "en")
    session$setInputs(map_placed = list(loneliness_86796mcc = list(x = 1, y = 1)))
    expect_identical(map(), recorded())

    session$setInputs(map_remove = id)
    session$setInputs(confirm_remove = 1)
    session$setInputs(version_restore = "1")
    expect_identical(map(), initial)
    expect_equal(
      vapply(versions(), `[[`, "", "message"),
      c("Opened example.systemic", "Before restoring version 1", "Restored version 1")
    )

    session$setInputs(map_add_entity = list(x = 1, y = 2))
    saved <- read_document(output$save_sysmap)
    expect_length(saved$versions, 4)
    expect_identical(saved$map, map())
  })
})

test_that("unsaved changes are known, and not lost without asking", {
  shiny::testServer(app_server(example_document), {
    session$setInputs(map_ready = "en")
    session$setInputs(map_placed = list(loneliness_86796mcc = list(x = 1, y = 1)))
    expect_false(unsaved())

    session$setInputs(map_remove = id, confirm_remove = 1)
    expect_true(unsaved())
    session$setInputs(example_loneliness = 1)
    expect_length(without_removed(map())$entities, 7)

    output$export
    expect_false(unsaved())
    session$setInputs(version_record = "a")
    expect_true(unsaved())
    output$export
    expect_true(unsaved())
    output$save_sysmap
    expect_false(unsaved())

    session$setInputs(map_remove = "literacy_86798xl7", confirm_remove = 2)
    session$setInputs(new_map = 1)
    expect_length(without_removed(map())$entities, 6)
    session$setInputs(confirm_open = 1)
    expect_length(map()$entities, 0)
    expect_false(unsaved())

    session$setInputs(example_loneliness = 2)
    expect_length(map()$relationships, 7)
  })
})

test_that("the status bar says what is not saved", {
  shiny::testServer(app_server(example_document), {
    session$setInputs(map_ready = "en")
    expect_match(output$status$html, "example.systemic")
    expect_match(output$status$html, "No unsaved changes")
    expect_equal(output$size, "8 entities, 7 relationships")

    session$setInputs(map_remove = id, confirm_remove = 1)
    expect_match(output$status$html, "Unsaved changes: 1 entity removed, 7 relationships removed")
    expect_equal(output$size, "7 entities, 0 relationships")

    session$setInputs(version_record = "a")
    output$export
    session$flushReact()
    expect_match(output$status$html, "loneliness.systemic, saved at [0-9]{2}:[0-9]{2}")
    expect_match(output$status$html, "Unsaved changes: 1 version not saved with history")

    output$save_sysmap
    session$flushReact()
    expect_match(output$status$html, "loneliness.sysmap, saved at")
    expect_match(output$status$html, "No unsaved changes")

    skip_if_not_translated()
    session$setInputs(language = "nl")
    expect_match(output$status$html, "Geen niet-opgeslagen wijzigingen")
    session$setInputs(new_map = 1)
    expect_match(output$status$html, "Nieuwe kaart")
  })
})

test_that("ending the tour brings back what was open, own map or empty", {
  for (open in list(own_document, new_document)) {
    shiny::testServer(app_server(open), {
      session$setInputs(map_ready = "en", map_remove = "entity_01", confirm_remove = 1)
      own <- list(map(), versions(), saved(), unsaved())
      session$setInputs(tour_start = 1)
      expect_length(map()$entities, 8)
      session$setInputs(tour_end = 1)
      expect_identical(list(map(), versions(), saved(), unsaved()), own)
      expect_null(set_aside())
    })
  }
})

test_that("ending the tour asks first when the example was changed", {
  shiny::testServer(app_server(new_document), {
    session$setInputs(map_ready = "en", tour_start = 1)
    session$setInputs(map_remove = id, confirm_remove = 1, tour_end = 1)
    expect_length(without_removed(map())$entities, 7)
    session$setInputs(confirm_open = 1)
    expect_length(map()$entities, 0)
  })
})

test_that("opening a map during the tour does not lose the user's own", {
  shiny::testServer(app_server(own_document), {
    session$setInputs(map_ready = "en", map_remove = "entity_01", confirm_remove = 1)
    own <- map()
    session$setInputs(tour_start = 1, new_map = 1)
    # Nothing happens until the question is answered.
    expect_identical(set_aside()$map, own)
    expect_length(map()$entities, 8)
    session$setInputs(confirm_open = 1)
    expect_length(map()$entities, 0)
    expect_null(set_aside())
  })
})

test_that("the tour points at items of the example", {
  x <- read_systemic(example_systemic())
  items <- unlist(lapply(tour_steps(TRUE), `[[`, "item"))
  expect_in(items, c(item_ids(x, "entities"), item_ids(x, "relationships")))
})

test_that("the tour opens types of the example", {
  x <- read_systemic(example_systemic())
  parts <- unlist(lapply(tour_steps(TRUE), `[[`, "open"))
  types <- c(
    paste("entityTypes", item_ids(x, "entityTypes")),
    paste("relationshipTypes", item_ids(x, "relationshipTypes"))
  )
  expect_in(parts, c("entityTypes", "relationshipTypes", types))
})
