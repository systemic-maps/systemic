template_file <- function(..., dir = withr::local_tempdir(.local_envir = parent.frame()), name = "t.yml") {
  file <- file.path(dir, name)
  writeLines(c("SYSTEMplate:", paste0("  ", c(...))), file)
  file
}

global <- function(x, element, template = default_systemplate()) {
  styles <- systemic_to_cytoscape(x, template)$style
  styles <- Filter(function(style) style$selector == element, styles)
  Reduce(utils::modifyList, lapply(styles, `[[`, "style"))
}

test_that("the templates of the package can be read, the default one first", {
  templates <- find_systemplates()
  expect_equal(names(templates), c("systemic_default", "impact_86fxw5q9"))
  impact <- templates$impact_86fxw5q9
  expect_equal(impact$label, "IMPACT SYSTEMplate (light)")
  expect_equal(impact$aesthetics$aesthetics_edge$style, "solid")
})

test_that("files that are not templates are rejected", {
  expect_error(read_systemplate(example_systemic()), "not a SYSTEMplate")
  expect_error(read_systemplate(template_file("label: a")), "identifier")
  expect_error(run_systemic(systemplates = "does-not-exist"), "does not exist")
})

test_that("a folder adds templates, and can replace one", {
  dir <- withr::local_tempdir()
  template_file("identifier: mine", dir = dir)
  template_file("identifier: impact_86fxw5q9", "label: Ours", dir = dir, name = "u.yaml")
  templates <- find_systemplates(dir)
  expect_setequal(names(templates), c("systemic_default", "impact_86fxw5q9", "mine"))
  expect_equal(templates$impact_86fxw5q9$label, "Ours")
  expect_equal(templates$mine$label, "mine")
})

test_that("the template is under what the map sets, and over the default one", {
  template <- read_systemplate(template_file(
    "identifier: a", "graph: {bgcolor: '#000000FF'}",
    "entities: {shape: ellipse, pencolor: red, fontname: Lexend Deca, fillcolor: ~}",
    "relationships: {linetype: dashed, fontcolor: black}"
  ))
  x <- new_systemic()
  x$global_aesthetics <- list(aesthetics_node = list(shape = "diamond", pencolor = NULL))
  node <- global(x, "node", template)
  expect_equal(node$shape, "diamond")
  expect_equal(node[["border-color"]], "red")
  expect_equal(node[["background-color"]], "#FFFFFF")
  expect_equal(node[["font-family"]], "Lexend Deca, Helvetica Neue, Helvetica, sans-serif")

  # The text of relationships is readable on the background.
  edge <- global(x, "edge", template)
  expect_equal(edge[c("line-style", "color")], list("line-style" = "dashed", color = "#ffffff"))
  expect_equal(systemic_to_cytoscape(x, template)$background, "#000000")
  x$global_aesthetics$aesthetics_graph <- list(bgcolor = "white")
  expect_equal(systemic_to_cytoscape(x, template)$background, "white")
  expect_equal(global(x, "edge", template)$color, "black")
})

test_that("the text of entities has no alpha channel, which cannot be drawn", {
  impact <- find_systemplates()$impact_86fxw5q9
  styles <- unlist(systemic_to_cytoscape(read_systemic(example_systemic()), impact)$style)
  expect_false(any(grepl("^#[0-9a-fA-F]{8}$", styles)))
  expect_equal(global(new_systemic(), "node", impact)$color, "#000000")
})

test_that("the types form shows the colors of the template", {
  template <- read_systemplate(template_file("identifier: a", "entities: {pencolor: '#112233'}"))
  x <- new_systemic()
  expect_match(as.character(types_form(x, template)), 'data-field="pencolor"[^>]*value="#112233"')
  expect_no_match(as.character(types_form(x)), "#112233")
})

test_that("a map keeps the identifier of its template, and nothing else of it", {
  templates <- find_systemplates()
  x <- read_systemic(example_systemic())
  expect_identical(set_systemplate(x, default_systemplate()), x)
  y <- set_systemplate(x, templates$impact_86fxw5q9)
  expect_equal(y$metadata$project_systemplate, list(
    systemplate_id = "impact_86fxw5q9", systemplate_version = "1.0"
  ))
  expect_equal(map_systemplate(y, templates)$id, "impact_86fxw5q9")
  expect_equal(nrow(validate_systemplate(y, templates)), 0)
  expect_identical(set_systemplate(y, default_systemplate()), x)

  y$metadata$project_systemplate$systemplate_version <- "2.0"
  expect_match(validate_systemplate(y, templates)$message, "version 2.0")
  y$metadata$project_systemplate$systemplate_id <- "gone"
  expect_match(validate_systemplate(y, templates)$message, "not found")
  expect_equal(map_systemplate(y, templates)$id, "systemic_default")
  y$metadata$project_systemplate <- "gone"
  expect_equal(map_systemplate(y, templates)$id, "systemic_default")
})

test_that("the template is chosen in the editor", {
  shiny::testServer(app_server(function() read_document(example_systemic())), {
    session$setInputs(map_ready = "en")
    before <- map()
    session$setInputs(systemplate = "impact_86fxw5q9")
    expect_equal(systemplate_id(map()), "impact_86fxw5q9")
    expect_identical(map()[names(map()) != "metadata"], before[names(before) != "metadata"])
    session$setInputs(systemplate = "unknown")
    expect_equal(systemplate_id(map()), "impact_86fxw5q9")
    session$setInputs(systemplate = "systemic_default")
    expect_identical(map(), before)
  })
})
