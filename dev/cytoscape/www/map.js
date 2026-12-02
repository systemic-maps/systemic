let cy = null;

Shiny.addCustomMessageHandler("systemic:load", function(config) {
  if (cy !== null) {
    cy.destroy();
  }

  cy = cytoscape({
    container: document.getElementById("cy"),
    elements: config.elements,
    style: config.style,
    layout: config.layout
  });
});
