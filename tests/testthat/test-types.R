test_that("each type is on one line, with what it looks like", {
  x <- read_systemic(example_systemic())
  html <- as.character(types_form(x))
  expect_length(gregexpr("<details", html)[[1]], length(x$entityTypes) + length(x$relationshipTypes))
  expect_no_match(html, "<details[^>]* open")
  expect_match(html, 'data-type="entityTypes psych_construct"', fixed = TRUE)
})

test_that("the swatch has the colors and the line of the type", {
  x <- new_systemic()
  swatch <- function(section, ...) as.character(type_swatch(x, section, list(...)))
  expect_match(
    swatch("entityTypes", fillcolor = "red", color = "blue"),
    "background-color: #FF0000; border-color: #0000FF"
  )
  expect_match(swatch("relationshipTypes", color = "red", style = "dashed"), "border-color: #FF0000; border-style: dashed")
  expect_match(swatch("relationshipTypes", style = "red; display: none"), "border-style: solid")
  expect_match(swatch("entityTypes", fillcolor = "not a color"), "background-color: #ffffff")
})
