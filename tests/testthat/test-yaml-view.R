test_that("the lines of an item are found, up to the next one", {
  x <- read_systemic(example_systemic())
  text <- format_systemic(x)
  all_lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  for (section in c("entities", "relationships")) {
    items <- x[[section]]
    for (i in seq_along(items)) {
      lines <- item_lines(text, section, item_ids(x, section)[[i]])
      item <- yaml_parse(all_lines[lines[[1]]:lines[[2]]])
      expect_identical(item, items[i])
    }
  }
  expect_null(item_lines(text, "entities", "gone"))
})

test_that("the identifier does not have to be first, and nested items are included", {
  x <- new_systemic()
  x$entities <- list(
    list(entity_label = "A", entity_id = "a", notes = list(list(b = 1L), "- entity_id: b")),
    list(entity_label = "B", entity_id = "b")
  )
  text <- format_systemic(x)
  all_lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  lines <- item_lines(text, "entities", "a")
  expect_identical(yaml_parse(all_lines[lines[[1]]:lines[[2]]]), x$entities[1])
  lines <- item_lines(text, "entities", "b")
  expect_identical(yaml_parse(all_lines[lines[[1]]:lines[[2]]]), x$entities[2])
})
