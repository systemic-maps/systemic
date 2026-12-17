id <- "loneliness_86796mcc"
initial <- read_systemic(example_systemic())

explained <- function() {
  doc <- read_document(example_systemic())
  doc$map <- add_entity(doc$map, list(x = 0, y = 0), label = "Trust")$x
  doc$map <- delete_item(doc$map, "entities", id)
  reasons <- set_reason(list(), "entities", "entity_01", "added", "Raised by Zoë:\ntwice")
  reasons <- set_reason(reasons, "entities", id, "removed", " Too \"broad\" ")
  record_version(doc, "Workshop", reasons = reasons)
}

test_that("reasons survive a round trip", {
  doc <- explained()
  reasons <- doc$versions[[2]]$reasons
  expect_equal(vapply(reasons, `[[`, "", "reason"), c("Raised by Zoë:\ntwice", "Too \"broad\""))
  # The label of what was removed is in the previous version.
  expect_equal(vapply(reasons, `[[`, "", "label"), c("Trust", "A person's experienced loneliness"))

  file <- withr::local_tempfile(fileext = ".sysmap")
  write_sysmap(doc, file)
  expect_identical(read_document(file)$versions, doc$versions)
})

# Writes `doc` with another history/index.yml.
with_index <- function(doc, change, file) {
  write_sysmap(doc, file)
  dir <- withr::local_tempdir()
  utils::unzip(file, exdir = dir)
  index <- file.path(dir, "history/index.yml")
  writeLines(yaml_format(change(yaml_parse(readLines(index)))), index)
  unlink(file)
  zip::zip(file, list.files(dir, recursive = TRUE), root = dir)
  file
}

test_that("files of version 0.1 can be read, those of a newer version cannot", {
  path <- withr::local_tempfile(fileext = ".sysmap")
  doc <- explained()
  file <- with_index(doc, function(index) {
    index$sysmap_version <- "0.1"
    index$versions <- lapply(index$versions, function(version) version[names(version) != "reasons"])
    index
  }, path)
  old <- read_document(file)
  expect_identical(old$map, doc$map)
  expect_equal(lapply(old$versions, `[[`, "reasons"), list(list(), list()))

  newer <- function(index) utils::modifyList(index, list(sysmap_version = "0.10"))
  expect_error(read_document(with_index(doc, newer, path)), "newer version of systemic")
  none <- function(index) index["versions"]
  expect_error(read_document(with_index(doc, none, path)), "not a valid .sysmap")
})

test_that("malformed reasons in a file are left out", {
  expect_equal(read_reasons(NULL), list())
  expect_equal(read_reasons("text"), list())
  expect_equal(read_reasons(list("a", list(id = "b"), list(id = "c", reason = list(1)))), list())
  unknown <- read_reasons(list(list(section = "other", id = "c", change = "?", reason = "d")))
  expect_equal(label_reasons(unknown, NULL, initial)[[1]]$label, "c")
})

test_that("the reason of a change that was undone is dropped", {
  added <- add_entity(initial, list(x = 0, y = 0))$x
  reasons <- set_reason(list(), "entities", "entity_01", "added", "a")
  expect_length(current_reasons(reasons, initial, added), 1)
  expect_equal(current_reasons(reasons, initial, initial), list())
  expect_equal(set_reason(reasons, "entities", "entity_01", "added", " "), list())
})

test_that("relationships removed with an entity do not ask for a reason", {
  less <- delete_item(initial, "entities", id)
  changes <- list_changes(initial, less)
  expect_length(changes, 1)
  expect_length(changes[[1]]$connected, 7)

  # Unless they have one.
  reasons <- set_reason(list(), "relationships", "rel_01", "removed", "No evidence")
  changes <- list_changes(initial, less, reasons)
  expect_length(changes, 2)
  expect_length(changes[[1]]$connected, 6)
  expect_equal(
    changes[[2]]$label, "Low employment opportunities \u2192 A person's experienced loneliness"
  )

  expect_equal(list_changes(initial, initial), list())
  # Everything is new in the first version of a new map.
  expect_length(list_changes(NULL, initial), 15)
})

test_that("reasons are written in the editor, and recorded with the version", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    session$setInputs(map_remove = id, remove_reason = "Too broad", confirm_remove = 1)
    expect_match(output$history$html, "Too broad")
    expect_match(output$history$html, "With its 7 relationships")

    session$setInputs(map_add_entity = list(x = 1, y = 2))
    session$setInputs(reason_edit = list(
      section = "entities", id = "entity_01", change = "added", value = "Workshop"
    ))
    session$setInputs(version_message = "After the workshop")
    expect_length(draft()$reasons, 2)

    # Undone, so its reason is dropped, and does not go to the next entity.
    session$setInputs(remove_reason = "", map_remove = "entity_01", confirm_remove = 2)
    session$setInputs(map_add_entity = list(x = 1, y = 2))
    expect_length(draft()$reasons, 1)

    # What was written is there when the form is drawn again.
    expect_match(output$history$html, "After the workshop")

    # Reasons are not in a .systemic file.
    output$export
    expect_true(unsaved())
    session$flushReact()
    expect_match(output$status$html, "1 reason not saved with history")

    saved <- read_document(output$save_sysmap)
    expect_false(unsaved())
    expect_equal(saved$versions[[2]]$message, "After the workshop")
    expect_equal(saved$versions[[2]]$reasons[[1]]$reason, "Too broad")
    expect_equal(draft(), new_draft())
  })
})

test_that("the tour does not lose the reasons of the user's own map", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    session$setInputs(map_remove = "literacy_86798xl7", remove_reason = "a", confirm_remove = 1)
    own <- draft()
    expect_length(own$reasons, 1)
    session$setInputs(tour_start = 1)
    expect_equal(draft(), new_draft())
    session$setInputs(tour_end = 1)
    expect_identical(draft(), own)
  })
})

test_that("the question before a removal can be turned off, and on again", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(ask_removal = TRUE, map_ready = "en")
    session$setInputs(map_remove = "rel_01", remove_dont_ask = TRUE, remove_reason = "a")
    expect_length(without_removed(map())$relationships, 7)
    expect_true(ask_removal())
    session$setInputs(confirm_remove = 1)
    expect_length(without_removed(map())$relationships, 6)
    expect_false(ask_removal())

    # Removed right away, and the reason can be given in History.
    session$setInputs(map_remove = "rel_02")
    expect_length(without_removed(map())$relationships, 5)
    expect_length(draft()$reasons, 1)
    expect_equal(
      vapply(list_changes(recorded(), map()), `[[`, "", "id"), c("rel_01", "rel_02")
    )

    session$setInputs(ask_removal = FALSE)
    session$setInputs(ask_removal = TRUE)
    session$setInputs(map_remove = "rel_03")
    expect_length(without_removed(map())$relationships, 5)
  })
})

test_that("relationships are next to the entity that changed with them", {
  x <- delete_item(initial, "entities", "literacy_86798xl7")
  x <- add_entity(x, list(x = 0, y = 0), label = "Trust")$x
  x <- add_relationship(x, "entity_01", id)$x
  x <- add_relationship(x, "local_facilities_86797d86", id)$x
  changes <- list_changes(initial, x)
  expect_equal(
    vapply(changes, `[[`, "", "id"), c("entity_01", "rel_08", "literacy_86798xl7", "rel_09")
  )
  expect_equal(
    vapply(changes[c(2, 4)], `[[`, "", "beside"), c("entity_01", NA)
  )

  # So are the reasons of a version.
  reasons <- set_reason(list(), "entities", "literacy_86798xl7", "removed", "b")
  reasons <- set_reason(reasons, "relationships", "rel_08", "added", "a")
  expect_equal(vapply(sort_reasons(reasons, initial, x), `[[`, "", "reason"), c("a", "b"))
})
