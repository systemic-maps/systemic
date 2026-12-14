test_that("a document survives a round trip, with its versions", {
  doc <- read_document(example_systemic())
  added <- add_entity(doc$map, list(x = 0, y = 0), label = "Café")
  doc$map <- set_field(added$x, "metadata", "project_title", "Other")
  doc <- record_version(doc, "More: \"quotes\"")
  doc$map <- remove_item(doc$map, "entities", "loneliness_86796mcc")
  doc <- record_version(doc, "Less")

  file <- withr::local_tempfile(fileext = ".sysmap")
  write_sysmap(doc, file)
  reopened <- read_document(file)
  expect_equal(reopened$name, basename(file))
  expect_identical(reopened[c("map", "versions")], doc[c("map", "versions")])

  expect_equal(
    vapply(doc$versions, function(version) format_changes(version$changes), ""),
    c("8 entities, 7 relationships", "1 entity added, metadata edited",
      "1 entity removed, 7 relationships removed")
  )
})

test_that("the first version is the file as it was opened", {
  doc <- read_document(example_systemic())
  expect_match(doc$versions[[1]]$text, "### Must match regex", fixed = TRUE)
  expect_identical(last_version_map(doc), doc$map)
})

test_that("moving entities is told apart from editing them", {
  old <- set_positions(read_systemic(example_systemic()), list(loneliness_86796mcc = list(x = 1, y = 1)))
  new <- set_positions(old, list(loneliness_86796mcc = list(x = 5, y = 1)))
  expect_equal(format_changes(count_changes(old, new)), "1 entity moved")
  expect_equal(format_changes(count_changes(old, old)), "No change")
})

test_that("other archives are rejected", {
  dir <- withr::local_tempdir()
  writeLines("a", file.path(dir, "a.txt"))
  zip::zip(file.path(dir, "a.zip"), "a.txt", root = dir)
  expect_error(read_document(file.path(dir, "a.zip")), "not a valid .sysmap")
})
