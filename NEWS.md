# systemic (development version)

* `run_systemic()` launches an editor for SYSTEMIC maps.
* `read_systemic()` returns the content of the file as is, so that `write_systemic()`
  loses nothing but comments, not even what is next to the `SYSTEMIC` node. Use `systemic_tables()` for tibbles.
* `validate_systemic()` checks identifiers and references, and reports relationships
  that have the identifier of an entity, as they cannot be drawn.
* The editor records versions of a map, and saves them in a `.sysmap` file
  (provisional).
* A version can say why each entity or relationship was added, removed or edited.
  The dialog that asks for it when an item is removed can be turned off.
  `.sysmap` files are now version 0.2. Files of version 0.1 can still be opened.
* Removed entities and relationships stay in the file, with the status `removed`,
  and can be restored, with or without their relationships, or deleted permanently
  from the Removed tab.
* The editor is available in English and Dutch.
* The text of entities is always readable on their fill.
* Relationship types can have a line style and an arrow. Relationships are curved
  when the `aesthetics_graph` of the map has `splines: curved`.
* The editor asks before unsaved changes are lost.
* A status bar shows the file, what is not saved, and the size of the map.
* The Tour button starts a tour of the editor, with the loneliness example.
