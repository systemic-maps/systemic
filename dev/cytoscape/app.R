library(shiny)
library(systemic)

ui <- fluidPage(
  tags$head(
    tags$script(
      src = "https://cdn.jsdelivr.net/npm/cytoscape@3.30.4/dist/cytoscape.min.js"
    ),
    tags$script(src = "map.js"),
    tags$link(rel = "stylesheet", href = "map.css")
  ),

  tags$div(id = "cy")
)

server <- function(input, output, session) {
  system <- read_systemic(example_systemic())
  config <- systemic_to_cytoscape(system)

  session$onFlushed(function() {
    session$sendCustomMessage("systemic:load", config)
  }, once = TRUE)
}

shinyApp(ui, server)
