# systemic (development version)

* `run_systemic()` launches an editor for SYSTEMIC maps.
* `read_systemic()` returns the content of the file as is, so that `write_systemic()`
  loses nothing but comments, not even what is next to the `SYSTEMIC` node. Use `systemic_tables()` for tibbles.
* `validate_systemic()` checks identifiers and references, and reports relationships
  that have the identifier of an entity, as they cannot be drawn.
* The editor records versions of a map, and saves them in a `.sysmap` file
  (provisional).
* The editor is available in English and Dutch.
* The text of entities is always readable on their fill.
* Each type is on one line, with its colors. It opens to be edited.
* Relationship types can have a line style and an arrow. Relationships are curved
  when the `aesthetics_graph` of the map has `splines: curved`.
* The editor asks before unsaved changes are lost.
* What is selected is shown in a panel at the right of the map. The tabs, which are
  about the whole map, are at the left, and can be closed. Help is in the "?" menu.
* A status bar shows the problems in the map, the file, what is not saved, and the
  size of the map.
* "View as YAML" shows the file in the place of the map, with its syntax highlighted,
  at what is selected.
* The Tour button starts a tour of the editor, with the loneliness example.
