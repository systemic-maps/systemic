id <- "loneliness_86796mcc"
initial <- read_systemic(example_systemic())
example_document <- function() read_document(example_systemic())

test_that("the map is edited from the inputs sent by the canvas and the forms", {
  server <- app_server(example_document())
  shiny::testServer(server, {
    session$setInputs(map_ready = TRUE)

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
  shiny::testServer(app_server(example_document()), {
    session$setInputs(map_ready = TRUE)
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
  shiny::testServer(app_server(example_document()), {
    session$setInputs(map_ready = TRUE)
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
