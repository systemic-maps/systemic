test_that("contrast is the one of the WCAG", {
  expect_equal(contrast_ratio("black", "white"), 21)
  expect_equal(contrast_ratio("white", "white"), 1)
  expect_equal(round(contrast_ratio("#777777", "#ffffff"), 2), 4.48)
  expect_true(is.na(contrast_ratio("not a color", "white")))
})

test_that("the color of the map is kept when it is readable", {
  expect_equal(readable_color("#222222", "#DCE8F2"), "#222222")
  expect_equal(readable_color("black", "#443399"), "#ffffff")
  expect_equal(readable_color("white", "#FFEE88"), "#000000")
  expect_equal(readable_color("unknown", "#FFEE88"), "unknown")
})

test_that("white or black is readable on any fill", {
  levels <- seq(0, 255, by = 51)
  fills <- grDevices::rgb(expand.grid(levels, levels, levels), maxColorValue = 255)
  shown <- vapply(fills, function(fill) contrast_ratio(readable_color(fill, fill), fill), 1)
  expect_gte(min(shown), minimum_contrast)
})

test_that("the example is drawn with readable text, and is not changed", {
  x <- read_systemic(example_systemic())
  color <- function(x) {
    styles <- cytoscape_type_styles(x, "entityTypes", "node", node_aesthetics)
    vapply(styles, function(style) style$style$color, "")
  }
  expect_equal(color(x), c("#ffffff", "#ffffff"))
  expect_equal(x$entityTypes[[1]]$entityType_aesthetics$fontcolor, "black")

  x <- set_field(x, c("entityTypes", "env_condition", "entityType_aesthetics"), "fillcolor", "#ffffcc")
  expect_equal(color(x), c("#ffffff", "black"))
})
