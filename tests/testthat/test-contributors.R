people <- function(x) x$metadata$project_contributors
example <- read_systemic(example_systemic())
contributors_path <- c("metadata", "project_contributors")

test_that("a contributor is edited by place, as identifiers can be shared", {
  x <- set_field(example, c(contributors_path, "2"), "person_name", "Ann")
  expect_equal(people(x)[[2]]$person_name, "Ann")
  expect_identical(people(x)[[1]], people(example)[[1]])
  expect_equal(get_at(x, c(contributors_path, "2"))$person_name, "Ann")
})

test_that("contributors are added, and removed with the field after the last", {
  x <- add_listed(new_systemic(), "project_contributors", "Ann")
  x <- add_listed(x, "project_contributors", "Bob")
  expect_equal(people(x), list(list(person_name = "Ann"), list(person_name = "Bob")))
  x <- remove_listed(x, "project_contributors", 1L)
  expect_equal(people(x), list(list(person_name = "Bob")))
  expect_error(remove_listed(x, "project_contributors", 2L))
  x <- remove_listed(x, "project_contributors", 1L)
  expect_false("project_contributors" %in% names(x$metadata))
  expect_error(add_listed(x, "project_contributors", ""), "name")
})

test_that("only a sequence of mappings has a form", {
  expect_true(is_listed(NULL))
  expect_true(is_listed(people(example)))
  expect_true(is_listed(list(list())))
  expect_false(is_listed("Ann"))
  expect_false(is_listed(list("Ann", "Bob")))
  expect_false(is_listed(list(person_name = "Ann")))

  x <- set_field(example, "metadata", "project_contributors", list("Ann", "Bob"))
  html <- as.character(project_form(x))
  expect_no_match(html, "Name of the new contributor")
  expect_match(html, 'data-field="project_contributors" data-kind="yaml"')
})

test_that("the form shows every field of a contributor", {
  x <- set_field(example, c(contributors_path, "1"), "person_role", "modeller")
  html <- as.character(contributors_form(people(x)))
  expect_match(html, "person_role")
  expect_length(gregexpr('class="systemic-listed"', html)[[1]], 2)
  expect_no_match(as.character(project_form(x)), 'data-field="project_contributors" data-kind')
})

test_that("contributors come after the project, before the additional fields", {
  html <- as.character(project_form(example))
  places <- vapply(
    c("project_id", 'class="systemic-list" data-field="project_contributors"', "systemic-others"),
    function(text) regexpr(text, html, fixed = TRUE)[[1]], integer(1)
  )
  expect_true(all(places > 0))
  expect_false(is.unsorted(places))
})

test_that("a contributor is a line that opens", {
  x <- add_listed(example, "project_contributors", "Ann")
  html <- as.character(contributors_form(people(x)))
  expect_length(gregexpr("<details>", html, fixed = TRUE)[[1]], 3)
  expect_match(html, '<span class="systemic-listed-name"[^>]*>Ann</span>')
})

test_that("the app edits contributors, and the file keeps them", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    session$setInputs(list_add = list(field = "project_contributors", name = "  Ann "))
    session$setInputs(field_edit = list(
      path = as.list(c(contributors_path, "3")), field = "person_url", kind = "text",
      value = "https://example.org/ann"
    ))
    session$setInputs(list_remove = list(field = "project_contributors", index = "1"))
    expect_length(people(map()), 2)
    expect_true(unsaved())
    ann <- list(person_name = "Ann", person_url = "https://example.org/ann")
    expect_equal(people(map())[[2]], ann)
    expect_equal(people(read_systemic(output$export))[[2]], ann)

    before <- map()
    session$setInputs(list_add = list(field = "project_contributors", name = " "))
    expect_identical(map(), before)
  })
})
