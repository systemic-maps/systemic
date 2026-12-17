# SYSTEMplates

Design document. Status: **provisional**. The first steps are in #16, and the rest is a
proposal.
Last updated 2026-12-17.

A SYSTEMplate says how maps look when they do not say it themselves, so that the maps
of a group look alike. This says what we understand of templates, and how they could
work in the editor. A map does not need one. For the maps, see [systemic.md](systemic.md).

There is one template so far, a draft by the authors of the standard:
[`impact-systemplate.yml`](https://codeberg.org/R-packages/systemic/src/branch/main/inst/systemplates/impact-systemplate.yml).
What is marked **T** comes from it, and **S** from the draft specification of the
standard. The rest is what we suggest.

## Like CSS

Aesthetics work like style sheets. Several places can set the same attribute, and the
last one wins (S, T):

| | Where | Sets the look of | In CSS, this would be |
| --- | --- | --- | --- |
| 1 | SYSTEMplate | All maps that use it | The style sheet of a site |
| 2 | `global_aesthetics` | The map | A rule for `body` |
| 3 | `level_aesthetics` | Entities of a level | A class |
| 4 | `entity_cluster_aesthetics` | Entities of a cluster | A class |
| 5 | `entityType_aesthetics`, `relationshipType_aesthetics` | Items of a type | A class |
| 6 | `entity_aesthetics`, `relationship_aesthetics` | One item | A `style` attribute |

Relationships have no level or cluster, so 3 and 4 are for entities only.

Each attribute is looked up on its own. With this template, and this map:

```yaml
# template                      # map
entities:                       entityTypes:
  shape: "hexagon"                - entityType_id: food
  fillcolor: "#FFFFFFFF"            entityType_aesthetics:
  pencolor: "#000000FF"               fillcolor: "#EDE9F1"
                                entities:
                                  - entity_id: lock_in
                                    entity_type: food
                                    entity_aesthetics:
                                      shape: "ellipse"
```

`lock_in` is an ellipse (itself), filled with `#EDE9F1` (its type), with a black border
(the template).

It is simpler than CSS in two ways:

- **The order is fixed.** It does not depend on how precise a rule is, or on the order
  of the file, and nothing is like `!important`. A type always wins over a level.
- **There are no selectors.** A template can only speak of all entities, or all
  relationships. See [To decide](#to-decide).

An attribute that is missing or null is inherited (S). There is one exception to the
whole: if the text of an entity would be hard to read on its fill, the editor shows it
in black or white. This is done last, on the result.

## The file

YAML, with everything under one `SYSTEMplate` node (T):

| Field | Content |
| --- | --- |
| `systemplate_version` | Version of the format |
| `identifier`, `version` | Which template this is, such as `impact_86fxw5q9`, and its version |
| `label`, `description`, `url` | Text |
| `contributors` | Sequence of `person_id`, `person_name`, `person_url` |
| `graph` | `bgcolor` |
| `entities` | `shape`, `fillcolor`, `pencolor`, `fontcolor`, `fontname`, `fonturl` |
| `relationships` | `linetype`, `penwidth`, `pencolor`, `arrowhead`, `arrowtail` |

Values (T), and what the editor makes of them:

| Attribute | Values | Editor |
| --- | --- | --- |
| Colors | Hexadecimal, with an optional alpha channel | Alpha is ignored |
| `shape` | `rectangle`, `ellipse`, `hexagon`, `round rectangle`, `diamond`, `octagon`, `triangle` | All |
| `linetype` | `solid`, `dashed`, `dotted`, `invis` | All but `invis`. It is called `style` in maps |
| `penwidth` | A number | Yes |
| `arrowhead`, `arrowtail` | `arrow`, `none`, `triangle`, `circle`, `diamond`, `square`, `tee` | All |
| `fontname` | The name of a font | Only if the computer has it, or else Helvetica |
| `fonturl` | Address of a web font, or null for a font that comes with the editor | Not read |
| `bgcolor` | Color | Yes |

## How it works

What is in #16, on top of #13, #14 and #15:

1. **A map can have no template.** It is then drawn with the defaults of the editor, and
   its file says nothing about templates. The defaults are a file like any template,
   `inst/systemplates/default.yml`, and not in the code. What a template leaves out also
   comes from them.
2. **A map says which template it uses**, by identifier and version. Nothing in the
   standard does this yet, so this is an addition, and provisional:

   ```yaml
   metadata:
     project_systemplate:
       systemplate_id: impact_86fxw5q9
       systemplate_version: "1.0"
   ```

   Otherwise a map looks different for each person who opens it, depending on their
   settings.
3. **A template is not copied into the map.** Copying it into `global_aesthetics` would
   work everywhere, but the map would no longer follow its template when that changes,
   and nobody could tell what the map itself asks for.
4. **A template that is not found is not an error.** The map is drawn with the defaults,
   and Checks has a warning. Same if its version is not the one that the map asks for.
5. **Templates are found** in the package, and in a folder that is given to
   `run_systemic(systemplates = )`, so that a group can have its own without changing the
   package. They are not downloaded.
6. **The Template menu** chooses the template of the map, or none. This changes what is
   drawn, and the name in the map. Nothing else.
7. **The text of relationships is readable** on the background: black or white if the
   color that is asked for is not.

Not done yet:

- **A copy of the template in `.sysmap` files**, as `systemplate.yml`. The file would then
  look the same for anyone, also years later. A `.systemic` file only names it.
- **Fonts**, see below.
- **A form to edit templates.** It could share the controls of the Types tab.

## Fonts

A web font is the one thing that does not fit in the file. Loading `fonturl` tells
another company, here Google, the address of everyone who opens a map, and does not work
offline. A template from somebody else could also point anywhere.

Suggestion: ship the fonts that templates of the package need, starting with Lexend Deca,
whose license (OFL) allows it, and do not load `fonturl` unless the user agrees.

## To decide

For the authors of the standard:

1. **How does a map name its template?** See 2 above. Is it one template for each map, or
   a setting of the application, or both?
2. **Can a template style types?** Now it can only say how *all* entities look. A group
   probably wants all its maps to draw a positive influence the same way. Suggestion:
   let a template have `entityTypes` and `relationshipTypes`, with the same fields as a
   map. They would come just before the types of the map. The identifiers of types then
   have to be shared by the maps.
3. **The same names as in maps.** Suggestion: use those of the standard, so that a
   part can be moved from one to the other:

   | SYSTEMplate | Map |
   | --- | --- |
   | `graph`, `entities`, `relationships` | `aesthetics_graph`, `aesthetics_node`, `aesthetics_edge` |
   | `linetype` | Not named in the draft. `style` in Dot, and in the editor |
   | `identifier`, `version`, `label` | Would be `systemplate_id`, and so on. `systemplate_version` is taken, by the version of the format |

4. **The background of the light template** is `#000000FF`, which is black, and so are
   its lines and arrows: they cannot be seen, unless the map has colors for them. Is it meant to be white, `#FFFFFFFF`?
5. **`fontsize`, and the width of borders**, are not in the template. Is this on purpose?
   What a template can set could be the same list as for maps.
6. **`invis`.** What are invisible relationships for? In Graphviz they help to place
   things, and the editor has positions for that.

Details:

7. The comments of the template link to the documentation of Cytoscape, the desktop
   application. The editor uses [Cytoscape.js](https://js.cytoscape.org/), where some
   values have other names: `delta` is `triangle`, and `T` is `tee`.
8. `penwidth` is text, `"2"`. Suggestion: a number.

For this package:

9. **Other layers of the editor.** The colors that show what is selected are always on top,
   and not in a template. Should they be, for a dark template?
