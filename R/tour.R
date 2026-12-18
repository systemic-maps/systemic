# The tour uses the loneliness example. editor.js runs its steps:
#
# - `element`: the CSS selector of what to show, none for the middle of the page
# - `item`: the id of an entity or a relationship to select. Without `element`,
#   it is what the step shows on the map
# - `tab`: the tab of the sidebar to open. `"selection"` is the panel of `item`
# - `open`: the parts of the Project tab to open, by the `data-fold` of a fold
#   or the `data-type` of a type. They are closed again when the tour ends
#
# `own_map` is whether the user has a map, or an empty one. It comes back when
# the tour is ended, from its last step or later.
tour_steps <- function(own_map) {
  step <- function(title, text, element = NULL, item = NULL, tab = NULL, open = NULL) {
    list(title = title, text = text, element = element, item = item, tab = tab, open = open)
  }
  sidebar <- ".systemic-sidebar"
  entity <- "loneliness_86796mcc"
  relationship <- "rel_02"

  list(
    step(
      gettext("Welcome"),
      if (own_map) {
        gettext("This tour uses an example, a map about loneliness. Your own map is set aside, and comes back when you end the tour.")
      } else {
        gettext("This tour uses an example, a map about loneliness. You are back to an empty map when you end the tour.")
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
      element = "#systemic-selected", item = entity, tab = "selection"
    ),
    step(
      gettext("A relationship"),
      gettext("This arrow says that a small social network contributes to loneliness. Relationships can be selected and edited too."),
      item = relationship, tab = "selection"
    ),
    step(
      gettext("Types"),
      gettext("Types give entities their colors. Here, psychological constructs are green, and environmental conditions are purple. Open a type to edit it, or add one with a new identifier. Relationship types, below, also have a line style and an arrow."),
      element = "[data-fold='entityTypes']", tab = "project",
      open = c("entityTypes", "entityTypes psych_construct")
    ),
    step(
      gettext("Template"),
      gettext("A template gives the map the look that the map and its types do not set: its background, the shape of entities, and the colors of those without a type."),
      element = "#systemic-template"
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
      gettext("Zoom in, zoom out, show the whole map, or hide its text. Point at an entity or a relationship to read text that is hidden or small."),
      element = "#systemic-view"
    ),
    step(
      gettext("History"),
      gettext("The first version is the file as it was opened. Record others when you reach a point that you may want to come back to, and say why things changed. Restoring one never loses the others."),
      element = sidebar, tab = "history"
    ),
    step(
      gettext("Checks"),
      gettext("How many problems the map has, such as a relationship to an entity that does not exist. Click to see them. There are none in this example."),
      element = "#systemic-checks"
    ),
    step(
      gettext("Files"),
      gettext("Start a new map, open a file, or open the example. Save as .systemic for plain YAML, or as .sysmap to keep the history of the map too."),
      element = "#systemic-file"
    ),
    step(
      gettext("Is it saved?"),
      gettext("The file, and the changes that are not saved yet."),
      element = ".systemic-status [role=status]"
    ),
    step(
      gettext("Your turn"),
      if (own_map) {
        gettext("End the tour to go back to your own map. Or keep the example for now, to try things: the button at the top ends the tour when you are ready.")
      } else {
        gettext("End the tour to go back to an empty map. Or keep the example for now, to try things: the button at the top ends the tour when you are ready.")
      }
    )
  )
}
