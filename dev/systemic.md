# The `.systemic` file

Design document. Last updated 2026-12-17.

SYSTEMIC is a Systematic YAML-based Standard for Targeted Explication, Monitoring,
Impact, and Co-creation. This package did not define it, and this is **not its
specification**. It says what we understand of the standard, what the editor does
with it, and where the two differ. For the file that holds the history of a map, see
[sysmap.md](sysmap.md).

The closest there is to a specification is an annotated draft by the authors of the
standard. Each statement here comes from one of these:

| Mark | Source |
| --- | --- |
| **S** | The draft specification, as read on 2026-12-17 |
| **E** | The loneliness example, `inst/examples/example.systemic`, where it differs from the draft |
| **T** | The draft SYSTEMplate, `inst/systemplates/impact-systemplate.yml` |
| **A** | Added by this package. Provisional, and not part of the standard |
| **?** | Our guess |

It describes the editor with #2, #5, #6 and #7, which are ahead of `main`.

## Where the editor differs from the standard

The short version. Nothing in a file is lost because of these: what the editor does
not know, it keeps.

| The standard | The editor |
| --- | --- |
| Colors are `pencolor` and `fontcolor` | Reads them, and adds new ones as `color` and `fgcolor` |
| Entities and relationships can have their own aesthetics | Not drawn |
| Levels and clusters have aesthetics | Not drawn |
| The label of a type is shown for relationships that have none | Nothing is shown |
| A justification for each entity and relationship | Reasons, in the `.sysmap` file only. See [To decide](#to-decide) |
| `entity_positions` is what people think | `entity_position` is where the entity is drawn |
| Entities refer to clusters and sources | These references are not checked |

## Overview

A file is YAML, with everything under one `SYSTEMIC` node (S):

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
  levels: []               # personal, community, national...
  clusters: []             # entities to show together
  global_aesthetics: {}    # how the map looks
```

Which sections and fields are required is not stated. The editor starts a new map
with `systemic_version`, `metadata`, and the entities, relationships and their types.

**Entities and relationships** are called that because it is more familiar to many
people than nodes and edges. Both pairs mean the same (S).

**Names.** Fields start with the name of what they belong to, in the singular:
`entity_label`, `relationship_from`, `level_id` (S).

**Identifiers** match `[a-zA-Z][a-zA-Z0-9_]*` (S). We also check that they are unique
in their section (?). An entity and a relationship must not share one, or the
relationship is not drawn (A).

**Quotes.** Text that can have spaces or quotes is always quoted, and only identifiers
are not (S). The editor only writes quotes where YAML needs them, which means the same.

## Fields

### The project: `metadata`

| Field | Content | |
| --- | --- | --- |
| `project_title`, `project_url`, `project_version`, `project_id` | Text | S |
| `project_contributors` | Sequence of `person_id`, `person_name`, `person_url`. The identifier can be a ShORCID | S |
| `project_repositories` | Sequence of `repo_id`, `repo_label`, `repo_url`, `repo_description` | S |

### The round of co-creation: `iteration`

| Field | Content | |
| --- | --- | --- |
| `iteration_cycle` | Integer | S |
| `iteration_contributors` | As `project_contributors` | S |

There is one iteration in a file: the one that the map is at (?).

### `sources`

`source_id`, `source_label`, `source_url` (S). The monitoring and the change of an
entity refer to them.

### `entities`

| Field | Content | |
| --- | --- | --- |
| `entity_id` | Identifier | S |
| `entity_label` | Text, shown on the map | S |
| `entity_description`, `entity_definition` | Any text | S |
| `entity_attributes` | Sequence of anything, with names chosen by the user | S |
| `entity_temporality` | Text, such as `state` or `process` | S |
| `entity_type` | Identifier of one of the `entityTypes` | S |
| `entity_level` | Identifier of one of the `levels`. The example has `personal` and `neighbourhood`, without defining them | S, E |
| `entity_cluster` | Identifier of one of the `clusters` | S |
| `entity_geo` | `entity_geo_lat`, `entity_geo_long`: a place on a geographical map | S |
| `entity_time` | `entity_time`: a date and time, such as `20261105T0800Z` | S |
| `entity_monitoring` | Sequence of `entity_mon_descr`, how to measure it, and `entity_mon_sources` | S |
| `entity_change` | Sequence of `entity_change_principle`, what one can do to change it, and `entity_change_sources` | S |
| `entity_formalization` | For simulations. Will not be implemented yet | S |
| `entity_ucid_url`, `entity_ontology_url` | Links to external repositories | S |
| `entity_aesthetics` | How it looks | S |
| `entity_status` | `new`, `updated` or `removed` | S |
| `entity_discussion` | `entity_discussion_date`, and `entity_positions`: who thinks what | S |
| `entity_decision` | `entity_justification`: why | S |
| `entity_position` | `x` and `y` of its centre on the map. `y` goes down | A |

The status, the discussion and the decision document the co-creation.

### `relationships`

| Field | Content | |
| --- | --- | --- |
| `relationship_id` | Identifier | S |
| `relationship_from`, `relationship_to` | Identifiers of entities | S |
| `relationship_type` | Identifier of one of the `relationshipTypes` | S |
| `relationship_label`, `relationship_description` | Text, instead of that of the type | S |
| `relationship_attributes` | As for entities | S |
| `relationship_conditionality` | When the relationship is followed: `relationship_conditionality_id` and `_narrative`. To be revisited later | S |
| `relationship_formalization` | For simulations. Will not be implemented yet | S |
| `relationship_aesthetics` | How it looks | S |
| `relationship_status` | `new`, `updated` or `removed`. Assumed to be `new` if there is none | S |
| `relationship_discussion`, `relationship_decision` | As for entities | S |

### `entityTypes`, `relationshipTypes`, `levels`, `clusters`

Each has an identifier, a label, a description, and aesthetics (S):

| Section | Fields |
| --- | --- |
| `entityTypes` | `entityType_id`, `_label`, `_description`, `_aesthetics` |
| `relationshipTypes` | `relationshipType_id`, `_label`, `_description`, `_aesthetics` |
| `levels` | `level_id`, `_label`, `_description`, `_aesthetics` |
| `clusters` | `cluster_id`, `_label`, `_description`, and `entity_cluster_aesthetics` |

There are no predefined levels (S). Clusters group entities together visually (S).

## Aesthetics

Aesthetics are attributes of [Dot](https://graphviz.org/docs/nodes/), the language
of Graphviz (S). They come from several places. The last one that sets an attribute
wins, and an attribute that is missing or null is inherited (S):

1. the SYSTEMplate, outside of the file,
2. `global_aesthetics`: `aesthetics_graph`, `aesthetics_node`, `aesthetics_edge`,
3. the level,
4. the cluster,
5. the type,
6. the entity or the relationship itself.

### What the editor draws

| Source | Drawn |
| --- | --- |
| SYSTEMplate | No. The default shape is a hexagon, as in the draft |
| `aesthetics_node`, `aesthetics_edge` | Yes |
| `aesthetics_graph` | Only `splines: curved`. Not `bgcolor` or `engine` |
| Levels, clusters | No |
| Types | Yes |
| Entity or relationship itself | No |

### Names of attributes

The sources do not agree with each other, or with Dot:

| | Draft specification | Example | SYSTEMplate | Editor | Dot |
| --- | --- | --- | --- | --- | --- |
| Text | `fontcolor`, `fgcolor` | `fgcolor` | `fontcolor` | both | `fontcolor` |
| Border or line | `pencolor` | `color` | `pencolor` | both | `color` |
| Fill | `fillcolor` | `fillcolor` | `fillcolor` | `fillcolor` | `fillcolor` |
| Line style | | | `linetype` | `style` | `style` |

In Dot, `pencolor` is only for the border of clusters.

When a color is changed, the editor keeps the name that the map uses. If a map has both
names for the same thing, `fgcolor` and `color` are used.

The editor also knows `shape`, `fontsize`, `fontname`, `penwidth`, `arrowhead` and
`arrowtail`. The values of the SYSTEMplate are understood, for shapes and arrows. The
alpha channel of colors is ignored.

If the text of an entity would be hard to read on its fill, it is shown in black or
white. The file keeps the color that was asked for.

## Reading and writing

- **What we do not know is kept**: fields, whole sections, and what is next to the
  `SYSTEMIC` node. Any field can be added in the editor.
- **What is lost**: YAML comments, and the layout of the text.
- YAML is read as version 1.2: only `true` and `false` are logical, so that `no` and
  `y` stay text.
- `systemic_version` is kept, and not checked.

## Checks

They are reported, and never prevent opening or saving a map.

| Severity | Problem |
| --- | --- |
| Error | An identifier is missing, malformed, or used twice in a section |
| Error | A relationship has an end that is missing, or is not an entity |
| Error | A relationship has the identifier of an entity |
| Warning | A type or a level is used, and not defined |

## Removed items

Entities and relationships with the status `removed` stay in the file, and are out
of the map. See [Removed items](sysmap.md#removed-items).

## To decide

For the authors of the standard:

1. **Justifications and reasons.** The standard has a place for why, in
   `entity_decision` and `relationship_decision`. The editor asks why something was
   added, removed, restored or edited, and only keeps the answer in the history of the
   `.sysmap` file. Is it the same thing? Suggestion: keep the reasons of each version
   in the history, and also write the last one as the justification of the item, so
   that a `.systemic` file says why too. It would then be shared with the map, which
   people must know when they write it.
2. **One vocabulary for aesthetics.** Suggestion: the names of Dot, `fontcolor`,
   `color` and `style`, as the draft says that it uses Dot. The editor reads both names
   of the colors, but not `linetype`.
3. **Status and iterations.** Is a status relative to the previous iteration? When
   does `new` end? Does `removed` mean that the item stays in the file, as the editor
   does?
4. **`entity_position` and `entity_positions`.** Ours is a place, the other is what
   people think. Suggestion: rename ours while few maps have it, for example to
   `entity_layout`. Can it be in the standard?
5. **What is required**, and what is optional?
6. **Levels.** Must the levels that entities use be defined?
7. **Sources** of an entity or a relationship itself, rather than of its monitoring or
   change. Is there a need?

Details of the draft that may be mistakes:

8. `erelationship_positions`, for `relationship_positions`.
9. In `entity_positions`, the person and the description are two items of the sequence,
   so nothing says that they go together when there are several. Same for
   relationships. Suggestion: one item for each position.
10. In `entity_attributes`, `sub_attribute_1` is next to `nested_attribute_name`, and
    not in it. It has to be indented more.
11. `entity_time` has a field of the same name in it.
12. `entity_cluster_aesthetics`, where the other sections would have
    `cluster_aesthetics`.
13. `shape: "round"` is not a shape of Dot.

For this package:

14. **Draw what the standard has**: the aesthetics of entities, relationships, levels
    and clusters, and the label of the type of a relationship.
15. **Check the references** to clusters and sources.
16. **`systemic_version`.** Suggestion: warn when a file has a version that the
    package does not know.

## Ideas, and where they could go

From the [issues](https://codeberg.org/R-packages/systemic/issues):

- Geographical maps ([#8](https://codeberg.org/R-packages/systemic/issues/8)):
  `entity_geo` is there for this.
- Weights of relationships ([#13](https://codeberg.org/R-packages/systemic/issues/13),
  [#14](https://codeberg.org/R-packages/systemic/issues/14)): `relationship_attributes`
  can hold them, if a name is agreed on.
- Loops that have a name ([#11](https://codeberg.org/R-packages/systemic/issues/11)):
  the standard has no place for these.
