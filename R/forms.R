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
        title = paste("Remove", field), `aria-label` = paste("Remove", field),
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
    shiny::h6("Additional fields"),
    lapply(fields, function(field) {
      field_control(path, field, item[[field]], removable = TRUE)
    }),
    shiny::div(
      class = "systemic-add-field", `data-path` = to_attribute(path),
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm systemic-add-name",
        placeholder = "field_name", `aria-label` = "Name of the new field"
      ),
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm systemic-add-value",
        placeholder = "value, or YAML: [a, b]", `aria-label` = "Value of the new field"
      ),
      shiny::tags$button(
        type = "button", class = "btn btn-sm btn-outline-primary systemic-add-button", "Add"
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
      control("entity_label", "Label"),
      control("entity_type", "Type", choices = item_choices(x, "entityTypes")),
      control("entity_level", "Level", choices = level_choices(x)),
      control("entity_temporality", "Temporality"),
      control("entity_description", "Description"),
      control("entity_definition", "Definition")
    )
    known <- c(
      "entity_id", "entity_label", "entity_type", "entity_level", "entity_temporality",
      "entity_description", "entity_definition", "entity_position"
    )
  } else {
    entities <- item_choices(x, "entities")
    fields <- shiny::tagList(
      control("relationship_label", "Label"),
      control("relationship_type", "Type", choices = item_choices(x, "relationshipTypes")),
      control("relationship_description", "Description"),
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
      shiny::strong(if (section == "entities") "Entity" else "Relationship"),
      shiny::code(id)
    ),
    fields,
    other_fields(item, path, known)
  )
}

selection_help <- function() {
  shiny::div(
    class = "systemic-form systemic-help",
    shiny::p("Click an entity or a relationship to see and edit its properties."),
    shiny::tags$ul(
      shiny::tags$li("Double-click the background to add an entity."),
      shiny::tags$li("Drag the orange dot of an entity to another one to relate them."),
      shiny::tags$li("Drag entities to move them, the background to pan, and scroll to zoom."),
      shiny::tags$li("Press Delete to remove what is selected.")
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
        field_control(path, fields[[1]], type[[fields[[1]]]], "Label"),
        field_control(path, fields[[2]], type[[fields[[2]]]], "Description"),
        shiny::div(class = "systemic-colors", lapply(names(aesthetics), function(name) {
          field_control(
            c(path, nested), name, type[[nested]][[name]], aesthetics[[name]],
            color = default_colors[[section]][[name]]
          )
        }))
      )
    })
    shiny::tagList(
      shiny::h6(title),
      forms,
      shiny::div(
        class = "systemic-add-type", `data-section` = section,
        shiny::tags$input(
          type = "text", class = "form-control form-control-sm",
          placeholder = "new_type_id", `aria-label` = paste("Identifier of the new type,", title)
        ),
        shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-primary", "Add")
      )
    )
  }
  shiny::div(
    class = "systemic-form",
    group("entityTypes", "Entity types", c(fillcolor = "Fill", fgcolor = "Text", color = "Border")),
    group("relationshipTypes", "Relationship types", c(color = "Line", fgcolor = "Text"))
  )
}

project_form <- function(x) {
  shiny::div(
    class = "systemic-form",
    shiny::h6("Project"),
    field_control("metadata", "project_title", x$metadata$project_title, "Title"),
    other_fields(x$metadata, "metadata", "project_title")
  )
}

history_form <- function(versions, changed) {
  last <- length(versions)
  shiny::div(
    class = "systemic-form",
    shiny::p(
      class = "systemic-help",
      if (changed) "There are changes since the last version." else "No change since the last version."
    ),
    if (changed) shiny::div(
      class = "systemic-add-version",
      shiny::tags$input(
        type = "text", class = "form-control form-control-sm",
        placeholder = "What changed?", `aria-label` = "Description of the version"
      ),
      shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-primary", "Record")
    ),
    lapply(rev(seq_along(versions)), function(i) {
      version <- versions[[i]]
      shiny::div(
        class = "systemic-version",
        shiny::div(
          shiny::strong(paste0(version$version, ". ", version$message)),
          if (i < last || changed) shiny::tags$button(
            type = "button", class = "btn btn-sm btn-link systemic-restore",
            `data-version` = version$version, "Restore"
          )
        ),
        shiny::div(class = "systemic-help", version$changes),
        shiny::div(class = "systemic-help", format_date(version$date))
      )
    })
  )
}

format_date <- function(date) {
  time <- as.POSIXct(date, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  if (is.na(time)) date else format(time, "%d %b %Y, %H:%M", tz = "")
}

checks_list <- function(problems) {
  if (nrow(problems) == 0L) {
    return(shiny::div(class = "systemic-form", shiny::p("No problem found.")))
  }
  shiny::div(class = "systemic-form", lapply(seq_len(nrow(problems)), function(i) {
    problem <- problems[i, ]
    shiny::div(
      class = paste("systemic-check", problem$severity),
      shiny::div(shiny::strong(problem$severity), shiny::code(
        if (is.na(problem$id)) problem$section else problem$id
      )),
      problem$message
    )
  }))
}
