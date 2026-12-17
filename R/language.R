# Messages are translated with gettext(), see po/README.md. R has one language
# per process, but a Shiny process can have users in several languages. So
# each session has its own, which is set while its code runs.

languages <- c(en = "English", nl = "Nederlands")

with_language <- function(language, code) {
  old <- Sys.getenv("LANGUAGE", unset = NA)
  set <- function(value) {
    if (is.na(value)) Sys.unsetenv("LANGUAGE") else Sys.setenv(LANGUAGE = value)
    bindtextdomain(NULL) # forget the translations that were looked up
  }
  on.exit(set(old))
  set(language)
  force(code)
}

# `?lang=nl` in the address, or else what the browser prefers.
request_language <- function(request) {
  query <- shiny::parseQueryString(as_text(request$QUERY_STRING))
  accepted <- as_text(request$HTTP_ACCEPT_LANGUAGE)
  match_language(c(as_text(query$lang), accepted_languages(accepted)))
}

# "nl-BE,nl;q=0.9,en;q=0.8" -> "nl-BE" "nl" "en"
accepted_languages <- function(header) {
  items <- trimws(strsplit(header, ",", fixed = TRUE)[[1]])
  quality <- ifelse(grepl(";q=", items), sub(".*;q=", "", items), "1")
  quality <- suppressWarnings(as.numeric(quality))
  sub(";.*", "", items)[order(-quality)]
}

match_language <- function(x) {
  known <- intersect(tolower(sub("[-_].*", "", x)), names(languages))
  if (length(known)) known[[1]] else "en"
}

# Text that is always on the page. It is sent again when the language changes,
# so that the page does not have to be loaded again.
static_labels <- function(language) {
  list(
    language = languages[[language]],
    file = gettext("File"),
    new = gettext("New"),
    open = gettext("Open..."),
    example_loneliness = gettext("Example: loneliness"),
    save_sysmap = gettext("Save with history (.sysmap)"),
    save_systemic = gettext("Save as YAML (.systemic)"),
    arrange = gettext("Arrange"),
    hierarchy = gettext("Hierarchy"),
    force = gettext("Force-directed"),
    circle = gettext("Circle"),
    concentric = gettext("Concentric"),
    grid = gettext("Grid"),
    template = gettext("Template"),
    no_template = gettext("None"),
    fit = gettext("Fit to window"),
    add_entity = gettext("+ Entity"),
    zoom_in = gettext("Zoom in"),
    zoom_out = gettext("Zoom out"),
    edge_labels = gettext("Show the labels of relationships"),
    view_yaml = gettext("View as YAML"),
    view_map = gettext("View as map"),
    help = gettext("Help"),
    deselect = gettext("Close"),
    project = gettext("Project"),
    history = gettext("History"),
    tour = gettext("Tour"),
    next_step = gettext("Next"),
    previous_step = gettext("Back"),
    end_tour = gettext("End the tour"),
    keep_example = gettext("Keep the example"),
    connect = gettext("Drag to another entity to relate them"),
    remove = gettext("Remove")
  )
}
