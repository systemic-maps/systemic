# Forms are plain HTML rather than Shiny inputs. editor.js sends each change
# with the path and name of the field, so one observer handles every field
# of every section.

to_attribute <- function(path) as.character(jsonlite::toJSON(as.character(path)))

# Shown when a type does not set them, as in cytoscape_default_styles().
default_colors <- list(
  entityTypes = c(fillcolor = "#ffffff", fgcolor = "#333333", color = "#333333"),
  relationshipTypes = c(color = "#777777", fgcolor = "#333333")
)

# `color` is the color to show when there is none, for a color picker.
# Text is edited as is. Any other value (number, sequence, mapping, ...) is
# edited as YAML.
field_control <- function(path, field, value, label = field, choices = NULL,
                          color = NULL, removable = FALSE) {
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
  } else if (!is_text || grepl("\n", text) || nchar(text) > 40L) {
    rows <- min(8L, max(2L, length(strsplit(text, "\n")[[1]])))
    if (!is_text) attributes$class <- paste(attributes$class, "systemic-yaml")
    do.call(shiny::tags$textarea, c(attributes, rows = rows, text))
  } else {
    do.call(shiny::tags$input, c(attributes, type = "text", value = text))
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
other_fields <- function(item, path, except) {
  fields <- setdiff(names(item), except)
  shiny::div(
    class = "systemic-others",
    shiny::h6(gettext("Additional fields")),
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
      "entity_description", "entity_definition", "entity_position"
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

types_form <- function(x) {
  group <- function(section, title, aesthetics) {
    prefix <- item_prefixes[[section]]
    ids <- item_ids(x, section)
    forms <- lapply(unique(ids[!is.na(ids)]), function(id) {
      path <- c(section, id)
      type <- get_at(x, path)
      nested <- paste0(prefix, "_aesthetics")
      fields <- paste0(prefix, c("_label", "_description"))
      shiny::div(
        class = "systemic-type",
        shiny::code(id),
        field_control(path, fields[[1]], type[[fields[[1]]]], gettext("Label")),
        field_control(path, fields[[2]], type[[fields[[2]]]], gettext("Description")),
        shiny::div(class = "systemic-colors", lapply(names(aesthetics), function(name) {
          field_control(
            c(path, nested), name, type[[nested]][[name]], aesthetics[[name]],
            color = default_colors[[section]][[name]]
          )
        })),
        if (section == "entityTypes") {
          contrast_note(entity_colors(x, type[[nested]]))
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
    shiny::tagList(
      shiny::h6(title),
      forms,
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
  shiny::div(
    class = "systemic-form",
    group("entityTypes", gettext("Entity types"), c(fillcolor = gettext("Fill"), fgcolor = gettext("Text"), color = gettext("Border"))),
    group("relationshipTypes", gettext("Relationship types"), c(color = gettext("Line"), fgcolor = gettext("Text")))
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

project_form <- function(x) {
  shiny::div(
    class = "systemic-form",
    shiny::h6(gettext("Project")),
    field_control("metadata", "project_title", x$metadata$project_title, gettext("Title")),
    other_fields(x$metadata, "metadata", "project_title")
  )
}

# `draft` is what was written for the next version: its message, and reasons.
# `changes` is what it would have, from list_changes().
# `ask` is whether the editor asks before an item is removed.
history_form <- function(versions, changed, changes = list(), draft = new_draft(), ask = TRUE) {
  last <- length(versions)
  shiny::div(
    class = "systemic-form",
    shiny::p(
      class = "systemic-help",
      if (changed) gettext("There are changes since the last version.") else gettext("No change since the last version.")
    ),
    if (changed) shiny::div(
      class = "systemic-add-version",
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm", value = draft$message,
        placeholder = gettext("What changed?"), `aria-label` = gettext("Description of the version")
      ),
      shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-primary", gettext("Record"))
    ),
    if (length(changes)) shiny::div(
      class = "systemic-changes",
      shiny::h6(gettext("Why? (optional)")),
      lapply(changes, change_form, draft$reasons)
    ),
    shiny::tags$label(
      class = "systemic-ask form-check",
      shiny::tags$input(
        type = "checkbox", class = "form-check-input", checked = if (ask) NA
      ),
      gettext("Ask before removing, and why")
    ),
    lapply(rev(seq_along(versions)), function(i) {
      version <- versions[[i]]
      shiny::div(
        class = "systemic-version",
        shiny::div(
          shiny::strong(paste0(version$version, ". ", version$message)),
          if (i < last || changed) shiny::tags$button(
            type = "button", class = "btn btn-sm btn-link systemic-restore",
            `data-version` = version$version, gettext("Restore")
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
