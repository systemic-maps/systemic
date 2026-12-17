test_that("each type is on one line, with what it looks like", {
  x <- read_systemic(example_systemic())
  html <- as.character(types_form(x))
  expect_length(
    gregexpr('class="systemic-type"', html)[[1]], length(x$entityTypes) + length(x$relationshipTypes)
  )
  expect_no_match(html, "<details[^>]* open")
  expect_match(html, 'data-type="entityTypes psych_construct"', fixed = TRUE)
})

test_that("the swatch has the colors and the line of the type", {
  swatch <- function(section, ..., inherited = list()) {
    as.character(type_swatch(section, list(...), inherited))
  }
  expect_match(
    swatch("entityTypes", fillcolor = "red", pencolor = "blue"),
    "background-color: #FF0000; border-color: #0000FF"
  )
  expect_match(
    swatch("relationshipTypes", pencolor = "red", style = "dashed"),
    "border-color: #FF0000; border-style: dashed"
  )
  expect_match(swatch("relationshipTypes", style = "red; display: none"), "border-style: solid")
  expect_match(swatch("entityTypes", fillcolor = "not a color"), "background-color: #ffffff")
})

test_that("the swatch shows what the type does not set as it is drawn", {
  inherited <- list(fillcolor = "red", pencolor = "blue", style = "dotted")
  expect_match(
    as.character(type_swatch("entityTypes", list(pencolor = "black"), inherited)),
    "background-color: #FF0000; border-color: #000000"
  )
  expect_match(
    as.character(type_swatch("relationshipTypes", NULL, inherited)),
    "border-color: #0000FF; border-style: dotted"
  )
})
