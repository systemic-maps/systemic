roundtrip <- function(x) {
  file <- withr::local_tempfile(fileext = ".systemic")
  write_systemic(x, file)
  read_systemic(file)
}

local_systemic <- function(..., env = parent.frame()) {
  file <- withr::local_tempfile(fileext = ".systemic", .local_envir = env)
  writeLines(c("SYSTEMIC:", paste0("  ", c(...))), file, useBytes = TRUE)
  file
}

test_that("the example survives a round trip", {
  x <- read_systemic(example_systemic())
  expect_length(x$entities, 8)
  expect_length(x$relationships, 7)
  expect_identical(roundtrip(x), x)
})

test_that("unusual values and unknown fields survive a round trip", {
  x <- read_systemic(local_systemic(
    "one: [x]", "none: []", "empty: {}", "null_value: ~",
    "country: no", "flag: true", "version: '1.0'", "number: 1.0",
    "big: 3000000000", "lat: 43.71023456789", "text: \"café: #1\"",
    "nested: {tags: [a, b], deep: {k: 1}}"
  ))
  expect_identical(x$one, list("x"))
  expect_identical(x$country, "no")
  expect_identical(x$version, "1.0")
  expect_identical(roundtrip(x), x)
  expect_match(format_systemic(x), "big: 3000000000", fixed = TRUE)
  expect_match(format_systemic(x), "lat: 43.71023456789\n", fixed = TRUE)
})

test_that("files that are not SYSTEMIC are rejected", {
  file <- withr::local_tempfile(lines = "a: 1")
  expect_error(read_systemic(file), "not a SYSTEMIC file")
  expect_error(read_systemic("does-not-exist"), "does not exist")
  expect_error(read_systemic(local_systemic("entities: [a, b]")), "sequence of mappings")
})

test_that("systemic_tables() gives tibbles", {
  tables <- systemic_tables(read_systemic(example_systemic()))
  expect_s3_class(tables$entities, "tbl_df")
  expect_equal(nrow(tables$relationships), 7)
  expect_equal(tables$entityTypes$entityType_aesthetics.fillcolor, c("#3F7D3F", "#443399"))
})

test_that("the obesity example is valid", {
  x <- read_systemic(example_systemic("obesity"))
  expect_length(x$entities, 6)
  expect_length(x$relationships, 12)
  expect_equal(nrow(validate_systemic(x)), 0)
  expect_identical(roundtrip(x), x)
})
