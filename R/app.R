#' Launch the SYSTEMIC map editor
#'
#' To deploy on Shiny Server, use an `app.R` that contains
#' `systemic::run_systemic()`.
#'
#' @param file Path to a `.systemic` or `.sysmap` file to open. By default,
#'   the editor starts with an empty map. A `.sysmap` file is provisional: it
#'   is a zip archive with a map and its earlier versions.
#' @param language `"en"` or `"nl"`. By default, the language that the browser
#'   prefers. It can also be set in the address, with `?lang=nl`, and changed in
#'   the editor.
#' @param systemplates Path to a folder with SYSTEMplates, YAML files that say how
#'   maps look when they do not say it themselves. They are added to the ones of
#'   this package, in the Template menu. A map keeps the identifier of its template
#'   in its metadata (provisional).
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
run_systemic <- function(file = NULL, language = NULL, systemplates = NULL, ...) {
  if (!is.null(language)) language <- match.arg(language, names(languages))
  # Each session opens the document, in its own language.
  open <- if (is.null(file)) {
    new_document
  } else {
    file <- normalizePath(check_file_exist(file))
    function() read_document(file)
  }
  open() # fail now rather than in the browser
  if (!is.null(systemplates)) check_file_exist(systemplates)
  templates <- find_systemplates(systemplates)

  ui <- function(request) {
    if (is.null(language)) language <- request_language(request)
    with_language(language, app_ui(language, templates))
  }
  shiny::shinyApp(ui, app_server(open, templates), options = list(...))
}

app_ui <- function(language = "en", templates = find_systemplates()) {
  labels <- static_labels(language)
  label <- function(name) shiny::span(`data-label` = name, labels[[name]])

  www <- system.file("app", "www", package = "systemic", mustWork = TRUE)
  shiny::addResourcePath("systemic", www)

  bslib::page_fillable(
    title = "SYSTEMIC",
    lang = language,
    theme = bslib::bs_theme(version = 5, preset = "bootstrap"),
    padding = 0,
    gap = 0,
    shiny::tags$head(
      shiny::tags$link(rel = "stylesheet", href = "systemic/editor.css"),
      shiny::tags$script(src = "systemic/vendor/cytoscape.min.js"),
      shiny::tags$script(src = "systemic/vendor/lodash.min.js"),
      shiny::tags$script(src = "systemic/vendor/cytoscape-edgehandles.js"),
      shiny::tags$link(rel = "stylesheet", href = "systemic/vendor/driver.css"),
      shiny::tags$script(src = "systemic/vendor/driver.js"),
      shiny::tags$script(src = "systemic/editor.js")
    ),
    shiny::div(
      class = "systemic-bar",
      shiny::span(class = "systemic-brand", "systemic"),
      menu(
        label("file"),
        id = "systemic-file",
        shiny::actionLink("new_map", label("new"), class = "dropdown-item"),
        menu_item("open_button", label("open")),
        shiny::tags$hr(class = "dropdown-divider"),
        shiny::actionLink("example_loneliness", label("example_loneliness"), class = "dropdown-item"),
        shiny::tags$hr(class = "dropdown-divider"),
        shiny::downloadLink("save_sysmap", label("save_sysmap"), class = "dropdown-item"),
        shiny::downloadLink("export", label("save_systemic"), class = "dropdown-item")
      ),
      menu(
        label("arrange"),
        id = "systemic-arrange",
        menu_item(NULL, label("hierarchy"), `data-layout` = "breadthfirst"),
        menu_item(NULL, label("force"), `data-layout` = "cose"),
        menu_item(NULL, label("circle"), `data-layout` = "circle"),
        menu_item(NULL, label("concentric"), `data-layout` = "concentric"),
        menu_item(NULL, label("grid"), `data-layout` = "grid")
      ),
      do.call(menu, c(
        list(label("template"), id = "systemic-template"),
        unname(lapply(templates, function(template) {
          default <- template$id == default_systemplate_id
          menu_item(
            NULL, if (default) label("no_template") else template$label,
            `data-systemplate` = template$id
          )
        }))
      )),
      shiny::tags$button(
        id = "add_entity", type = "button", class = "btn btn-sm btn-primary", label("add_entity")
      ),
      shiny::div(
        id = "systemic-view",
        icon_button("systemic-zoom-in", "magnifying-glass-plus", labels$zoom_in),
        icon_button("systemic-zoom-out", "magnifying-glass-minus", labels$zoom_out),
        icon_button("systemic-fit", "expand", labels$fit),
        shiny::tagAppendAttributes(
          icon_button("systemic-text", "font", labels$show_text),
          `aria-pressed` = "true"
        )
      ),
      shiny::tags$button(
        id = "systemic-view-as", type = "button", class = "btn btn-sm btn-outline-secondary",
        shiny::icon("code"), label("view_yaml")
      ),
      shiny::div(class = "systemic-title", shiny::uiOutput("title", inline = TRUE)),
      do.call(menu, c(
        list(label("language")),
        unname(Map(
          function(id, name) menu_item(NULL, name, `data-language` = id, lang = id),
          names(languages), languages
        ))
      )),
      shiny::tags$button(
        id = "systemic-tour", type = "button",
        class = "btn btn-sm btn-outline-secondary", label("tour")
      ),
      shiny::div(
        class = "dropdown",
        shiny::tags$button(
          id = "systemic-help", type = "button", class = "btn btn-sm btn-outline-secondary",
          `data-bs-toggle` = "dropdown", `aria-expanded` = "false",
          title = labels$help, `aria-label` = labels$help, "?"
        ),
        shiny::div(class = "dropdown-menu dropdown-menu-end", shiny::uiOutput("help"))
      ),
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
        position = "left", width = 400, class = "systemic-sidebar",
        bslib::navset_underline(
          id = "panel",
          bslib::nav_panel(label("project"), value = "project", shiny::uiOutput("project")),
          bslib::nav_panel(label("history"), value = "history", shiny::uiOutput("history")),
          bslib::nav_panel(
            shiny::uiOutput("removed_title", inline = TRUE),
            value = "removed", shiny::uiOutput("removed")
          )
        )
      ),
      shiny::div(
        class = "systemic-main",
        shiny::uiOutput("version_bar"),
        shiny::div(
          class = "systemic-canvas",
          shiny::div(id = "systemic-map"),
          shiny::div(id = "systemic-tools"),
          # Over the map, which keeps its size and place.
          shiny::div(
            id = "systemic-yaml", hidden = NA,
            bslib::input_code_editor("yaml", language = "yaml", read_only = TRUE, height = "100%")
          ),
          # Also over the map. The tabs, on the other side, are about the whole map.
          shiny::div(
            id = "systemic-selected", hidden = NA,
            shiny::tags$button(id = "systemic-deselect", type = "button", class = "btn-close"),
            shiny::uiOutput("selection")
          )
        )
      )
    ),
    shiny::div(
      class = "systemic-status",
      shiny::div(
        class = "dropup",
        shiny::tags$button(
          id = "systemic-checks", type = "button", class = "dropdown-toggle",
          `data-bs-toggle` = "dropdown", `data-bs-auto-close` = "outside", `aria-expanded` = "false",
          shiny::uiOutput("checks_title", inline = TRUE)
        ),
        shiny::div(class = "dropdown-menu", shiny::uiOutput("checks"))
      ),
      shiny::div(role = "status", shiny::uiOutput("status", inline = TRUE)),
      shiny::textOutput("size", inline = TRUE)
    )
  )
}

menu <- function(title, ..., id = NULL) {
  shiny::div(
    id = id, class = "dropdown",
    shiny::tags$button(
      type = "button", class = "btn btn-sm dropdown-toggle",
      `data-bs-toggle` = "dropdown", `aria-expanded` = "false", title
    ),
    shiny::div(class = "dropdown-menu", ...)
  )
}

icon_button <- function(id, icon, title) {
  shiny::tags$button(
    id = id, type = "button", class = "btn btn-sm systemic-icon",
    title = title, `aria-label` = title, shiny::icon(icon)
  )
}

menu_item <- function(id, label, ...) {
  shiny::tags$button(id = id, type = "button", class = "dropdown-item", ..., label)
}

new_draft <- function() list(message = "", reasons = list())

# `open` is a function that returns the document to start with. `templates` are
# what a map can use, see find_systemplates().
app_server <- function(open, templates = find_systemplates()) {
  function(input, output, session) {
    # NULL until the browser says which language the page is in.
    language <- shiny::reactiveVal(NULL)
    localized <- function(code) with_language(shiny::req(language()), code)

    map <- shiny::reactiveVal(NULL)
    versions <- shiny::reactiveVal(NULL)
    # The map as it is in the last version, to know if there is something to
    # record.
    recorded <- shiny::reactiveVal(NULL)
    selected <- shiny::reactiveVal(NULL)
    # The number of the version being looked at, or NULL for the current map. A
    # version is read-only: it has to be restored to be edited.
    viewed <- shiny::reactiveVal(NULL)
    viewed_index <- shiny::reactive({
      numbers <- vapply(versions(), function(version) as.integer(version$version), integer(1))
      index <- match(viewed(), numbers)
      if (length(index) == 1L && !is.na(index)) index
    })
    read_only <- shiny::reactive(!is.null(viewed_index()))
    # The map on the screen: `map()`, or the one of the version.
    shown <- shiny::reactive({
      if (read_only()) version_map(versions()[[viewed_index()]]) else map()
    })
    # Forms are rendered again when this changes, not at each edit, so that
    # the field being edited keeps the focus.
    forms <- shiny::reactiveVal(0L)
    pending_removal <- NULL
    # Whether to ask before an item is removed. The browser remembers it.
    ask_removal <- shiny::reactiveVal(TRUE)
    pending_deletion <- NULL
    # What was written for the next version, until it is recorded.
    draft <- shiny::reactiveVal(new_draft())
    # The state of the document when it was opened or saved: its map, its number
    # of versions, the name of the file, and when it was saved. What came since
    # would be lost by leaving.
    saved <- shiny::reactiveVal(NULL)
    pending <- NULL
    # The document that was open before the tour, until the tour is ended.
    set_aside <- shiny::reactiveVal(NULL)

    send_map <- function(reset = FALSE) {
      template <- map_systemplate(shown(), templates)
      config <- systemic_to_cytoscape(shown(), template)
      config$read_only <- read_only()
      config$systemplate <- template$id
      config$reset <- reset
      config$selected <- if (is.null(selected())) "" else selected()$id
      session$sendCustomMessage("systemic:map", config)
    }

    # For all edits but the places of entities.
    update_map <- function(x, refresh = FALSE) {
      shiny::req(!read_only())
      map(x)
      set_draft(reasons = current_reasons(draft()$reasons, recorded(), x))
      # Its status can be edited too.
      item <- selected()
      if (!is.null(item) && !item$id %in% item_ids(without_removed(x), item$section)) selected(NULL)
      if (refresh) forms(forms() + 1L)
      send_map()
    }

    set_draft <- function(message = draft()$message, reasons = draft()$reasons) {
      draft(list(message = message, reasons = reasons))
    }

    select_item <- function(section, id) {
      selected(list(section = section, id = id))
    }

    document <- function() list(map = map(), versions = versions())

    record <- function(message) {
      updated <- record_version(document(), message, reasons = draft()$reasons)
      versions(updated$versions)
      recorded(map())
      draft(new_draft())
    }

    open_document <- function(doc) {
      versions(doc$versions)
      recorded(last_version_map(doc))
      draft(new_draft())
      saved(list(map = doc$map, versions = length(doc$versions), name = doc$name))
      show_map(doc$map)
    }

    unsaved <- shiny::reactive({
      !is.null(saved()) &&
        (!identical(map(), saved()$map) || length(versions()) > saved()$versions ||
          length(draft()$reasons) > 0L)
    })

    # What is not saved, in words.
    unsaved_changes <- function(doc = list(
      map = map(), versions = versions(), saved = saved(), draft = draft()
    )) {
      new_versions <- length(doc$versions) - doc$saved$versions
      reasons <- length(doc$draft$reasons)
      changes <- count_changes(doc$saved$map, doc$map)
      c(
        if (has_changes(changes)) format_changes(changes),
        if (new_versions > 0L) sprintf(ngettext(
          new_versions, "%d version not saved with history", "%d versions not saved with history"
        ), new_versions),
        if (reasons > 0L) sprintf(ngettext(
          reasons, "%d reason not saved with history", "%d reasons not saved with history"
        ), reasons)
      )
    }

    mark_saved <- function(name, versions) {
      saved(list(map = map(), versions = versions, name = name, time = Sys.time()))
    }

    # Runs `go` now, or after a question when changes would be lost.
    ask_first <- function(go, changes = if (unsaved()) unsaved_changes(), ask = unsaved()) {
      if (!ask) return(go())
      pending <<- go
      shiny::showModal(shiny::modalDialog(
        title = gettext("Unsaved changes"),
        shiny::p(gettext("The changes made since the map was last saved will be lost.")),
        shiny::tags$ul(lapply(changes, shiny::tags$li)),
        footer = shiny::tagList(
          shiny::modalButton(gettext("Cancel")),
          shiny::actionButton("confirm_open", gettext("Continue without saving"), class = "btn-danger")
        ),
        easyClose = TRUE
      ))
    }

    # A file that cannot be read fails before the question. Opening a map ends
    # the tour, and would lose the changes of the user's own map too.
    open_safely <- function(doc, done = function() NULL) {
      force(doc)
      open <- function() {
        open_document(doc)
        done()
      }
      own <- set_aside()
      if (is.null(own)) return(ask_first(open))
      ask_first(
        function() {
          end_tour()
          open()
        },
        changes = c(
          if (own$unsaved) {
            gettextf("Your own map: %s", paste(unsaved_changes(own), collapse = ", "))
          },
          if (unsaved()) {
            gettextf("The example: %s", paste(unsaved_changes(), collapse = ", "))
          }
        ),
        ask = own$unsaved || unsaved()
      )
    }

    end_tour <- function() {
      own <- set_aside()
      set_aside(NULL)
      viewed(NULL)
      map(own$map)
      versions(own$versions)
      recorded(own$recorded)
      draft(own$draft)
      saved(own$saved)
      selected(own$selected)
      forms(forms() + 1L)
      send_map(reset = TRUE)
    }

    show_map <- function(x) {
      map(x)
      viewed(NULL)
      selected(NULL)
      forms(forms() + 1L)
      send_map(reset = TRUE)
      errors <- sum(validate_systemic(x)$severity == "error")
      if (errors > 0L) {
        shiny::showNotification(
          sprintf(ngettext(
            errors, "This map has %d error, see Checks.", "This map has %d errors, see Checks."
          ), errors),
          type = "warning"
        )
      }
    }

    # Runs code in the language of the session. An edit that fails must not end
    # the session.
    attempt <- function(code) {
      tryCatch(localized(code), error = function(e) {
        if (inherits(e, "shiny.silent.error")) stop(e)
        shiny::showNotification(cli::ansi_strip(conditionMessage(e)), type = "error")
      })
    }

    # Language --------------------------------------------------------------

    set_language <- function(value) {
      language(match_language(value))
      session$sendCustomMessage("systemic:labels", localized(
        list(language = language(), labels = static_labels(language()))
      ))
    }

    shiny::observeEvent(input$language, set_language(input$language))

    # Files -----------------------------------------------------------------

    shiny::observeEvent(input$map_ready, {
      set_language(input$map_ready)
      attempt(open_document(open()))
    }, once = TRUE)
    shiny::observeEvent(input$new_map, attempt(open_safely(new_document())))
    shiny::observeEvent(input$example_loneliness, attempt(
      open_safely(read_document(example_systemic()))
    ))
    shiny::observeEvent(input$open_file, attempt({
      name <- input$open_file$name
      open_safely(read_document(input$open_file$datapath, name), done = function() {
        shiny::showNotification(gettextf("Opened %s", name), duration = 3)
      })
    }))
    shiny::observeEvent(input$confirm_open, attempt({
      shiny::removeModal()
      go <- shiny::req(pending)
      pending <<- NULL
      go()
    }))

    # The browser asks before the page is left.
    shiny::observe(session$sendCustomMessage(
      "systemic:unsaved", unsaved() || isTRUE(set_aside()$unsaved)
    ))

    # Tour ------------------------------------------------------------------

    shiny::observeEvent(input$tour_start, attempt({
      shiny::req(is.null(set_aside()))
      own_map <- unsaved() || sum(count_items(map())) > 0L
      set_aside(list(
        map = map(), versions = versions(), recorded = recorded(), saved = saved(),
        draft = draft(),
        selected = selected(), unsaved = unsaved()
      ))
      open_document(read_document(example_systemic()))
      session$sendCustomMessage("systemic:tour", tour_steps(own_map))
    }))

    # The example may have been changed since.
    shiny::observeEvent(input$tour_end, attempt({
      shiny::req(set_aside())
      ask_first(end_tour)
    }))

    shiny::observe(session$sendCustomMessage("systemic:touring", !is.null(set_aside())))

    file_name <- function(extension) {
      name <- gsub("[^A-Za-z0-9]+", "-", as_text(map()$metadata$project_title))
      paste0(if (nzchar(gsub("-", "", name))) tolower(name) else "map", extension)
    }

    output$export <- shiny::downloadHandler(
      filename = function() file_name(".systemic"),
      content = function(file) {
        write_systemic(map(), file)
        # The versions are not in this file.
        mark_saved(file_name(".systemic"), saved()$versions)
      }
    )

    # The file always has the current map as its last version.
    output$save_sysmap <- shiny::downloadHandler(
      filename = function() file_name(".sysmap"),
      content = function(file) {
        if (!identical(map(), recorded())) {
          message <- draft()$message
          localized(record(if (nzchar(message)) message else gettext("Saved")))
        }
        write_sysmap(document(), file)
        mark_saved(file_name(".sysmap"), length(versions()))
      }
    )

    # History ---------------------------------------------------------------

    shiny::observeEvent(input$version_record, attempt({
      shiny::req(!read_only())
      message <- trimws(input$version_record)
      record(if (nzchar(message)) message else gettext("Recorded"))
    }))

    # What is written is kept without rendering the form again, which would lose
    # the focus.
    shiny::observeEvent(input$version_message, set_draft(message = trimws(input$version_message)))
    shiny::observeEvent(input$reason_edit, {
      shiny::req(!read_only())
      edit <- input$reason_edit
      reasons <- set_reason(draft()$reasons, edit$section, edit$id, edit$change, edit$value)
      set_draft(reasons = current_reasons(reasons, recorded(), map()))
    })

    # Restoring adds versions, it never removes any.
    shiny::observeEvent(input$version_restore, attempt({
      number <- as.integer(input$version_restore)
      version <- Find(function(version) version$version == number, versions())
      shiny::req(version)
      restored <- parse_systemic(version$text, version$message)
      if (!identical(map(), recorded())) {
        record(gettextf("Before restoring version %d", number))
      }
      map(restored)
      record(gettextf("Restored version %d", number))
      show_map(restored)
      shiny::showNotification(gettextf("Restored version %d", number), duration = 3)
    }))

    output$history <- shiny::renderUI(localized({
      forms()
      written <- shiny::isolate(draft())
      history_form(
        versions(), !identical(map(), recorded()),
        list_changes(recorded(), map(), written$reasons), written,
        ask = ask_removal(), viewed = if (read_only()) viewed()
      )
    }))

    # Looking at a version changes neither the map nor the versions.
    shiny::observeEvent(input$version_view, attempt({
      number <- suppressWarnings(as.integer(input$version_view))
      version <- Find(function(version) identical(as.integer(version$version), number), versions())
      if (!is.null(version)) parse_systemic(version$text, version$message) # or say why not
      viewed(version$version)
      selected(NULL)
      forms(forms() + 1L)
      send_map(reset = TRUE)
    }))
    output$version_bar <- shiny::renderUI(localized({
      if (read_only()) {
        last <- viewed_index() == length(versions())
        version_bar(
          versions(), viewed_index(), restore = !last || !identical(map(), recorded())
        )
      }
    }))
    shiny::outputOptions(output, "version_bar", suspendWhenHidden = FALSE)

    # Canvas ----------------------------------------------------------------

    shiny::observeEvent(input$map_select, {
      id <- input$map_select
      section <- Find(
        function(section) id %in% item_ids(shown(), section),
        c("entities", "relationships")
      )
      if (is.null(section)) selected(NULL) else select_item(section, id)
    })

    shiny::observeEvent(input$map_positions, {
      shiny::req(!read_only())
      map(set_positions(map(), input$map_positions))
    })

    # Entities that had no position were placed automatically. That is not a
    # change made by the user.
    shiny::observeEvent(input$map_placed, {
      shiny::req(!read_only())
      unchanged <- identical(map(), recorded())
      was_saved <- identical(map(), saved()$map)
      map(set_positions(map(), input$map_placed))
      if (unchanged) recorded(map())
      if (was_saved) {
        state <- saved()
        state$map <- map()
        saved(state)
      }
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

    shiny::observeEvent(input$map_remove, attempt({
      shiny::req(!read_only())
      id <- input$map_remove
      current <- without_removed(map())
      if (id %in% item_ids(current, "entities")) {
        section <- "entities"
        what <- as_text(get_at(current, c(section, id))$entity_label)
        connected <- length(current$relationships) -
          length(delete_item(current, section, id)$relationships)
        text <- sprintf(
          ngettext(
            connected,
            "\"%s\" and its %d relationship will be removed.",
            "\"%s\" and its %d relationships will be removed."
          ),
          if (nzchar(what)) what else id, connected
        )
      } else {
        shiny::req(id %in% item_ids(current, "relationships"))
        section <- "relationships"
        text <- gettext("This relationship will be removed.")
      }
      if (!ask_removal()) {
        label <- item_label(map(), section, id)
        remove_now(section, id)
        shiny::showNotification(gettextf("\"%s\" was removed.", label), duration = 3)
        return()
      }
      pending_removal <<- list(section = section, id = id)
      shiny::showModal(shiny::modalDialog(
        title = if (section == "entities") gettext("Remove entity?") else gettext("Remove relationship?"),
        text,
        # What was added since the last version leaves no trace in the history.
        if (id %in% item_ids(recorded(), section)) shiny::div(
          class = "systemic-why-removed",
          shiny::p(class = "systemic-help", gettext("It can be restored from the Removed tab.")),
          shiny::textAreaInput("remove_reason", gettext("Why? (optional)"), rows = 2, width = "100%")
        ),
        shiny::div(class = "systemic-dont-ask", shiny::checkboxInput(
          "remove_dont_ask", gettext("Do not ask again. You can still say why in History."),
          width = "100%"
        )),
        footer = shiny::tagList(
          shiny::modalButton(gettext("Cancel")),
          shiny::actionButton(
            "confirm_remove",
            shiny::tagList(gettext("Remove"), shiny::tags$kbd(class = "systemic-shortcut")),
            class = "btn-danger"
          )
        ),
        easyClose = TRUE
      ))
    }))

    remove_now <- function(section, id, reason = "") {
      selected(NULL)
      update_map(mark_removed(map(), section, id, recorded()))
      reasons <- set_reason(draft()$reasons, section, id, "removed", reason)
      set_draft(reasons = current_reasons(reasons, recorded(), map()))
      forms(forms() + 1L)
    }

    shiny::observeEvent(input$confirm_remove, {
      shiny::removeModal()
      shiny::req(pending_removal)
      if (isTRUE(input$remove_dont_ask)) {
        ask_removal(FALSE)
        session$sendCustomMessage("systemic:ask-removal", FALSE)
      }
      remove_now(pending_removal$section, pending_removal$id, as_text(input$remove_reason))
      pending_removal <<- NULL
    })

    # From the checkbox in History, or what the browser remembers.
    shiny::observeEvent(input$ask_removal, ask_removal(isTRUE(input$ask_removal)))

    shiny::observeEvent(input$item_restore, attempt({
      shiny::req(!read_only())
      item <- input$item_restore
      shiny::req(item$id %in% removed_ids(map(), item$section))
      # The tab stays open, as there can be others to restore.
      selected(list(section = item$section, id = item$id))
      update_map(
        restore_item(map(), item$section, item$id, recorded(), alone = isTRUE(item$alone)),
        refresh = TRUE
      )
    }))

    shiny::observeEvent(input$item_delete, attempt({
      shiny::req(!read_only())
      item <- input$item_delete
      shiny::req(item$id %in% removed_ids(map(), item$section))
      pending_deletion <<- item
      shiny::showModal(shiny::modalDialog(
        title = gettext("Delete permanently?"),
        gettextf(
          "\"%s\" will no longer be in the map. Versions that were recorded before still have it.",
          item_label(map(), item$section, item$id)
        ),
        footer = shiny::tagList(
          shiny::modalButton(gettext("Cancel")),
          shiny::actionButton("confirm_delete", gettext("Delete permanently"), class = "btn-danger")
        ),
        easyClose = TRUE
      ))
    }))

    shiny::observeEvent(input$confirm_delete, {
      shiny::removeModal()
      shiny::req(pending_deletion)
      update_map(delete_item(map(), pending_deletion$section, pending_deletion$id), refresh = TRUE)
      pending_deletion <<- NULL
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
        # The note about the contrast depends on the colors.
        refresh = isTRUE(edit$remove) || edit$field %in% c("fillcolor", "fontcolor")
      )
    }))

    shiny::observeEvent(input$field_add, attempt({
      add <- input$field_add
      path <- unlist(add$path)
      name <- trimws(add$field)
      if (!nzchar(name)) cli::cli_abort(gettext("Give the field a name."))
      if (name %in% names(get_at(map(), path))) {
        cli::cli_abort(gettext("There is already a field {.field {name}}."))
      }
      update_map(set_field(map(), path, name, parse_input(add$value)), refresh = TRUE)
    }))

    shiny::observeEvent(input$list_add, attempt({
      add <- input$list_add
      update_map(add_listed(map(), add$field, trimws(add$name)), refresh = TRUE)
    }))

    shiny::observeEvent(input$list_remove, attempt({
      item <- input$list_remove
      update_map(remove_listed(map(), item$field, as.integer(item$index)), refresh = TRUE)
    }))

    shiny::observeEvent(input$type_add, attempt({
      update_map(
        add_type(map(), input$type_add$section, trimws(input$type_add$id)),
        refresh = TRUE
      )
    }))

    shiny::observeEvent(input$systemplate, attempt({
      shiny::req(input$systemplate %in% names(templates))
      update_map(set_systemplate(map(), templates[[input$systemplate]]), refresh = TRUE)
    }))

    output$selection <- shiny::renderUI(localized({
      forms()
      item <- selected()
      x <- shiny::isolate(shown())
      if (!is.null(item) && item$id %in% item_ids(without_removed(x), item$section)) {
        lock(item_form(x, item$section, item$id), shiny::isolate(read_only()))
      }
    }))
    # It has to be there when it is shown.
    shiny::outputOptions(output, "selection", suspendWhenHidden = FALSE)
    shiny::observe(session$sendCustomMessage("systemic:selected", !is.null(selected())))

    output$help <- shiny::renderUI(localized(selection_help()))
    shiny::outputOptions(output, "help", suspendWhenHidden = FALSE)

    output$project <- shiny::renderUI(localized({
      forms()
      x <- shiny::isolate(shown())
      form <- project_form(x, types_form(x, map_systemplate(x, templates)))
      lock(form, shiny::isolate(read_only()))
    }))

    # Views of the whole map ------------------------------------------------

    problems <- shiny::reactive(localized(
      rbind(validate_systemic(shown()), validate_systemplate(shown(), templates))
    ))

    output$title <- shiny::renderUI(project_heading(shown()$metadata))
    output$size <- shiny::renderText(localized(
      format_changes(list(total = count_items(shiny::req(shown()))))
    ))
    output$status <- shiny::renderUI(localized(
      status_text(shiny::req(saved()), unsaved(), unsaved_changes())
    ))
    shiny::observe({
      shiny::req(input$yaml_view, map())
      if (read_only()) {
        diff <- version_diff(versions(), viewed_index())
        session$sendCustomMessage("systemic:yaml", list(
          text = paste(diff$lines, collapse = "\n"), id = paste("version", viewed()),
          marks = as.list(diff$marks)
        ))
        return()
      }
      text <- format_systemic(map())
      item <- selected()
      session$sendCustomMessage("systemic:yaml", list(
        text = text,
        id = if (is.null(item)) "" else item$id,
        lines = if (!is.null(item)) as.list(item_lines(text, item$section, item$id))
      ))
    })
    removed <- shiny::reactive(list_removed(shiny::req(map()), versions(), draft()))
    output$removed_title <- shiny::renderUI(localized({
      n <- length(removed())
      shiny::tagList(
        gettext("Removed"), if (n > 0L) shiny::span(class = "badge text-bg-secondary", n)
      )
    }))
    output$removed <- shiny::renderUI(localized(lock(removed_list(removed()), read_only())))
    shiny::outputOptions(output, "removed_title", suspendWhenHidden = FALSE)
    output$checks_title <- shiny::renderUI(localized({
      n <- nrow(problems())
      error <- any(problems()$severity == "error")
      shiny::tagList(gettext("Checks"), if (n > 0L) shiny::span(
        class = paste("badge", if (error) "text-bg-danger" else "text-bg-warning"), n
      ) else "\u2713")
    }))
    output$checks <- shiny::renderUI(localized(checks_list(problems())))
    shiny::outputOptions(output, "checks", suspendWhenHidden = FALSE)
  }
}
