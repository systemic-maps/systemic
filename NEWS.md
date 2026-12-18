# systemic (development version)

* `run_systemic()` launches an editor for SYSTEMIC maps.
* `read_systemic()` returns the content of the file as is, so that `write_systemic()`
  loses nothing but comments, not even what is next to the `SYSTEMIC` node. Use `systemic_tables()` for tibbles.
* `validate_systemic()` checks identifiers and references, and reports relationships
  that have the identifier of an entity, as they cannot be drawn.
* The place of an entity on the map is in `entity_layout` (provisional). It was
  `entity_position`, too close to `entity_positions` in the standard, which is what
  people think of an entity. The old name is not read anymore.
* The editor records versions of a map, and saves them in a `.sysmap` file
  (provisional).
* A version can say why each entity or relationship was added, removed or edited.
  The dialog that asks for it when an item is removed can be turned off.
  `.sysmap` files are now version 0.2. Files of version 0.1 can still be opened.
* Removed entities and relationships stay in the file, with the status `removed`,
  and can be restored, with or without their relationships, or deleted permanently
  from the Removed tab.
* A button shows or hides the text of the map. Text that is hidden, or too small to
  read, shows when pointing at an entity or a relationship.
* Earlier versions can be seen without restoring them, from the History tab. They are
  read-only, as a map, or as YAML with what changed since the version before.
* The editor is available in English and Dutch.
* The Project tab has a form for the contributors and the repositories of the project.
* The types are in the Project tab, after the contributors and the repositories. The
  parts of the tab fold, and long lists of types scroll.
* The text of entities is always readable on their fill.
* Each type is on one line, with its colors. It opens to be edited.
* Colors have the names of the draft of the standard: `fontcolor` for text, and
  `pencolor` for borders and lines. `fgcolor` and `color` are not drawn anymore.
* A SYSTEMplate says how maps look when they do not say it themselves. The Template
  menu chooses the one of the map, if any. The map keeps its identifier (provisional).
  `run_systemic(systemplates = )` adds those of a folder. The fonts of templates are
  not loaded yet.
* The background of the map is the `bgcolor` of its `aesthetics_graph`.
* The aesthetics of levels, clusters, entities and relationships are drawn, with the
  precedence of the standard.
* A relationship without a label shows the label of its type, unless its
  `relationship_label` is `""`.
* Relationship types can have a line style and an arrow. Relationships are curved
  when the `aesthetics_graph` of the map has `splines: curved`.
* The editor asks before unsaved changes are lost.
* What is selected is shown in a panel at the right of the map. The tabs, which are
  about the whole map, are at the left, and can be closed. Help is in the "?" menu.
* A status bar shows the problems in the map, the file, what is not saved, and the
  size of the map.
* "View as YAML" shows the file in the place of the map, with its syntax highlighted,
  at what is selected.
* The Project tab has the title, link, version and identifier of the project, which
  are also at the top of the editor.
* The Tour button starts a tour of the editor, with the loneliness example. It opens
  the types where they are edited, and shows the Template menu.
