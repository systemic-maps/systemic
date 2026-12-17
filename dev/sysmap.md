# The `.sysmap` file

Design document. Status: **provisional**, version 0.2 of the format.
Last updated 2026-12-17.

This says what a `.sysmap` file is, why it is that way, and what is still to
decide. For the maps that are in it, see [systemic.md](systemic.md).

It describes where the work is going, which is ahead of `main`:

| Part | Code | State |
| --- | --- | --- |
| Versions | `R/sysmap.R` | On `main` |
| Reasons | `R/reasons.R` | In review, [#2](https://github.com/systemic-maps/systemic/pull/2) |
| Removed items | `R/removed.R` | Draft, [#5](https://github.com/systemic-maps/systemic/pull/5) |

## Why another file

A `.systemic` file describes a system map as it is. It does not say how the map
came to be: what it was before, what changed, and why. In a co-creation process,
that matters as much as the result.

A `.sysmap` file keeps a map together with its history, in one file that can be
sent to somebody else.

| | `.systemic` | `.sysmap` |
| --- | --- | --- |
| Holds | one map | a map, its earlier versions, and why it changed |
| Format | YAML, the SYSTEMIC standard | zip archive of `.systemic` files and an index |
| Read by | any tool that reads SYSTEMIC | this package, or any unzip tool and text editor |
| For | exchange, analysis, other tools | working on a map over time |

## Principles

1. **`.systemic` stays plain.** The history and its reasons are not in it. A map can
   always be saved as a `.systemic` file, without them.
2. **Readable without this package.** Unzip it, and everything is YAML text.
3. **Versions are whole files, not differences.** Any of them can be taken out
   of the archive, and opened on its own.
4. **What can be computed is not stored.** The changes of a version are found by
   comparing it with the previous one. Storing them too could contradict the maps.
5. **History is only added to.** Restoring a version adds a new one. The editor
   has no way to change or delete a recorded version.

## Layout

```
map.systemic            the current map
history/index.yml       the list of versions
history/0001.systemic   the first version
history/0002.systemic   the second one, and so on
```

`map.systemic` is there so that the current map can be found without reading the
index. Saving records a version if the map changed since the last one, so it is
the same as the last version. The one exception is the position of entities that
had none: the editor places them, and does not count it as a change.

The first version of a map that was opened from a `.systemic` file is the text of
that file as it was, with its YAML comments. Later versions do not have comments.

## The index

```yaml
sysmap_version: '0.2'
versions:
  - version: 1
    date: '2026-12-17T13:31:22Z'
    message: Opened example.systemic
    file: history/0001.systemic
  - version: 2
    date: '2026-12-17T13:31:22Z'
    message: Neighbourhood workshop
    file: history/0002.systemic
    reasons:
      - section: entities
        id: entity_01
        change: added
        reason: Two participants raised it
      - section: entities
        id: literacy_86798xl7
        change: removed
        reason: Covered by digital exclusion
```

| Field | Content |
| --- | --- |
| `sysmap_version` | Version of this format, as text |
| `version` | Integer, one more than the highest so far |
| `date` | When it was recorded, in UTC |
| `message` | What the version is about, for the version as a whole |
| `file` | Path in the archive |
| `reasons` | Optional. Why some of the changes were made |

### Reasons

A reason is about one change since the previous version:

- `section` is `entities` or `relationships`,
- `id` is the identifier of the item,
- `change` is `added`, `removed`, `restored` or `edited`,
- `reason` is free text.

Reasons are optional, and only the changes that have one are listed. Moving an
entity is not a change that can be explained.

Relationships that are removed or restored along with an entity are not listed: the
reason of the entity covers them.

**Why not in the `.systemic` file?** A reason is about the step from one version to
the next, not about the map. An entity can be removed, restored and removed again,
each time for another reason. A field of the entity could only hold the last one.

The draft of the standard does have such a field, the justification in
`entity_decision`. How the two go together is the first thing
[to decide](systemic.md#to-decide) about `.systemic` files.

## Removed items

What is removed from a map stays in it, so that it can be restored. This is in the
map itself, in `map.systemic` and in each version, and so in `.systemic` files too:

```yaml
entities:
  - entity_id: literacy_86798xl7
    entity_label: Low literacy
    entity_status: removed
relationships:
  - relationship_id: rel_01
    relationship_from: employment_opportunities_86797rz1
    relationship_to: loneliness_86796mcc
    relationship_status: removed
```

Both fields are in the draft of the standard. They can be `new`, `updated` or
`removed`.

- **Removed items are out of the map** for everything but the file: they are not
  drawn, counted or compared, and their references are not checked. Their identifier
  is still taken, so that the history does not mix up two entities.
- **The relationships of a removed entity are not marked.** They are out of the map
  as long as one of their ends is, and come back with it. Only a relationship that
  was removed on its own has a status.
- **An entity can be restored alone.** Its relationships are then marked as removed,
  and can be restored one by one.
- **A restored item gets the status `updated`.** If it was removed since the last
  version, it gets back the status it had there: nothing happened.
- **What was added since the last version is deleted**, not marked. Otherwise every
  mistake would stay in the file.
- **An item can be deleted permanently**, with its relationships. The earlier
  versions still have it.

The status says *that* an item was removed, in any file. The reason says *why*, and is
only in the `.sysmap` file.

Other tools that read `.systemic` files have to leave out the removed items, and the
relationships of removed entities. Those that do not know about the status show them
as if they were still there.

## Reading and writing

- A file is recognised by its content, a zip archive, and not by its extension.
- Only `map.systemic`, `history/index.yml` and the files that the index names are
  read. Their path must be like `history/0001.systemic`.
- **Anything else is dropped when the file is saved again**: other files in the
  archive, and fields of the index that are not listed above. This differs from
  `.systemic` files, where unknown fields are kept.
- An entry of `reasons` without text is ignored. A file of a version that is missing
  makes the whole `.sysmap` file unreadable in the editor.

## Versions of the format

| Version | Change |
| --- | --- |
| 0.1 | First version |
| 0.2 | `reasons`. Removed items do not change the archive or the index |

- Every version so far can be read, and files are written in the latest one.
- A file with a newer version than the package knows is refused, with a message to
  update. Opening it, and saving it again, would lose what the newer version added.
- Editors from before 0.2 do not check the version. They open 0.2 files, and lose
  the reasons when they save them.

## Size

Whole versions compress well. 100 versions of the loneliness example, which grows
from 8 to 107 entities along the way, are 1.3 MB of text and a file of about
180 KB. It takes about 0.2 seconds to open, on a laptop.

## Limits

- **No merging.** Two people who edit copies of the same file end up with two
  histories. There is no way to bring them together.
- **No authors.** A version does not say who recorded it.
- **Removing is not erasing.** A removed item is still in the file, `.systemic` too.
  One that was deleted permanently is still in the earlier versions. To share a map
  without it, delete it permanently, and save as `.systemic`. This matters if
  something confidential was ever in the map. Reasons are never in `.systemic` files.
- **Automatic messages are in the language of the editor.** "Saved" is written
  as "Opgeslagen" by someone who works in Dutch, and stays so for everybody.

## To decide

1. **The name of the file**
   ([R-packages/systemic#15](https://codeberg.org/R-packages/systemic/issues/15)).
   Suggestion: keep `sysmap`, for **sys**tematic **m**odification, **a**rgument and
   **p**erspective documentation. Changing it is cheap until people have files.
2. **The status of removed items.** Is `removed` meant to keep entities in the file,
   as here? Should a restored entity be `updated`?
3. **Versions and iterations.** The standard has an `iteration`, with a cycle and
   contributors. A version is a save point, and an iteration probably spans many.
   Should a version say which iteration it belongs to? Are `new` and `updated`
   relative to the previous iteration?
4. **Authors.** Should a version, or a reason, say who it is from? The contributors
   of the project or of the iteration could be used, by their `person_id`, as the
   standard does for what people think of an entity. This puts personal data in the file.
5. **Reasons for other changes.** Types, levels and metadata change too. Should
   these have reasons? Suggestion: not for now, the message of the version can say.
6. **Unknown content.** Should it be kept, as in `.systemic` files? Suggestion: yes,
   before 1.0, so that other tools can add to a file.
7. **Automatic messages.** Suggestion: mark them as such in the index, so that the
   editor can show them in the language of the reader.

## Before 1.0

The format stays provisional until:

- the decisions above are made, the name first,
- it was used for real maps, by people other than its authors,
- reading files of every earlier version is tested, with files kept in the tests.

Until then, keep a `.systemic` copy of maps that matter.
