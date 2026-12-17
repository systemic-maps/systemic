# Films demo.mp4 and its first image, demo.jpg: plays a scenario in the editor.
# .github/workflows/website.yaml runs it each time it makes the website. It needs
# shinywood (https://tada.science/shinywood/) and pkgload. From the root of the package:
#
#   Rscript website/demo.R

library(shinywood)

editor <- function() {
  pkgload::load_all(".", quiet = TRUE)
  run_systemic(example_systemic(), language = "en")
}

# Entities are drawn on a canvas. With two labels, it is the place that is below or above
# the first one, and next to the second one.
entity <- function(label, next_to = label) {
  at_js("(() => {
    const at = label => systemicMap.nodes().filter(n => n.data('label') === label).renderedPosition();
    const map = document.getElementById('systemic-map').getBoundingClientRect();
    return [map.x + at(label).x, map.y + at(next_to).y];
  })()", label = label, next_to = next_to)
}

movie(editor, "website/demo.mp4", language = "en") |>
  expect_js("systemicMap.nodes().length > 0") |>
  say("A system map: what contributes to loneliness, and what it leads to", seconds = 2.2) |>

  say("Select an entity to see what is known about it", seconds = 0) |>
  click(entity("Low literacy")) |>
  pause(1.5) |>
  click("systemic-deselect") |>

  say("Double-click to add an entity", seconds = 0) |>
  double_click(entity("Low literacy", next_to = "A person's experienced loneliness")) |>
  pause(0.6) |>
  type("Loss of a partner") |>
  run_js("document.activeElement.blur()") |>
  click("systemic-deselect") |>

  say("Drag its dot to another entity to relate them", seconds = 0) |>
  move(entity("Loss of a partner")) |>
  drag(".systemic-connect", to = entity("A person's experienced loneliness")) |>
  pause(1.2) |>
  click("systemic-deselect") |>

  say("Record a version, and say what changed", seconds = 0) |>
  click("[data-value=history]") |>
  click(".systemic-add-version input") |>
  type("Added after the first session") |>
  press("Enter") |>
  pause(1.2) |>

  say("Go back to any version, to look at it or to restore it", seconds = 0) |>
  click(".systemic-version:last-child .systemic-view-version") |>
  pause(1.6) |>
  click(".systemic-version-bar button:nth-child(2)") |>
  pause(1) |>

  say("The file is YAML, and shows what changed", seconds = 0) |>
  click("systemic-view-as") |>
  pause(2.6) |>

  # Better no video than one where something did not work.
  expect_js("systemicMap.nodes().length === 9 && systemicMap.edges().length === 8") |>
  expect_js("document.querySelectorAll('.systemic-version').length === 2") |>
  expect_js("document.querySelectorAll('.systemic-added-line').length > 0") |>
  film()
