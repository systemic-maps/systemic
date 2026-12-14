#' Launch the SYSTEMIC map editor
#'
#' To deploy on Shiny Server, use an `app.R` that contains
#' `systemic::run_systemic()`.
#'
#' @param file Path to a `.systemic` or `.sysmap` file to open. By default,
#'   the editor starts with an empty map. A `.sysmap` file is provisional: it
#'   is a zip archive with a map and its earlier versions.
#' @param ... Passed to the `options` of [shiny::shinyApp()], for example
#'   `port` or `launch.browser`.
#'
#' @return A Shiny application, that runs when printed.
#' @export
#'
#' @examples
#' if (interactive()) {
#'   run_systemic()
#'   run_systemic(example_systemic())
#' }
run_systemic <- function(file = NULL, ...) {
  initial <- if (is.null(file)) new_document() else read_document(file)
  shiny::shinyApp(app_ui(), app_server(initial), options = list(...))
}

app_ui <- function() {
  www <- system.file("app", "www", package = "systemic", mustWork = TRUE)
  shiny::addResourcePath("systemic", www)

  bslib::page_fillable(
    title = "SYSTEMIC",
    theme = bslib::bs_theme(version = 5, preset = "bootstrap"),
    padding = 0,
    gap = 0,
    shiny::tags$head(
      shiny::tags$link(rel = "stylesheet", href = "systemic/editor.css"),
      shiny::tags$script(src = "systemic/vendor/cytoscape.min.js"),
      shiny::tags$script(src = "systemic/vendor/lodash.min.js"),
      shiny::tags$script(src = "systemic/vendor/cytoscape-edgehandles.js"),
      shiny::tags$script(src = "systemic/editor.js")
    ),
    shiny::div(
      class = "systemic-bar",
      shiny::span(class = "systemic-brand", "systemic"),
      menu(
        "File",
        shiny::actionLink("new_map", "New", class = "dropdown-item"),
        menu_item("open_button", "Open\u2026"),
        shiny::actionLink("open_example", "Open the example", class = "dropdown-item"),
        shiny::tags$hr(class = "dropdown-divider"),
        shiny::downloadLink("save_sysmap", "Save with history (.sysmap)", class = "dropdown-item"),
        shiny::downloadLink("export", "Save as YAML (.systemic)", class = "dropdown-item")
      ),
      menu(
        "Arrange",
        menu_item(NULL, "Hierarchy", `data-layout` = "breadthfirst"),
        menu_item(NULL, "Force-directed", `data-layout` = "cose"),
        menu_item(NULL, "Circle", `data-layout` = "circle"),
        menu_item(NULL, "Concentric", `data-layout` = "concentric"),
        menu_item(NULL, "Grid", `data-layout` = "grid"),
        shiny::tags$hr(class = "dropdown-divider"),
        menu_item("systemic-fit", "Fit to window")
      ),
      shiny::tags$button(
        id = "add_entity", type = "button", class = "btn btn-sm btn-primary", "+ Entity"
      ),
      shiny::div(class = "systemic-title", shiny::textOutput("title", inline = TRUE)),
      shiny::div(class = "systemic-hidden", shiny::fileInput(
        "open_file", NULL,
        accept = c(".systemic", ".sysmap", ".yml", ".yaml")
      ))
    ),
    bslib::layout_sidebar(
      fillable = TRUE,
      border = FALSE,
      padding = 0,
      sidebar = bslib::sidebar(
        position = "right", width = 420, open = "always",
        bslib::navset_underline(
          id = "panel",
          bslib::nav_panel("Selection", value = "selection", shiny::uiOutput("selection")),
          bslib::nav_panel("Types", value = "types", shiny::uiOutput("types")),
          bslib::nav_panel("Project", value = "project", shiny::uiOutput("project")),
          bslib::nav_panel("History", value = "history", shiny::uiOutput("history")),
          bslib::nav_panel(
            shiny::uiOutput("checks_title", inline = TRUE),
            value = "checks", shiny::uiOutput("checks")
          ),
          bslib::nav_panel("YAML", value = "yaml", shiny::verbatimTextOutput("yaml"))
        )
      ),
      shiny::div(
        class = "systemic-canvas",
        shiny::div(id = "systemic-map"),
        shiny::div(id = "systemic-tools")
      )
    )
  )
}

menu <- function(title, ...) {
  shiny::div(
    class = "dropdown",
    shiny::tags$button(
      type = "button", class = "btn btn-sm dropdown-toggle",
      `data-bs-toggle` = "dropdown", `aria-expanded` = "false", title
    ),
    shiny::div(class = "dropdown-menu", ...)
  )
}

menu_item <- function(id, label, ...) {
  shiny::tags$button(id = id, type = "button", class = "dropdown-item", ..., label)
}

app_server <- function(initial) {
  function(input, output, session) {
    map <- shiny::reactiveVal(initial$map)
    versions <- shiny::reactiveVal(initial$versions)
    # The map as it is in the last version, to know if there is something to
    # record.
    recorded <- shiny::reactiveVal(last_version_map(initial))
    selected <- shiny::reactiveVal(NULL)
    # Forms are rendered again when this changes, not at each edit, so that
    # the field being edited keeps the focus.
    forms <- shiny::reactiveVal(0L)
    pending_removal <- NULL

    send_map <- function(reset = FALSE) {
      config <- systemic_to_cytoscape(map())
      config$reset <- reset
      config$selected <- if (is.null(selected())) "" else selected()$id
      session$sendCustomMessage("systemic:map", config)
    }

    update_map <- function(x, refresh = FALSE) {
      map(x)
      if (refresh) forms(forms() + 1L)
      send_map()
    }

    select_item <- function(section, id) {
      selected(list(section = section, id = id))
      bslib::nav_select("panel", "selection")
    }

    document <- function() list(map = map(), versions = versions())

    record <- function(message) {
      updated <- record_version(document(), message)
      versions(updated$versions)
      recorded(map())
    }

    open_document <- function(doc) {
      versions(doc$versions)
      recorded(last_version_map(doc))
      show_map(doc$map)
    }

    show_map <- function(x) {
      map(x)
      selected(NULL)
      forms(forms() + 1L)
      send_map(reset = TRUE)
      errors <- sum(validate_systemic(x)$severity == "error")
      if (errors > 0L) {
        shiny::showNotification(
          sprintf("This map has %d error(s), see Checks.", errors),
          type = "warning"
        )
      }
    }

    # An edit that fails must not end the session.
    attempt <- function(code) {
      tryCatch(code, error = function(e) {
        if (inherits(e, "shiny.silent.error")) stop(e)
        shiny::showNotification(cli::ansi_strip(conditionMessage(e)), type = "error")
      })
    }

    # Files -----------------------------------------------------------------

    shiny::observeEvent(input$map_ready, shiny::isolate(show_map(map())), once = TRUE)
    shiny::observeEvent(input$new_map, open_document(new_document()))
    shiny::observeEvent(input$open_example, open_document(read_document(example_systemic())))
    shiny::observeEvent(input$open_file, attempt({
      open_document(read_document(input$open_file$datapath, input$open_file$name))
      shiny::showNotification(paste("Opened", input$open_file$name), duration = 3)
    }))

    file_name <- function(extension) {
      name <- gsub("[^A-Za-z0-9]+", "-", as_text(map()$metadata$project_title))
      paste0(if (nzchar(gsub("-", "", name))) tolower(name) else "map", extension)
    }

    output$export <- shiny::downloadHandler(
      filename = function() file_name(".systemic"),
      content = function(file) write_systemic(map(), file)
    )

    # The file always has the current map as its last version.
    output$save_sysmap <- shiny::downloadHandler(
      filename = function() file_name(".sysmap"),
      content = function(file) {
        if (!identical(map(), recorded())) record("Saved")
        write_sysmap(document(), file)
      }
    )

    # History ---------------------------------------------------------------

    shiny::observeEvent(input$version_record, {
      message <- trimws(input$version_record)
      record(if (nzchar(message)) message else "Recorded")
    })

    # Restoring adds versions, it never removes any.
    shiny::observeEvent(input$version_restore, attempt({
      number <- as.integer(input$version_restore)
      version <- Find(function(version) version$version == number, versions())
      shiny::req(version)
      restored <- parse_systemic(version$text, version$message)
      if (!identical(map(), recorded())) {
        record(sprintf("Before restoring version %d", number))
      }
      map(restored)
      record(sprintf("Restored version %d", number))
      show_map(restored)
      shiny::showNotification(sprintf("Restored version %d", number), duration = 3)
    }))

    output$history <- shiny::renderUI({
      history_form(versions(), !identical(map(), recorded()))
    })

    # Canvas ----------------------------------------------------------------

    shiny::observeEvent(input$map_select, {
      id <- input$map_select
      section <- Find(
        function(section) id %in% item_ids(map(), section),
        c("entities", "relationships")
      )
      if (is.null(section)) selected(NULL) else select_item(section, id)
    })

    shiny::observeEvent(input$map_positions, {
      map(set_positions(map(), input$map_positions))
    })

    # Entities that had no position were placed automatically. That is not a
    # change made by the user.
    shiny::observeEvent(input$map_placed, {
      unchanged <- identical(map(), recorded())
      map(set_positions(map(), input$map_placed))
      if (unchanged) recorded(map())
    })

    shiny::observeEvent(input$map_add_entity, attempt({
      added <- add_entity(map(), input$map_add_entity)
      select_item("entities", added$id)
      update_map(added$x)
    }))

    shiny::observeEvent(input$map_connect, attempt({
      added <- add_relationship(map(), input$map_connect$from, input$map_connect$to)
      select_item("relationships", added$id)
      update_map(added$x)
    }))

    shiny::observeEvent(input$map_remove, {
      id <- input$map_remove
      if (id %in% item_ids(map(), "entities")) {
        section <- "entities"
        what <- as_text(get_at(map(), c(section, id))$entity_label)
        connected <- length(map()$relationships) -
          length(remove_item(map(), section, id)$relationships)
        text <- sprintf(
          "\u201c%s\u201d and its %d relationship(s) will be removed.",
          if (nzchar(what)) what else id, connected
        )
      } else {
        shiny::req(id %in% item_ids(map(), "relationships"))
        section <- "relationships"
        text <- "This relationship will be removed."
      }
      pending_removal <<- list(section = section, id = id)
      shiny::showModal(shiny::modalDialog(
        title = if (section == "entities") "Remove entity?" else "Remove relationship?",
        text,
        footer = shiny::tagList(
          shiny::modalButton("Cancel"),
          shiny::actionButton("confirm_remove", "Remove", class = "btn-danger")
        ),
        easyClose = TRUE
      ))
    })

    shiny::observeEvent(input$confirm_remove, {
      shiny::removeModal()
      shiny::req(pending_removal)
      selected(NULL)
      update_map(remove_item(map(), pending_removal$section, pending_removal$id))
      pending_removal <<- NULL
    })

    # Properties ------------------------------------------------------------

    shiny::observeEvent(input$field_edit, attempt({
      edit <- input$field_edit
      path <- unlist(edit$path)
      remove <- isTRUE(edit$remove) || (edit$kind == "text" && !nzchar(edit$value))
      value <- if (!remove) {
        if (edit$kind == "yaml") parse_input(edit$value) else edit$value
      }
      update_map(
        set_field(map(), path, edit$field, value, remove = remove),
        refresh = isTRUE(edit$remove)
      )
    }))

    shiny::observeEvent(input$field_add, attempt({
      add <- input$field_add
      path <- unlist(add$path)
      name <- trimws(add$field)
      if (!nzchar(name)) cli::cli_abort("Give the field a name.")
      if (name %in% names(get_at(map(), path))) {
        cli::cli_abort("There is already a field {.field {name}}.")
      }
      update_map(set_field(map(), path, name, parse_input(add$value)), refresh = TRUE)
    }))

    shiny::observeEvent(input$type_add, attempt({
      update_map(
        add_type(map(), input$type_add$section, trimws(input$type_add$id)),
        refresh = TRUE
      )
    }))

    output$selection <- shiny::renderUI({
      forms()
      item <- selected()
      if (is.null(item)) return(selection_help())
      x <- shiny::isolate(map())
      shiny::req(item$id %in% item_ids(x, item$section))
      item_form(x, item$section, item$id)
    })

    output$types <- shiny::renderUI({
      forms()
      types_form(shiny::isolate(map()))
    })

    output$project <- shiny::renderUI({
      forms()
      project_form(shiny::isolate(map()))
    })

    # Views of the whole map ------------------------------------------------

    problems <- shiny::reactive(validate_systemic(map()))

    output$title <- shiny::renderText(as_text(map()$metadata$project_title))
    output$yaml <- shiny::renderText(format_systemic(map()))
    output$checks_title <- shiny::renderUI({
      n <- nrow(problems())
      error <- any(problems()$severity == "error")
      shiny::tagList("Checks", if (n > 0L) shiny::span(
        class = paste("badge", if (error) "text-bg-danger" else "text-bg-warning"), n
      ))
    })
    output$checks <- shiny::renderUI(checks_list(problems()))
    shiny::outputOptions(output, "checks_title", suspendWhenHidden = FALSE)
  }
}
