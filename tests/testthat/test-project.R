heading <- function(...) as.character(project_heading(list(...)))

test_that("the main fields of the project come before the additional ones", {
  x <- set_field(read_systemic(example_systemic()), "metadata", "project_funder", "NWO")
  html <- as.character(project_form(x))
  parts <- strsplit(html, "systemic-others", fixed = TRUE)[[1]]
  for (field in c("project_title", "project_url", "project_version", "project_id")) {
    field <- sprintf('data-field="%s"', field)
    expect_match(parts[[1]], field)
    expect_no_match(parts[[2]], field)
  }
  expect_match(parts[[2]], "project_funder")
})

test_that("the parts of the project fold, and say how many items they have", {
  x <- set_field(read_systemic(example_systemic()), "metadata", "project_funder", "NWO")
  html <- as.character(project_form(x, types_form(x)))
  parts <- regmatches(html, gregexpr('(?<=data-fold=")[^"]+', html, perl = TRUE))[[1]]
  expect_equal(parts, c(
    "project", "project_contributors", "project_repositories",
    "entityTypes", "relationshipTypes", "others"
  ))
  expect_no_match(html, "<details[^>]* open")
  counts <- regmatches(html, gregexpr('(?<=systemic-count">)[0-9]+', html, perl = TRUE))[[1]]
  expect_equal(counts, as.character(c(
    2, 1, length(x$entityTypes), length(x$relationshipTypes), 1
  )))

  entity <- as.character(other_fields(list(a = 1), "entities", character()))
  expect_no_match(entity, "systemic-fold")
})

test_that("the heading shows what the project has", {
  html <- heading(project_title = "T", project_version = "2", project_id = "t_1")
  expect_match(html, ">T<")
  expect_match(html, ">2<")
  expect_match(html, "<code>t_1</code>")
  expect_no_match(heading(project_title = "T"), "version|code")
  expect_match(heading(project_version = 1), ">1.0<", fixed = TRUE)
  expect_no_error(heading())
  expect_no_error(heading(project_version = list(1, 2), project_id = NULL))
})

test_that("only web addresses are links", {
  expect_match(heading(project_title = "T", project_url = "https://example.org"), 'href="https://example.org"')
  for (url in c("bla", "javascript:alert(1)", " JavaScript:alert(1)", "data:text/html,a", "https://a b")) {
    expect_no_match(heading(project_title = "T", project_url = url), "href")
  }
  expect_match(heading(project_title = "<b>"), "&lt;b&gt;", fixed = TRUE)
})

test_that("the heading follows the fields", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    expect_match(output$title$html, "loneliness_86791dlf")
    session$setInputs(field_edit = list(
      path = list("metadata"), field = "project_version", kind = "text", value = "2.0"
    ))
    expect_match(output$title$html, "2.0", fixed = TRUE)
    session$setInputs(field_edit = list(
      path = list("metadata"), field = "project_id", kind = "text", value = ""
    ))
    expect_no_match(output$title$html, "loneliness_86791dlf")
    expect_false("project_id" %in% names(map()$metadata))
  })
})
