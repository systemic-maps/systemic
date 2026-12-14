test_that("the language is the one of the address, or else of the browser", {
  request <- function(query = "", accept = NULL) {
    list(QUERY_STRING = query, HTTP_ACCEPT_LANGUAGE = accept)
  }
  expect_equal(request_language(request()), "en")
  expect_equal(request_language(request(accept = "nl-BE,nl;q=0.9,en;q=0.8")), "nl")
  expect_equal(request_language(request(accept = "en;q=0.5,nl;q=0.7")), "nl")
  expect_equal(request_language(request(accept = "fr,de;q=0.5")), "en")
  expect_equal(request_language(request("?lang=nl", "en")), "nl")
  expect_equal(request_language(request("?lang=xx", "nl")), "nl")
})

test_that("messages are translated, only where asked", {
  skip_if_not(l10n_info()[["UTF-8"]])
  skip_if(Sys.getlocale("LC_MESSAGES") %in% c("C", "POSIX"))
  withr::local_envvar(LANGUAGE = "en")

  expect_equal(with_language("nl", static_labels("nl")$file), "Bestand")
  expect_equal(static_labels("en")$file, "File")
  expect_equal(Sys.getenv("LANGUAGE"), "en")

  x <- remove_item(read_systemic(example_systemic()), "entities", "loneliness_86796mcc")
  changes <- count_changes(read_systemic(example_systemic()), x)
  expect_equal(format_changes(changes), "1 entity removed, 7 relationships removed")
  expect_equal(with_language("nl", format_changes(changes)), "1 entiteit verwijderd, 7 relaties verwijderd")

  expect_error(with_language("nl", add_type(x, "entityTypes", "a b")), "met een letter beginnen")
  expect_error(with_language("nl", read_systemic("gone")), "bestaat niet")
})

test_that("every message is translated in every language", {
  # The sources of the translations are only there during development.
  skip_if_not(file.exists(test_path("../../po/R-systemic.pot")))
  ids <- function(file) {
    lines <- readLines(test_path("../../po", file), encoding = "UTF-8")
    sort(sub("^msgid\\s+", "", grep("^msgid\\s", lines, value = TRUE)))
  }

  # The template has the messages that are in the code now.
  template <- withr::local_tempfile(fileext = ".pot")
  tools::xgettext2pot(test_path("../.."), template)
  messages <- function(lines) sort(sub("^msgid\\s+", "", grep("^msgid\\s", lines, value = TRUE)))
  expect_identical(
    messages(readLines(template, encoding = "UTF-8")), ids("R-systemic.pot"),
    info = "Run tools::update_pkg_po(), see po/README.md"
  )

  for (language in setdiff(names(languages), "en")) {
    file <- sprintf("R-%s.po", language)
    expect_identical(ids(file), ids("R-systemic.pot"))
    lines <- readLines(test_path("../../po", file), encoding = "UTF-8")
    empty <- grep('^msgstr(\\[[0-9]\\])?\\s+""$', lines)
    expect_length(empty[!startsWith(lines[pmin(empty + 1, length(lines))], '"')], 0)
  }
})

test_that("the language changes without losing the map", {
  skip_if(Sys.getlocale("LC_MESSAGES") %in% c("C", "POSIX"))
  server <- app_server(function() read_document(example_systemic()))
  shiny::testServer(server, {
    session$setInputs(map_ready = "nl")
    expect_match(output$selection$html, "Klik op een entiteit")
    session$setInputs(map_remove = "loneliness_86796mcc", confirm_remove = 1)
    session$setInputs(version_record = "")
    expect_match(output$history$html, "7 relaties verwijderd")
    before <- map()
    session$setInputs(language = "en")
    expect_match(output$selection$html, "Click an entity")
    expect_match(output$history$html, "7 relationships removed")
    expect_identical(map(), before)
  })
})
