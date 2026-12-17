# Forms are plain HTML rather than Shiny inputs. editor.js sends each change
# with the path and name of the field, so one observer handles every field
# of every section.

to_attribute <- function(path) as.character(jsonlite::toJSON(as.character(path)))

# `color` is the color to show when there is none, for a color picker.
# Text is edited as is. Any other value (number, sequence, mapping, ...) is
# edited as YAML. A field with a placeholder stays on one line.
field_control <- function(path, field, value, label = field, choices = NULL,
                          color = NULL, removable = FALSE, placeholder = NULL) {
  is_text <- is.null(value) || (is.character(value) && length(value) == 1L && !inherits(value, "verbatim"))
  if (removable && is.null(value)) is_text <- FALSE
  kind <- if (is_text) "text" else "yaml"
  text <- if (is.null(value) && is_text) "" else if (is_text) value else yaml_format(value)

  attributes <- list(
    class = "systemic-field form-control form-control-sm",
    `data-path` = to_attribute(path), `data-field` = field, `data-kind` = kind,
    `aria-label` = label
  )

  control <- if (is_text && !is.null(choices)) {
    attributes$class <- "systemic-field form-select form-select-sm"
    choices <- choices[!duplicated(choices)]
    if (!text %in% choices) choices <- c(stats::setNames(text, text), choices)
    if (!"" %in% choices) choices <- c(c(" " = ""), choices)
    do.call(shiny::tags$select, c(attributes, unname(Map(
      function(id, name) {
        shiny::tags$option(value = id, selected = if (id == text) NA, name)
      },
      choices, names(choices)
    ))))
  } else if (is_text && !is.null(color)) {
    attributes$class <- "systemic-field form-control form-control-sm form-control-color"
    do.call(shiny::tags$input, c(attributes, type = "color", value = as_hex(text, color)))
  } else if (!is_text || grepl("\n", text) || (nchar(text) > 40L && is.null(placeholder))) {
    rows <- min(8L, max(2L, length(strsplit(text, "\n")[[1]])))
    if (!is_text) attributes$class <- paste(attributes$class, "systemic-yaml")
    do.call(shiny::tags$textarea, c(attributes, rows = rows, text))
  } else {
    do.call(shiny::tags$input, c(attributes, type = "text", value = text, placeholder = placeholder))
  }

  shiny::div(
    class = "systemic-row",
    shiny::div(
      class = "systemic-label",
      label,
      if (!is_text) shiny::span(class = "systemic-kind", "YAML"),
      if (removable) shiny::tags$button(
        type = "button", class = "systemic-remove-field",
        title = gettextf("Remove %s", field), `aria-label` = gettextf("Remove %s", field),
        `data-path` = to_attribute(path), `data-field` = field, "\u00d7"
      )
    ),
    control
  )
}

as_hex <- function(color, default) {
  tryCatch(
    grDevices::rgb(t(grDevices::col2rgb(if (nzchar(color)) color else default)), maxColorValue = 255),
    error = function(e) default
  )
}

# Every field that has no control of its own, and a way to add more.
# A part of a form that folds. `count` is how many items it has. editor.js knows
# which ones are open at first, and remembers it, by `id`.
fold <- function(id, title, ..., count = 0L) {
  shiny::tags$details(
    class = "systemic-fold", `data-fold` = id,
    shiny::tags$summary(
      shiny::h6(title),
      if (count > 0L) shiny::span(class = "systemic-count", count)
    ),
    ...
  )
}

other_fields <- function(item, path, except, folds = FALSE) {
  fields <- setdiff(names(item), except)
  title <- gettext("Additional fields")
  content <- shiny::tagList(
    lapply(fields, function(field) {
      field_control(path, field, item[[field]], removable = TRUE)
    }),
    shiny::div(
      class = "systemic-add-field", `data-path` = to_attribute(path),
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm systemic-add-name",
        placeholder = gettext("field_name"), `aria-label` = gettext("Name of the new field")
      ),
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm systemic-add-value",
        placeholder = gettext("value, or YAML: [a, b]"), `aria-label` = gettext("Value of the new field")
      ),
      shiny::tags$button(
        type = "button", class = "btn btn-sm btn-outline-primary systemic-add-button", gettext("Add")
      )
    )
  )
  shiny::div(
    class = "systemic-others",
    if (folds) {
      fold("others", title, content, count = length(fields))
    } else {
      shiny::tagList(shiny::h6(title), content)
    }
  )
}

# Named vector of ids. Names are labels.
item_choices <- function(x, section) {
  ids <- item_ids(x, section)
  labels <- vapply(x[[section]], function(item) {
    as_text(item[[paste0(item_prefixes[[section]], "_label")]])
  }, character(1))
  labels <- ifelse(nzchar(labels), labels, ids)
  stats::setNames(ids, labels)[!is.na(ids)]
}

level_choices <- function(x) {
  used <- unlist(lapply(x$entities, function(entity) as_text(entity$entity_level)))
  used <- setdiff(used, c("", item_ids(x, "levels")))
  c(item_choices(x, "levels"), stats::setNames(used, used))
}

item_form <- function(x, section, id) {
  path <- c(section, id)
  item <- get_at(x, path)
  control <- function(field, label, ...) field_control(path, field, item[[field]], label, ...)

  if (section == "entities") {
    fields <- shiny::tagList(
      control("entity_label", gettext("Label")),
      control("entity_type", gettext("Type"), choices = item_choices(x, "entityTypes")),
      control("entity_level", gettext("Level"), choices = level_choices(x)),
      control("entity_temporality", gettext("Temporality")),
      control("entity_description", gettext("Description")),
      control("entity_definition", gettext("Definition"))
    )
    known <- c(
      "entity_id", "entity_label", "entity_type", "entity_level", "entity_temporality",
      "entity_description", "entity_definition", "entity_layout"
    )
  } else {
    entities <- item_choices(x, "entities")
    fields <- shiny::tagList(
      control("relationship_label", gettext("Label")),
      control("relationship_type", gettext("Type"), choices = item_choices(x, "relationshipTypes")),
      control("relationship_description", gettext("Description")),
      shiny::div(
        class = "systemic-ends",
        names(entities)[match(item$relationship_from, entities)],
        shiny::span("\u2192"),
        names(entities)[match(item$relationship_to, entities)]
      )
    )
    known <- c(
      "relationship_id", "relationship_label", "relationship_type",
      "relationship_description", "relationship_from", "relationship_to"
    )
  }

  shiny::div(
    class = "systemic-form",
    shiny::div(
      class = "systemic-heading",
      shiny::strong(if (section == "entities") gettext("Entity") else gettext("Relationship")),
      shiny::code(id)
    ),
    fields,
    other_fields(item, path, known)
  )
}

selection_help <- function() {
  shiny::div(
    class = "systemic-form systemic-help",
    shiny::p(gettext("Click an entity or a relationship to see and edit its properties.")),
    shiny::tags$ul(
      shiny::tags$li(gettext("Double-click the background to add an entity.")),
      shiny::tags$li(gettext("Drag the orange dot of an entity to another one to relate them.")),
      shiny::tags$li(gettext("Drag entities to move them, the background to pan, and scroll to zoom.")),
      shiny::tags$li(gettext("Press Delete to remove what is selected."))
    )
  )
}

# A color that a type does not set is shown as it is drawn, from the map or its
# template.
types_form <- function(x, template = default_systemplate()) {
  drawn <- with_systemplate(x, template)
  inherited <- list(
    entityTypes = drawn$global_aesthetics$aesthetics_node,
    relationshipTypes = drawn$global_aesthetics$aesthetics_edge
  )
  group <- function(section, title, aesthetics) {
    prefix <- item_prefixes[[section]]
    ids <- item_ids(x, section)
    forms <- lapply(unique(ids[!is.na(ids)]), function(id) {
      path <- c(section, id)
      type <- get_at(x, path)
      nested <- paste0(prefix, "_aesthetics")
      fields <- paste0(prefix, c("_label", "_description"))
      # editor.js updates the line when the fields change, and keeps the types
      # open when the form is drawn again.
      shiny::tags$details(
        class = "systemic-type", `data-type` = paste(section, id),
        shiny::tags$summary(
          type_swatch(section, type[[nested]], inherited[[section]]),
          shiny::span(
            class = "systemic-type-label", `data-shows` = fields[[1]], `data-empty` = gettext("No label"),
            as_text(type[[fields[[1]]]])
          ),
          shiny::code(id)
        ),
        field_control(path, fields[[1]], type[[fields[[1]]]], gettext("Label")),
        field_control(path, fields[[2]], type[[fields[[2]]]], gettext("Description")),
        shiny::div(class = "systemic-colors", lapply(names(aesthetics), function(name) {
          field_control(
            c(path, nested), name, type[[nested]][[name]], aesthetics[[name]],
            color = as_text(inherited[[section]][[name]])
          )
        })),
        if (section == "entityTypes") {
          contrast_note(entity_colors(drawn, type[[nested]]))
        } else {
          shiny::div(
            class = "systemic-colors",
            field_control(
              c(path, nested), "style", type[[nested]]$style, gettext("Line style"),
              choices = c(
                stats::setNames("solid", gettext("solid")),
                stats::setNames("dashed", gettext("dashed")),
                stats::setNames("dotted", gettext("dotted"))
              )
            ),
            field_control(
              c(path, nested), "arrowhead", type[[nested]]$arrowhead, gettext("Arrow"),
              choices = c(
                stats::setNames("triangle", gettext("triangle")),
                stats::setNames("arrow", gettext("open arrow")),
                stats::setNames("square", gettext("square")),
                stats::setNames("circle", gettext("circle")),
                stats::setNames("diamond", gettext("diamond")),
                stats::setNames("tee", gettext("bar")),
                stats::setNames("none", gettext("none"))
              )
            )
          )
        }
      )
    })
    fold(
      section, title, count = length(forms),
      shiny::div(class = "systemic-types", forms),
      shiny::div(
        class = "systemic-add-type", `data-section` = section,
        shiny::tags$input(
          type = "text", class = "form-control form-control-sm",
          placeholder = gettext("new_type_id"), `aria-label` = gettext("Identifier of the new type")
        ),
        shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-primary", gettext("Add"))
      )
    )
  }
  shiny::tagList(
    group("entityTypes", gettext("Entity types"), c(fillcolor = gettext("Fill"), fontcolor = gettext("Text"), pencolor = gettext("Border"))),
    group("relationshipTypes", gettext("Relationship types"), c(pencolor = gettext("Line"), fontcolor = gettext("Text")))
  )
}

# What the type looks like on the map: a fill and its border, or a line. What it
# does not set is `inherited`.
type_swatch <- function(section, aesthetics, inherited) {
  value <- function(name) {
    own <- as_text(aesthetics[[name]])
    if (nzchar(own)) own else as_text(inherited[[name]])
  }
  line_style <- function(style) if (style %in% c("dashed", "dotted")) style else "solid"
  color <- as_hex(value("pencolor"), "#333333")
  if (section == "entityTypes") {
    return(shiny::span(
      class = "systemic-swatch",
      style = sprintf("background-color: %s; border-color: %s", as_hex(value("fillcolor"), "#ffffff"), color)
    ))
  }
  shiny::span(
    class = "systemic-swatch systemic-swatch-line",
    `data-style` = line_style(as_text(inherited$style)),
    style = sprintf("border-color: %s; border-style: %s", color, line_style(value("style")))
  )
}

contrast_note <- function(colors) {
  shown <- readable_color(colors$text, colors$fill)
  if (identical(shown, colors$text)) return(NULL)
  shiny::div(
    class = "systemic-help",
    if (shown == "#ffffff") {
      gettext("The text is shown in white, to be readable on this fill.")
    } else {
      gettext("The text is shown in black, to be readable on this fill.")
    }
  )
}

# `types` is the form of the types.
project_form <- function(x, types = NULL) {
  control <- function(field, label) {
    field_control("metadata", field, x$metadata[[field]], label)
  }
  lists <- Filter(function(field) is_listed(x$metadata[[field]]), names(project_lists))
  shiny::div(
    class = "systemic-form",
    fold(
      "project", gettext("Project"),
      control("project_title", gettext("Title")),
      control("project_url", gettext("Link")),
      shiny::div(
        class = "systemic-pair",
        control("project_version", gettext("Version")),
        control("project_id", gettext("Identifier"))
      )
    ),
    lapply(lists, function(field) {
      switch(field,
        project_contributors = contributors_form(x$metadata[[field]]),
        project_repositories = repositories_form(x$metadata[[field]])
      )
    }),
    types,
    other_fields(x$metadata, "metadata", c(
      "project_title", "project_url", "project_version", "project_id", lists
    ), folds = TRUE)
  )
}

# The project in the bar at the top. Only web addresses are links: a file can
# come from anyone, and could have `javascript:`.
project_heading <- function(metadata) {
  # A version that is a number, 1.0, is not shown as 1.
  text <- function(field) {
    value <- metadata[[field]]
    if (is.numeric(value) && length(value) == 1L) yaml_format(value) else as_text(value)
  }
  title <- text("project_title")
  url <- trimws(text("project_url"))
  version <- text("project_version")
  id <- text("project_id")
  if (grepl("^https?://[^[:space:]]+$", url, ignore.case = TRUE)) {
    title <- shiny::tags$a(
      href = url, target = "_blank", rel = "noopener noreferrer", title = url,
      if (nzchar(title)) title else url
    )
  }
  shiny::tagList(
    shiny::span(class = "systemic-project-title", title),
    if (nzchar(version)) shiny::span(class = "systemic-project-version", version),
    if (nzchar(id)) shiny::code(id)
  )
}

# Anything but a sequence of mappings is edited as YAML.
is_listed <- function(x) {
  is.null(x) || (is.list(x) && is.null(names(x)) && all(vapply(x, function(item) {
    is_mapping(item) || identical(item, list())
  }, logical(1))))
}

contributors_form <- function(people) {
  listed_form(
    people, "project_contributors", gettext("Contributors"),
    fields = function(path, person) {
      list(
        person_name = field_control(path, "person_name", person$person_name, gettext("Name")),
        person_url = field_control(
          path, "person_url", person$person_url, gettext("Link"),
          placeholder = "https://orcid.org/..."
        ),
        person_id = field_control(path, "person_id", person$person_id, gettext("Identifier"))
      )
    },
    shown = "person_url",
    empty = gettext("No name"),
    remove = gettext("Remove contributor"),
    add = gettext("Name of the new contributor")
  )
}

repositories_form <- function(repositories) {
  listed_form(
    repositories, "project_repositories", gettext("Repositories"),
    fields = function(path, repository) {
      list(
        repo_label = field_control(path, "repo_label", repository$repo_label, gettext("Label")),
        repo_url = field_control(
          path, "repo_url", repository$repo_url, gettext("Link"), placeholder = "https://..."
        ),
        repo_description = field_control(
          path, "repo_description", repository$repo_description, gettext("Description")
        ),
        repo_id = field_control(path, "repo_id", repository$repo_id, gettext("Identifier"))
      )
    },
    shown = "repo_url",
    empty = gettext("No label"),
    remove = gettext("Remove repository"),
    add = gettext("Label of the new repository")
  )
}

# One line for each item, that opens to show its `fields`. The line has the name
# of the item, and the field `shown`.
listed_form <- function(items, field, title, fields, shown, empty, remove, add) {
  name_field <- project_lists[[field]]
  shiny::div(
    class = "systemic-list", `data-field` = field,
    fold(
      field, title, count = length(items),
      lapply(seq_along(items), function(i) {
        item <- items[[i]]
        path <- c("metadata", field, i)
        name <- as_text(item[[name_field]])
        remove <- if (nzchar(name)) gettextf("Remove %s", name) else remove
        controls <- fields(path, item)
        shiny::div(
          class = "systemic-listed",
          # editor.js updates the line when the fields change.
          shiny::tags$details(
            shiny::tags$summary(
              shiny::span(
                class = "systemic-listed-name", `data-shows` = name_field, `data-empty` = empty, name
              ),
              shiny::span(
                class = "systemic-listed-link", `data-shows` = shown, as_text(item[[shown]])
              )
            ),
            unname(controls),
            lapply(setdiff(names(item), names(controls)), function(field) {
              field_control(path, field, item[[field]], removable = TRUE)
            })
          ),
          shiny::tags$button(
            type = "button", class = "systemic-remove-field systemic-remove-listed",
            title = remove, `aria-label` = remove, `data-index` = i, "\u00d7"
          )
        )
      }),
      shiny::div(
        class = "systemic-add-listed",
        shiny::tags$input(
          type = "text", class = "form-control form-control-sm", placeholder = add, `aria-label` = add
        ),
        shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-primary", gettext("Add"))
      )
    )
  )
}

# `draft` is what was written for the next version: its message, and reasons.
# `changes` is what it would have, from list_changes().
# `ask` is whether the editor asks before an item is removed.
# A form that can be read, but not changed.
lock <- function(form, locked = TRUE) {
  if (locked) shiny::tags$fieldset(disabled = NA, form) else form
}

# Above a version, to go from one to the next. `restore` is whether it differs from
# the current map.
version_bar <- function(versions, index, restore = TRUE) {
  version <- versions[[index]]
  go <- function(to, text, title) {
    exists <- to %in% seq_along(versions)
    shiny::tags$button(
      type = "button", class = "btn btn-sm btn-outline-secondary systemic-view-version",
      title = title, `aria-label` = title, disabled = if (!exists) NA,
      `data-version` = if (exists) versions[[to]]$version, text
    )
  }
  shiny::div(
    class = "systemic-version-bar",
    go(index - 1L, "\u2039", gettext("Earlier version")),
    go(index + 1L, "\u203a", gettext("Later version")),
    shiny::div(
      shiny::strong(paste0(version$version, ". ", version$message)),
      shiny::span(class = "badge text-bg-warning", gettext("Read-only")),
      shiny::div(
        class = "systemic-help",
        paste(c(format_date(version$date), format_changes(version$changes)), collapse = " \u00b7 ")
      )
    ),
    if (restore) shiny::tags$button(
      type = "button", class = "btn btn-sm btn-outline-primary systemic-restore",
      `data-version` = version$version, title = gettext("Make this the current map, to edit it"),
      gettext("Restore")
    ),
    shiny::tags$button(
      type = "button", class = "btn btn-sm btn-primary systemic-view-version", `data-version` = "",
      gettext("Back to the current map")
    )
  )
}

history_form <- function(versions, changed, changes = list(), draft = new_draft(), ask = TRUE,
                         viewed = NULL) {
  last <- length(versions)
  shiny::div(
    class = "systemic-form",
    shiny::p(
      class = "systemic-help",
      if (changed) gettext("There are changes since the last version.") else gettext("No change since the last version.")
    ),
    if (changed) lock(locked = !is.null(viewed), shiny::div(
      class = "systemic-add-version",
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm", value = draft$message,
        placeholder = gettext("What changed?"), `aria-label` = gettext("Description of the version")
      ),
      shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-primary", gettext("Record"))
    )),
    if (length(changes)) lock(locked = !is.null(viewed), shiny::div(
      class = "systemic-changes",
      shiny::h6(gettext("Why? (optional)")),
      lapply(changes, change_form, draft$reasons)
    )),
    shiny::tags$label(
      class = "systemic-ask form-check",
      shiny::tags$input(
        type = "checkbox", class = "form-check-input", checked = if (ask) NA
      ),
      gettext("Ask before removing, and why")
    ),
    lapply(rev(seq_along(versions)), function(i) {
      version <- versions[[i]]
      on_screen <- identical(version$version, viewed)
      shiny::div(
        class = paste(c("systemic-version", if (on_screen) "systemic-viewed"), collapse = " "),
        `aria-current` = if (on_screen) "true",
        shiny::div(
          shiny::strong(paste0(version$version, ". ", version$message)),
          shiny::div(
            class = "systemic-version-actions",
            shiny::tags$button(
              type = "button", class = "btn btn-sm btn-link systemic-view-version",
              `data-version` = version$version, gettext("View")
            ),
            if (i < last || changed) shiny::tags$button(
              type = "button", class = "btn btn-sm btn-link systemic-restore",
              `data-version` = version$version, gettext("Restore")
            )
          )
        ),
        shiny::div(class = "systemic-help", format_changes(version$changes)),
        lapply(version$reasons, function(reason) {
          shiny::div(
            class = "systemic-reason",
            change_heading(reason),
            shiny::div(class = "systemic-reason-text", reason$reason)
          )
        }),
        shiny::div(class = "systemic-help", format_date(version$date))
      )
    })
  )
}

change_heading <- function(change) {
  shiny::div(
    shiny::span(
      class = paste0("systemic-change systemic-change-", change$change),
      change_name(change$change)
    ),
    change$label
  )
}

# `removed` is from list_removed().
removed_list <- function(removed) {
  shiny::div(
    class = "systemic-form",
    shiny::p(class = "systemic-help", if (length(removed)) {
      gettext("These are not on the map anymore, but still in the file. To share the map without them, delete them permanently, and save as .systemic.")
    } else {
      gettext("Nothing is removed. What you remove from the map can be restored from here.")
    }),
    lapply(removed, removed_form)
  )
}

removed_form <- function(item) {
  connected <- length(item$connected)
  button <- function(class, label, ...) {
    shiny::tags$button(
      type = "button", class = paste("btn btn-sm btn-link", class),
      `data-section` = item$section, `data-id` = item$id,
      `aria-label` = paste0(label, ": ", item$label), ..., label
    )
  }
  shiny::div(
    class = "systemic-removed-item",
    shiny::div(item$label),
    if (nzchar(item$reason)) shiny::div(class = "systemic-reason-text", item$reason),
    if (connected) connected_note(item$connected),
    shiny::div(
      class = "systemic-removed-buttons",
      if (connected) {
        shiny::tagList(
          button("systemic-restore-item", gettext("Restore with relationships")),
          button("systemic-restore-item", gettext("Restore alone"), `data-alone` = "true")
        )
      } else {
        button("systemic-restore-item", gettext("Restore"))
      },
      button("systemic-delete-item text-danger", gettext("Delete permanently"))
    )
  )
}

connected_note <- function(labels) {
  shiny::div(
    class = "systemic-help", title = paste(labels, collapse = "\n"),
    sprintf(
      ngettext(length(labels), "With its %d relationship", "With its %d relationships"),
      length(labels)
    )
  )
}

change_form <- function(change, reasons) {
  shiny::div(
    class = paste("systemic-change-form", if (isFALSE(is.na(change$beside))) "systemic-beside"),
    change_heading(change),
    if (length(change$connected)) connected_note(change$connected),
    shiny::tags$textarea(
      class = "systemic-why form-control form-control-sm", rows = 1,
      `data-section` = change$section, `data-id` = change$id, `data-change` = change$change,
      placeholder = gettext("Why?"), `aria-label` = gettextf("Why? %s", change$label),
      find_reason(reasons, change)
    )
  )
}

format_date <- function(date) {
  time <- as.POSIXct(date, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  if (is.na(time)) date else format(time, "%Y-%m-%d %H:%M", tz = "")
}

# The left of the status bar. `saved` is the state when the document was opened
# or saved, `changes` what is new since then.
status_text <- function(saved, unsaved, changes) {
  file <- if (!is.null(saved$time)) {
    gettextf("%s, saved at %s", saved$name, format(saved$time, "%H:%M"))
  } else if (!is.null(saved$name)) {
    saved$name
  } else {
    gettext("New map")
  }
  shiny::tagList(
    shiny::span(class = "systemic-file", file),
    if (!unsaved) {
      gettext("No unsaved changes")
    } else {
      shiny::span(
        class = "systemic-unsaved",
        paste(c(gettext("Unsaved changes"), if (length(changes)) paste(changes, collapse = ", ")), collapse = ": ")
      )
    }
  )
}

checks_list <- function(problems) {
  if (nrow(problems) == 0L) {
    return(shiny::div(class = "systemic-form", shiny::p(gettext("No problem found."))))
  }
  shiny::div(class = "systemic-form", lapply(seq_len(nrow(problems)), function(i) {
    problem <- problems[i, ]
    shiny::div(
      class = paste("systemic-check", problem$severity),
      shiny::div(shiny::strong(if (problem$severity == "error") gettext("error") else gettext("warning")), shiny::code(
        if (is.na(problem$id)) problem$section else problem$id
      )),
      problem$message
    )
  }))
}
