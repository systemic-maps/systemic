example <- read_systemic(example_systemic())
versions_of <- function(...) {
  doc <- list(versions = list())
  for (map in list(...)) {
    doc$map <- map
    doc <- record_version(doc, "v")
  }
  doc$versions
}

test_that("a diff has both texts, with as many common lines as possible", {
  check <- function(old, new, changed) {
    diff <- diff_lines(old, new)
    expect_identical(diff$lines[diff$marks != "+"], old)
    expect_identical(diff$lines[diff$marks != "-"], new)
    expect_identical(sum(diff$marks != ""), changed)
  }
  check(letters[1:5], letters[1:5], 0L)
  check(c("a", "b", "c"), c("a", "x", "c"), 2L)
  check(c("a", "b", "c"), c("b", "c", "d"), 2L)
  check(c("a", "a", "b", "a"), c("a", "b", "a", "a"), 2L)
  check(c("a", "b"), c("a", "n", "b", "n", "b"), 3L)
  check(character(), c("a", "b"), 2L)
  check(c("a", "b"), character(), 2L)
  check(character(), character(), 0L)
  expect_identical(diff_lines(c("a", "b"), c("a", "c"))$marks, c("", "-", "+"))

  set.seed(1)
  for (i in 1:30) {
    old <- sample(letters[1:4], 12, replace = TRUE)
    new <- sample(letters[1:4], 9, replace = TRUE)
    distance <- utils::adist(
      paste(old, collapse = ""), paste(new, collapse = ""),
      costs = c(insertions = 1, deletions = 1, substitutions = 2)
    )
    check(old, new, as.integer(distance))
  }
})

test_that("a version shows what changed since the one before", {
  id <- item_ids(example, "entities")[[1]]
  edited <- set_field(example, c("entities", id), "entity_label", "Something else")
  versions <- versions_of(example, edited)
  expect_true(all(version_diff(versions, 1L)$marks == ""))

  diff <- version_diff(versions, 2L)
  expect_match(diff$lines[diff$marks == "+"], "Something else")
  expect_length(diff$lines[diff$marks == "-"], 1)
  expect_identical(
    paste(diff$lines[diff$marks != "-"], collapse = "\n"), paste(text_lines(format_systemic(edited)), collapse = "\n")
  )
})

test_that("entities that moved are not marked", {
  ids <- item_ids(example, "entities")
  place <- function(x, at) {
    set_positions(x, stats::setNames(rep(list(list(x = at, y = at)), length(ids)), ids))
  }
  versions <- versions_of(example, place(example, 1), place(example, 2))
  expect_true(all(version_diff(versions, 2L)$marks == ""))
  expect_true(all(version_diff(versions, 3L)$marks == ""))
  expect_identical(
    version_diff(versions, 3L)$lines, text_lines(format_systemic(place(example, 2)))
  )
})

test_that("a version that cannot be read is shown as it is", {
  versions <- versions_of(example, example)
  versions[[2]]$text <- "a: [\nb"
  expect_identical(version_diff(versions, 2L), list(lines = c("a: [", "b"), marks = c("", "")))
})

test_that("the bar goes to the versions next to this one", {
  html <- as.character(version_bar(versions_of(example, example, example), 1L))
  expect_length(gregexpr(" disabled", html)[[1]], 1)
  expect_match(html, 'data-version="2"')
  expect_match(html, 'data-version=""')
})

test_that("the app shows a version without changing the map", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en", yaml_view = TRUE)
    before <- map()
    session$setInputs(version_view = "1")
    expect_identical(viewed_index(), 1L)
    expect_match(output$version_bar$html, "Opened example.systemic")
    expect_identical(map(), before)
    expect_false(unsaved())
    session$setInputs(version_view = "")
    expect_null(viewed_index())
    session$setInputs(version_view = "7")
    expect_null(viewed_index())
  })
})

test_that("a version is read-only until it is restored", {
  id <- item_ids(example, "entities")[[1]]
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    edit <- function(value) {
      session$setInputs(field_edit = list(
        path = list("entities", id), field = "entity_label", kind = "text", value = value
      ))
    }
    session$setInputs(map_ready = "en")
    edit("Now")
    session$setInputs(version_view = "1", map_select = id)
    expect_identical(get_at(shown(), c("entities", id)), get_at(example, c("entities", id)))
    expect_match(output$selection$html, "<fieldset disabled>", fixed = TRUE)
    expect_match(output$project$html, "<fieldset disabled>", fixed = TRUE)
    expect_match(output$history$html, "systemic-viewed")

    before <- map()
    edit("Not allowed")
    session$setInputs(map_add_entity = list(x = 1, y = 1))
    session$setInputs(map_connect = list(from = id, to = item_ids(example, "entities")[[2]]))
    session$setInputs(map_positions = stats::setNames(list(list(x = 1, y = 1)), id))
    session$setInputs(map_placed = stats::setNames(list(list(x = 1, y = 1)), id))
    session$setInputs(map_remove = id, confirm_remove = 1)
    session$setInputs(list_add = list(field = "project_contributors", name = "Ann"))
    session$setInputs(type_add = list(section = "entityTypes", id = "a_type"))
    session$setInputs(field_add = list(path = list("metadata"), name = "new", value = "1"))
    session$setInputs(systemplate = names(find_systemplates(NULL))[[2]])
    session$setInputs(version_record = "Not allowed")
    expect_identical(map(), before)
    expect_length(versions(), 1)

    session$setInputs(version_view = "")
    expect_identical(shown(), before)
    edit("Again")
    expect_identical(get_at(map(), c("entities", id))$entity_label, "Again")

    session$setInputs(version_view = "1", version_restore = "1")
    expect_false(read_only())
    edit("After restoring")
    expect_identical(get_at(map(), c("entities", id))$entity_label, "After restoring")
  })
})
