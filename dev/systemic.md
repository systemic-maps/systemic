# The `.systemic` file

Design document, **reverse engineered**. Last updated 2026-12-17.

SYSTEMIC is a Systematic YAML-based Standard for Targeted Explication, Monitoring,
Impact, and Co-creation. This package did not define it, and this is **not its
specification**. It says what we understand of it, from what we have, so that the
authors of the standard can correct it. For the file that holds the history of a
map, see [sysmap.md](sysmap.md).

Each statement comes from one of these:

| Mark | Source |
| --- | --- |
| **E** | The example of the standard, `inst/examples/example.systemic`: a field, or a comment that states a rule |
| **T** | The draft SYSTEMplate, `inst/systemplates/impact-systemplate.yml` |
| **A** | Added by this package. Provisional, and not part of the standard |
| **?** | Our guess |

It describes the editor with #2 and #5, which are ahead of `main`.

## Overview

A file is YAML, with everything under one `SYSTEMIC` node (E):

```yaml
SYSTEMIC:
  systemic_version: "1.0"
  metadata: {}             # the project
  iteration: {}            # the round of co-creation
  sources: []              # what the map is based on
  entities: []             # things that exist
  relationships: []        # how they are related
  entityTypes: []
  relationshipTypes: []
  levels: []               # personal, societal...
  clusters: []             # entities to show together
  global_aesthetics: {}    # how the map looks
```

Which sections and fields are required is not stated. The editor starts a new map
with `systemic_version`, `metadata`, and the entities, relationships and their types.

**Names.** Fields start with the name of what they belong to, in the singular:
`entity_label`, `relationship_from`, `level_id` (E). This makes a field clear on its
own, for example as the column of a table.

**Identifiers.** An entity identifier must match `[a-zA-Z][a-zA-Z0-9_]*` (E). We
check this for the items of every section, and that they are unique in their
section (?). An entity and a relationship must not share one either, or the
relationship is not drawn (A).

## Fields

### The project: `metadata`

| Field | Content | |
| --- | --- | --- |
| `project_title`, `project_url`, `project_version`, `project_id` | Text | E |
| `project_contributors` | Sequence of `person_id`, `person_name`, `person_url`. The identifier can be a ShORCID | E |
| `project_repositories` | Sequence of `repo_id`, `repo_label`, `repo_url`, `repo_description` | E |

### The round of co-creation: `iteration`

| Field | Content | |
| --- | --- | --- |
| `iteration_cycle` | Integer | E |
| `iteration_contributors` | As `project_contributors` | E |

There is one iteration in a file: the one that the map is at (?).

### `sources`

`source_id`, `source_label`, `source_url` (E). Nothing refers to a source in the
example.

### `entities`

| Field | Content | |
| --- | --- | --- |
| `entity_id` | Identifier | E |
| `entity_label` | Text, shown on the map | E |
| `entity_description`, `entity_definition` | Any text | E |
| `entity_temporality` | Text, such as `state` or `process` | E |
| `entity_type` | Identifier of one of the `entityTypes` | E |
| `entity_level` | Text, such as `personal` or `societal`. Identifier of one of the `levels` (?) | E |
| `entity_monitoring` | Sequence, with an `entity_mon_descr`: how to measure it | E |
| `entity_status` | `new`, `updated` or `removed`. "Co-creation documentation" | E |
| `entity_position` | `x` and `y` of its centre on the map. `y` goes down | A |

### `relationships`

| Field | Content | |
| --- | --- | --- |
| `relationship_id` | Identifier | E |
| `relationship_from`, `relationship_to` | Identifiers of entities | E |
| `relationship_type` | Identifier of one of the `relationshipTypes` | E |
| `relationship_label`, `relationship_description` | Text | A |
| `relationship_status` | `removed`, as for entities | A |

### `entityTypes`, `relationshipTypes`, `levels`, `clusters`

Each has an identifier, a label, a description, and aesthetics (E):

| Section | Fields |
| --- | --- |
| `entityTypes` | `entityType_id`, `_label`, `_description`, `_aesthetics` |
| `relationshipTypes` | `relationshipType_id`, `_label`, `_description`, `_aesthetics` |
| `levels` | `level_id`, `_label`, `_description`, `_aesthetics` |
| `clusters` | `cluster_id`, `_label`, `_description`, and `entity_cluster_aesthetics` |

There are no predefined levels (E). Clusters group entities together visually (E).

## Aesthetics

Aesthetics are attributes of [Dot](https://graphviz.org/docs/nodes/), the language
of Graphviz (E). They come from several places. The last one that sets an attribute
wins (E, T):

1. the SYSTEMplate, outside of the file,
2. `global_aesthetics`: `aesthetics_graph`, `aesthetics_node`, `aesthetics_edge`,
3. the level,
4. the cluster,
5. the type,
6. the entity or the relationship itself. The example does not show the name of this
   field.

### What the editor draws

| Source | Drawn |
| --- | --- |
| SYSTEMplate | No. The default shape is a hexagon, as in the draft |
| `aesthetics_node`, `aesthetics_edge` | Yes |
| `aesthetics_graph` | Only `splines: curved`. Not `bgcolor` or `engine` |
| Levels, clusters | No |
| Types | Yes |
| Entity or relationship itself | No |

| For | Attributes |
| --- | --- |
| Entities | `fillcolor`, `fgcolor`, `color`, `shape`, `fontsize`, `fontname`, `penwidth` |
| Relationships | `color`, `fgcolor`, `style`, `arrowhead`, `arrowtail`, `fontsize`, `fontname`, `penwidth` |

- `fgcolor` is the color of the text. Dot calls it `fontcolor`.
- The values of the SYSTEMplate are understood too, for shapes and arrows.
- The alpha channel of colors is ignored.
- If the text of an entity would be hard to read on its fill, it is shown in black
  or white. The file keeps the color that was asked for.

## Reading and writing

- **What we do not know is kept**, in any section: fields, and whole sections.
  Any field can be added in the editor.
- **What is lost**: YAML comments, the layout of the text, and anything that is
  next to the `SYSTEMIC` node rather than in it.
- YAML is read as version 1.2: only `true` and `false` are logical, so that `no` and
  `y` stay text.
- `systemic_version` is kept, and not checked.

## Checks

They are reported, and never prevent opening or saving a map.

| Severity | Problem |
| --- | --- |
| Error | An identifier is missing, malformed, or used twice in a section |
| Error | A relationship has an end that is missing, or is not an entity |
| Warning | A type or a level is used, and not defined |

The example has warnings: its entities are at the levels `personal` and
`neighbourhood`, and only `level_id_1` is defined.

## Removed items

Entities and relationships with the status `removed` stay in the file, and are out
of the map. See [Removed items](sysmap.md#removed-items).

## To decide

For the authors of the standard:

1. **Is there a specification**, other than the example? What is required, and what
   is optional?
2. **Clusters.** How does an entity say which cluster it is in? Nothing in the
   example does. Is `entity_cluster_aesthetics` meant to be `cluster_aesthetics`?
3. **Levels.** Must the levels that entities use be defined?
4. **Sources.** What refers to them: entities, relationships, or both?
5. **Status and iterations.** Is a status relative to the previous iteration? Can
   relationships have one? Does `removed` keep an entity in the file?
6. **What the example announces, and does not show.** Its introduction says that
   entities can be linked to ontologies and CoRes, and that SYSTEMIC specifies how they
   can be changed. Which fields are these?
7. **One vocabulary for aesthetics.** The SYSTEMplate and the example use different
   names for the same things:

   | | SYSTEMplate | Example, editor | Dot |
   | --- | --- | --- | --- |
   | Text | `fontcolor` | `fgcolor` | `fontcolor` |
   | Border or line | `pencolor` | `color` | `color` |
   | Line style | `linetype` | `style` | `style` |

   Suggestion: the names of Dot, as the example says that it uses them. `fgcolor`
   could still be read.
8. **Entities or nodes.** The map has `entities` and `relationships`, its aesthetics
   have `aesthetics_node` and `aesthetics_edge`. Is the difference on purpose?
9. **Additions of the editor.** Can `entity_position`, `relationship_label`,
   `relationship_description` and `relationship_status` be in the standard? Positions
   could be elsewhere, if a map can have several layouts.

For this package:

10. **Content next to the `SYSTEMIC` node** is lost without a word. Suggestion: keep
    it, or at least warn.
11. **`systemic_version`.** Suggestion: warn when a file has a version that the
    package does not know.
12. **An entity and a relationship with the same identifier.** The relationship is not
    drawn, and Checks does not say so. Suggestion: report it as an error.

## Ideas that need new fields

From the [issues](https://codeberg.org/R-packages/systemic/issues):

- weights of relationships, for their diversity or for an external model
  ([#13](https://codeberg.org/R-packages/systemic/issues/13),
  [#14](https://codeberg.org/R-packages/systemic/issues/14)),
- loops that have a name ([#11](https://codeberg.org/R-packages/systemic/issues/11)),
- places on a geographical map ([#8](https://codeberg.org/R-packages/systemic/issues/8)).
