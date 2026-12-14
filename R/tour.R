# The steps of the tour. `element` is a CSS selector, none for a step in the
# middle of the page. `tab` is the tab of the sidebar to show. editor.js runs
# the tour, which never changes the map.
tour_steps <- function() {
  step <- function(title, text, element = NULL, tab = NULL) {
    list(title = title, text = text, element = element, tab = tab)
  }
  sidebar <- ".systemic-sidebar"

  list(
    step(
      gettext("Welcome"),
      gettext("A system map shows entities, and the relationships between them. This tour shows how to make one. It does not change your map.")
    ),
    step(
      gettext("Files"),
      gettext("Start a new map, open a file, or open one of the examples. Save as .systemic for plain YAML, or as .sysmap to keep the history of the map too."),
      "#systemic-file"
    ),
    step(
      gettext("Add entities"),
      gettext("This button adds an entity. You can also double-click the background of the map."),
      "#add_entity"
    ),
    step(
      gettext("The map"),
      gettext("Drag entities to move them. To relate two entities, drag the orange dot of one of them to the other. Press Delete to remove what is selected."),
      ".systemic-canvas"
    ),
    step(
      gettext("Find your way"),
      gettext("Zoom in, zoom out, or show the whole map."),
      "#systemic-view"
    ),
    step(
      gettext("Arrange"),
      gettext("Places the entities for you, in one of several layouts. This moves all of them."),
      "#systemic-arrange"
    ),
    step(
      gettext("Properties"),
      gettext("What you select is described here, and can be edited. Add any other field that you need, with text or YAML as its value."),
      sidebar, "selection"
    ),
    step(
      gettext("Types"),
      gettext("Entities and relationships have a type, which gives them their colors, lines and arrows."),
      sidebar, "types"
    ),
    step(
      gettext("History"),
      gettext("Record a version when you reach a point that you may want to come back to. Restoring a version never loses the others."),
      sidebar, "history"
    ),
    step(
      gettext("Checks"),
      gettext("Problems in the map, such as a type or a level that is not defined."),
      sidebar, "checks"
    ),
    step(
      gettext("Is it saved?"),
      gettext("The file, and the changes that are not saved yet. You can take this tour again with the question mark at the top."),
      ".systemic-status"
    )
  )
}
