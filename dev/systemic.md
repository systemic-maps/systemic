# The `.systemic` file

Design document. Last updated 2026-12-17.

SYSTEMIC is a Systematic YAML-based Standard for Targeted Explication, Monitoring,
Impact, and Co-creation. This package did not define it, and this is **not its
specification**. It says what we understand of the standard, what the editor does
with it, and where the two differ. For the file that holds the history of a map, see
[sysmap.md](sysmap.md), and for how maps look by default, see
[systemplate.md](systemplate.md).

The closest there is to a specification is an annotated draft by the authors of the
standard. **We take it as the truth**: where the editor or the examples differ from it,
they are what has to change. Each statement here comes from one of these:

| Mark | Source |
| --- | --- |
| **S** | The draft specification, as read on 2026-12-17 |
| **E** | The loneliness example, `inst/examples/example.systemic`, where it adds something |
| **T** | The draft SYSTEMplate, `inst/systemplates/impact-systemplate.yml` |
| **A** | Added by this package. Provisional, and not part of the standard |
| **?** | Our guess |

It describes the editor with #2, #5 and #13 to #17, which are ahead of `main`.

## Where the editor differs from the standard

The short version. Nothing in a file is lost because of these: what the editor does
not know, it keeps.

| The standard | The editor |
| --- | --- |
| A justification for each entity and relationship | Reasons, in the `.sysmap` file only. See [To decide](#to-decide) |
| No place for where an entity is drawn | `entity_layout` |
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
| `project_systemplate` | `systemplate_id` and `systemplate_version`, if the map has a template | A |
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
| `entity_layout` | `x` and `y` of its centre on the map. `y` goes down | A |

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

1. the [SYSTEMplate](systemplate.md), outside of the file,
2. `global_aesthetics`: `aesthetics_graph`, `aesthetics_node`, `aesthetics_edge`,
3. the level,
4. the cluster,
5. the type,
6. the entity or the relationship itself.

### What the editor draws

| Source | Drawn |
| --- | --- |
| SYSTEMplate | Yes, if the map has one, see [systemplate.md](systemplate.md) |
| `aesthetics_node`, `aesthetics_edge` | Yes |
| `aesthetics_graph` | `bgcolor`, and `splines: curved`. Not `engine` |
| Levels, clusters | Yes, on their entities. There is no box around a cluster |
| Types | Yes |
| Entity or relationship itself | Yes |

A relationship without a label shows the one of its type. An empty
`relationship_label` hides it (A).

### Names of attributes

| | Standard, and editor | SYSTEMplate | Dot |
| --- | --- | --- | --- |
| Text | `fontcolor` | `fontcolor` | `fontcolor` |
| Border or line | `pencolor` | `pencolor` | `color` |
| Fill | `fillcolor` | `fillcolor` | `fillcolor` |
| Line style | `style` (?) | `linetype` | `style` |

In Dot, `pencolor` is only for the border of clusters, so a map cannot be given to
Graphviz as is.

The editor and the examples had `fgcolor` and `color` at first. These are not drawn
anymore. The draft still has one `fgcolor`, for entity types: we take it as a leftover
([R-packages/systemic#16](https://codeberg.org/R-packages/systemic/issues/16)).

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
2. **Line style.** The draft does not name it. The editor uses `style`, as in Dot, and
   the SYSTEMplate has `linetype`. Which one is it?
3. **Status and iterations.** Is a status relative to the previous iteration? When
   does `new` end? Does `removed` mean that the item stays in the file, as the editor
   does?
4. **`entity_layout`**, where an entity is drawn. Can it be in the standard? It was
   `entity_position` at first, too close to `entity_positions`, what people think.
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
14. `fgcolor`, in `entityType_aesthetics`, for `fontcolor`.

For this package:

15. **Forms** for levels, clusters, and the aesthetics of entities and relationships.
    These can only be edited as other fields, or not at all.
16. **Check the references** to clusters and sources.
17. **`systemic_version`.** Suggestion: warn when a file has a version that the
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
