repositories <- function(x) x$metadata$project_repositories
example <- read_systemic(example_systemic())

test_that("the form of a repository has all its fields", {
  x <- set_field(example, c("metadata", "project_repositories", "1"), "repo_license", "CC0")
  html <- as.character(repositories_form(repositories(x)))
  for (field in c("repo_label", "repo_url", "repo_description", "repo_id", "repo_license")) {
    expect_match(html, sprintf('data-field="%s"', field), fixed = TRUE)
  }
})

test_that("repositories are not in the additional fields, unless they have no form", {
  expect_no_match(as.character(project_form(example)), 'data-field="project_repositories" data-kind')
  x <- set_field(example, "metadata", "project_repositories", "https://example.org")
  html <- as.character(project_form(x))
  expect_match(html, 'data-field="project_repositories" data-kind')
  expect_no_match(html, "repo_label")
})

test_that("the app edits repositories, and the file keeps them", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    session$setInputs(list_add = list(field = "project_repositories", name = " Data "))
    session$setInputs(field_edit = list(
      path = list("metadata", "project_repositories", "2"), field = "repo_url", kind = "text",
      value = "https://example.org/data"
    ))
    session$setInputs(list_remove = list(field = "project_repositories", index = "1"))
    data <- list(list(repo_label = "Data", repo_url = "https://example.org/data"))
    expect_equal(repositories(map()), data)
    expect_equal(repositories(read_systemic(output$export)), data)
    expect_length(map()$metadata$project_contributors, 2)

    before <- map()
    session$setInputs(list_add = list(field = "project_repositories", name = " "))
    session$setInputs(list_add = list(field = "project_title", name = "x"))
    expect_identical(map(), before)

    session$setInputs(list_remove = list(field = "project_repositories", index = "1"))
    expect_false("project_repositories" %in% names(map()$metadata))
  })
})
