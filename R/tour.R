# The tour uses the loneliness example. editor.js runs its steps:
#
# - `element`: the CSS selector of what to show, none for the middle of the page
# - `item`: the id of an entity or a relationship to select. Without `element`,
#   it is what the step shows on the map
# - `tab`: the tab of the sidebar to open
#
# `own_map` is whether the user has a map, which comes back after the tour.
tour_steps <- function(own_map) {
  step <- function(title, text, element = NULL, item = NULL, tab = NULL) {
    list(title = title, text = text, element = element, item = item, tab = tab)
  }
  sidebar <- ".systemic-sidebar"
  entity <- "loneliness_86796mcc"
  relationship <- "rel_02"

  list(
    step(
      gettext("Welcome"),
      if (own_map) {
        gettext("This tour uses an example, a map about loneliness. Your own map is set aside, and comes back at the end.")
      } else {
        gettext("This tour uses an example, a map about loneliness. It stays open at the end, so that you can try things.")
      }
    ),
    step(
      gettext("A system map"),
      gettext("Loneliness is in the middle. Above are entities that contribute to it, such as a small social network. Below is what it leads to, such as mental health problems."),
      element = ".systemic-canvas"
    ),
    step(
      gettext("An entity"),
      gettext("Click an entity to select it. Drag it to move it, or drag its orange dot to another entity to relate them. The cross, or the Delete key, removes it."),
      item = entity, tab = "selection"
    ),
    step(
      gettext("Its properties"),
      gettext("What is known about the entity: its label, type, level, description, and so on. You can edit all of it, and add any other field that you need."),
      element = sidebar, item = entity, tab = "selection"
    ),
    step(
      gettext("A relationship"),
      gettext("This arrow says that a small social network contributes to loneliness. Relationships can be selected and edited too."),
      item = relationship, tab = "selection"
    ),
    step(
      gettext("Types"),
      gettext("Types give entities and relationships their colors, lines and arrows. Here, psychological constructs are green, and environmental conditions are purple."),
      element = sidebar, tab = "types"
    ),
    step(
      gettext("Add entities"),
      gettext("This button adds an entity. You can also double-click the background of the map."),
      element = "#add_entity"
    ),
    step(
      gettext("Arrange"),
      gettext("Places the entities for you, in one of several layouts. This moves all of them."),
      element = "#systemic-arrange"
    ),
    step(
      gettext("Find your way"),
      gettext("Zoom in, zoom out, or show the whole map."),
      element = "#systemic-view"
    ),
    step(
      gettext("History"),
      gettext("The first version is the file as it was opened. Record others when you reach a point that you may want to come back to. Restoring one never loses the others."),
      element = sidebar, tab = "history"
    ),
    step(
      gettext("Checks"),
      gettext("Problems in the map. This example uses two levels, personal and neighbourhood, that it does not define."),
      element = sidebar, tab = "checks"
    ),
    step(
      gettext("Files"),
      gettext("Start a new map, open a file, or open one of the examples. Save as .systemic for plain YAML, or as .sysmap to keep the history of the map too."),
      element = "#systemic-file"
    ),
    step(
      gettext("Is it saved?"),
      gettext("The file, and the changes that are not saved yet. That is all: you can take this tour again with the Tour button at the top."),
      element = ".systemic-status"
    )
  )
}
