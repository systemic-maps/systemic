# systemic (development version)

* `run_systemic()` launches an editor for SYSTEMIC maps.
* `read_systemic()` returns the content of the file as is, so that `write_systemic()`
  loses nothing but comments. Use `systemic_tables()` for tibbles.
* `validate_systemic()` checks identifiers and references.
* The editor records versions of a map, and saves them in a `.sysmap` file
  (provisional).
* The editor is available in English and Dutch.
* The text of entities is always readable on their fill.
* Colors can be `fontcolor` and `pencolor`, as in the draft of the standard, or
  `fgcolor` and `color`. The editor keeps the names that a map uses.
* Relationship types can have a line style and an arrow. Relationships are curved
  when the `aesthetics_graph` of the map has `splines: curved`.
* `example_systemic("obesity")` is an excerpt of the Foresight Obesity System Map.
* The editor asks before unsaved changes are lost.
* A status bar shows the file, what is not saved, and the size of the map.
* The Tour button starts a tour of the editor, with the loneliness example.
