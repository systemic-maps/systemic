// The R session owns the map. This file draws what R sends
// ("systemic:map") and reports what the user does as Shiny inputs.
$(function () {
  const container = document.getElementById('systemic-map');
  const tools = document.getElementById('systemic-tools');

  const cy = cytoscape({
    container: container,
    minZoom: 0.15,
    maxZoom: 3,
    boxSelectionEnabled: false,
    selectionType: 'single'
  });
  window.systemicMap = cy; // for debugging and tests

  // An earlier version can be looked at, but not changed. R ignores changes too.
  let readOnly = false;
  const mapEdits = ['map_positions', 'map_placed', 'map_add_entity', 'map_connect', 'map_remove'];

  function send(name, value) {
    if (readOnly && mapEdits.includes(name)) {
      return;
    }
    Shiny.setInputValue(name, value, { priority: 'event' });
  }

  // Drawing ---------------------------------------------------------------

  let applying = false; // true while R's selection is being applied

  function sendPositions(nodes, input) {
    const positions = {};
    nodes.forEach(function (node) {
      positions[node.id()] = { x: node.position('x'), y: node.position('y') };
    });
    if (Object.keys(positions).length) {
      send(input || 'map_positions', positions);
    }
  }

  function arrange(name, input) {
    cy.layout({
      name: name,
      directed: true,
      animate: false,
      fit: true,
      padding: 60,
      spacingFactor: name === 'cose' ? 1 : 1.15,
      nodeDimensionsIncludeLabels: true,
      nodeRepulsion: function () { return 200000; },
      idealEdgeLength: function () { return 140; }
    }).run();
    sendPositions(cy.nodes(), input);
  }

  function fit() {
    cy.fit(undefined, 60);
    if (cy.zoom() > 1.2) {
      cy.zoom(1.2);
      cy.center();
    }
  }

  // Entities without a position: lay out everything when none has one,
  // otherwise put them in a row under the others.
  function placeNodes(missing) {
    if (missing.empty()) {
      return;
    }
    const placed = cy.nodes().difference(missing);
    if (placed.empty()) {
      arrange('breadthfirst', 'map_placed');
      return;
    }
    const box = placed.boundingBox();
    missing.forEach(function (node, i) {
      node.position({ x: box.x1 + 85 + i * 200, y: box.y2 + 100 });
    });
    sendPositions(missing, 'map_placed');
  }

  const textButton = document.getElementById('systemic-text');
  let textShown = recall('systemic-text') !== 'false';
  let mapStyle = null; // as R sent it
  textButton.setAttribute('aria-pressed', textShown);

  function applyStyle() {
    const style = cy.style().fromJson(mapStyle);
    if (curved) {
      style.selector('edge[curve]').style({
        'curve-style': 'unbundled-bezier',
        'control-point-weights': 0.5,
        'control-point-distances': 'data(curve)'
      });
    }
    if (!textShown) {
      style.selector('node, edge').style({ label: '' });
    }
    style.update();
  }

  // How one looks at the map, which is not part of the map.
  textButton.addEventListener('click', function () {
    textShown = !textShown;
    textButton.setAttribute('aria-pressed', textShown);
    remember('systemic-text', textShown);
    if (mapStyle) {
      applyStyle();
    }
    placeHint();
  });

  Shiny.addCustomMessageHandler('systemic:map', function (config) {
    applying = true;
    readOnly = config.read_only;
    cy.autoungrabify(readOnly);
    updateBar();
    curved = config.curved;
    mapStyle = config.style;
    applyStyle();
    document.getElementById('systemic-map').style.background = config.background;
    document.querySelectorAll('[data-systemplate]').forEach(function (item) {
      const active = item.dataset.systemplate === config.systemplate;
      item.classList.toggle('active', active);
      item.setAttribute('aria-current', active);
    });

    let missing = cy.collection();
    cy.batch(function () {
      if (config.reset) {
        cy.elements().remove();
      }
      const keep = new Set(config.elements.map(function (e) { return e.data.id; }));
      cy.elements().filter(function (e) { return !keep.has(e.id()); }).remove();

      config.elements.forEach(function (element) {
        const existing = cy.getElementById(element.data.id);
        if (existing.nonempty()) {
          existing.data(element.data);
        } else {
          const added = cy.add(element);
          if (element.group === 'nodes' && !element.position) {
            missing = missing.union(added);
          }
        }
      });

      cy.elements(':selected').unselect();
      if (config.selected) {
        cy.getElementById(config.selected).select();
      }
    });

    if (config.reset) {
      cy.resize();
    }
    placeNodes(missing);
    if (config.reset) {
      hovered = null;
      fit();
    }
    if (curved) {
      curve(cy.edges());
    }
    applying = false;
    placeTools();
  });

  // Curved relationships all bend to the same side of their direction, so that
  // loops look like loops. Long ones bend more.
  let curved = false;

  function curve(edges) {
    edges.forEach(function (edge) {
      const from = edge.source().position();
      const to = edge.target().position();
      const length = Math.hypot(to.x - from.x, to.y - from.y);
      if (length > 0) {
        edge.data('curve', Math.round(-0.45 * length));
      }
    });
  }

  cy.on('position', 'node', function (event) {
    if (curved && !event.target.hasClass('eh-ghost')) {
      curve(event.target.connectedEdges());
    }
  });

  // Selecting and moving --------------------------------------------------

  cy.on('tapstart', function () {
    // Cytoscape keeps the focus where it is: leave the field being edited,
    // so that its change is sent.
    if (document.activeElement && container !== document.activeElement) {
      document.activeElement.blur();
    }
  });

  // Going from one item to another unselects the first, then selects the second.
  // R only hears of the result.
  let reporting = null;

  function reportSelected() {
    clearTimeout(reporting);
    reporting = setTimeout(function () {
      const selected = cy.elements(':selected').first();
      send('map_select', selected.nonempty() ? selected.id() : '');
    }, 0);
  }

  cy.on('select unselect', function () {
    if (hovered && !hovered.selected()) {
      hovered = null;
    }
    placeTools();
    if (applying) {
      return;
    }
    reportSelected();
  });

  cy.on('dragfree', 'node', function (event) {
    sendPositions(event.target);
  });

  // What is selected is shown over the right of the map.
  const selectedPanel = document.getElementById('systemic-selected');
  const deselectButton = document.getElementById('systemic-deselect');

  function deselect() {
    cy.elements(':selected').unselect();
    reportSelected();
  }

  Shiny.addCustomMessageHandler('systemic:selected', function (value) {
    selectedPanel.hidden = !value;
    if (value) {
      uncover(cy.elements(':selected').first());
    } else {
      moveBack();
    }
  });

  // The map moves only if the panel would hide what is selected. It moves back
  // when the panel is closed, unless the user moved it in the meantime.
  let moved = null;
  let movingTo = null;

  function movePan(pan, duration) {
    if (duration) {
      movingTo = pan;
      cy.animate({ pan: pan, duration: duration, complete: function () { movingTo = null; } });
    } else {
      cy.pan(pan);
    }
  }

  // Goes to the end of a move right away. `cy.stop(true, true)` would do it later.
  function endMove() {
    if (movingTo) {
      cy.stop(true);
      cy.pan(movingTo);
      movingTo = null;
    }
  }

  function isWhereMoved() {
    const pan = cy.pan();
    return moved && cy.zoom() === moved.zoom &&
      Math.abs(pan.x - moved.to.x) < 1 && Math.abs(pan.y - moved.to.y) < 1;
  }

  // For a relationship, both ends, as long as they fit at the left of the panel.
  function uncover(element, duration = 200) {
    endMove();
    if (element.empty()) {
      return;
    }
    const box = element.union(element.connectedNodes()).renderedBoundingBox();
    const hidden = Math.min(
      box.x2 + 40 - (cy.width() - selectedPanel.offsetWidth),
      element.isNode() ? Infinity : box.x1 - 20
    );
    if (hidden > 0) {
      const from = Object.assign({}, isWhereMoved() ? moved.from : cy.pan());
      const to = { x: cy.pan().x - hidden, y: cy.pan().y };
      moved = { from: from, to: to, zoom: cy.zoom() };
      movePan(to, duration);
    }
  }

  function moveBack() {
    endMove();
    if (isWhereMoved()) {
      movePan(moved.from, 200);
    }
    moved = null;
  }

  deselectButton.addEventListener('click', function () {
    deselect();
  });

  // Adding ----------------------------------------------------------------

  // The label of a new entity can be typed right away.
  let focusLabel = false;

  function addEntity(position) {
    focusLabel = true;
    send('map_add_entity', position);
  }

  $(document).on('shiny:value', function (event) {
    if (focusLabel && event.name === 'selection') {
      focusLabel = false;
      setTimeout(function () {
        const label = document.querySelector('#selection [data-field="entity_label"]');
        if (label) {
          label.focus();
          label.select();
        }
      }, 50);
    }
  });

  cy.on('dbltap', function (event) {
    if (event.target === cy) {
      addEntity(event.position);
    }
  });

  document.getElementById('add_entity').addEventListener('click', function () {
    const extent = cy.extent();
    const position = {
      x: (extent.x1 + extent.x2) / 2,
      y: (extent.y1 + extent.y2) / 2
    };
    // Do not cover another entity.
    const covers = function (node) {
      return Math.abs(node.position('x') - position.x) < 170 &&
        Math.abs(node.position('y') - position.y) < 90;
    };
    while (cy.nodes().some(covers)) {
      position.y += 100;
    }
    addEntity(position);
  });

  // Connecting and removing -----------------------------------------------

  const edgeHandles = cy.edgehandles({
    snap: true,
    snapThreshold: 30,
    hoverDelay: 0,
    canConnect: function (source, target) { return !source.same(target); }
  });

  let hovered = null;
  let hideTimer = null;
  let connecting = false;

  function toolButton(className, title, text) {
    const button = document.createElement('button');
    button.type = 'button';
    button.className = className;
    button.title = title;
    button.setAttribute('aria-label', title);
    button.textContent = text;
    button.hidden = true;
    button.addEventListener('mouseenter', function () { clearTimeout(hideTimer); });
    button.addEventListener('mouseleave', hideSoon);
    tools.appendChild(button);
    return button;
  }

  const connectButton = toolButton('systemic-connect', '', '');
  const removeButton = toolButton('systemic-remove', '', '×');

  // The text of what is under the mouse, when it is hidden or too small to read.
  const hint = document.createElement('div');
  hint.className = 'systemic-hint';
  hint.hidden = true;
  tools.appendChild(hint);
  let pointed = null;

  function placeHint() {
    const element = pointed && pointed.inside() ? pointed : null;
    const text = element ? element.data('label') : '';
    hint.hidden = !text ||
      (textShown && element.numericStyle('font-size') * cy.zoom() >= 9);
    if (hint.hidden) {
      return;
    }
    hint.textContent = text;
    let x, above, below;
    if (element.isNode()) {
      const box = element.renderedBoundingBox({ includeLabels: false, includeOverlays: false });
      x = (box.x1 + box.x2) / 2;
      above = box.y1 - 6;
      below = box.y2 + 6;
    } else {
      const middle = element.renderedMidpoint();
      x = middle.x;
      above = middle.y - 30; // the button to remove it is there
      below = middle.y + 10;
    }
    const left = Math.min(x - hint.offsetWidth / 2, tools.clientWidth - hint.offsetWidth - 4);
    const fits = below + hint.offsetHeight <= tools.clientHeight;
    hint.style.left = Math.max(4, left) + 'px';
    hint.style.top = (fits ? below : above - hint.offsetHeight) + 'px';
  }

  // The buttons are shown for what is under the mouse, or else selected.
  function activeElement() {
    if (hovered && hovered.inside()) {
      return hovered;
    }
    return cy.elements(':selected').first();
  }

  function placeTools() {
    const element = activeElement();
    const none = !element || element.empty() || connecting || readOnly;
    removeButton.hidden = none;
    connectButton.hidden = none || !element.isNode();
    if (none) {
      return;
    }
    if (element.isNode()) {
      const box = element.renderedBoundingBox({ includeLabels: false, includeOverlays: false });
      connectButton.style.left = (box.x2 - 9) + 'px';
      connectButton.style.top = ((box.y1 + box.y2) / 2 - 9) + 'px';
      removeButton.style.left = (box.x2 - 24) + 'px';
      removeButton.style.top = (box.y1 - 12) + 'px';
    } else {
      const middle = element.renderedMidpoint();
      removeButton.style.left = (middle.x + 8) + 'px';
      removeButton.style.top = (middle.y - 26) + 'px';
    }
  }

  function hideSoon() {
    clearTimeout(hideTimer);
    hideTimer = setTimeout(function () {
      hovered = null;
      pointed = null;
      placeTools();
      placeHint();
    }, 250);
  }

  cy.on('mouseover', 'node, edge', function (event) {
    clearTimeout(hideTimer);
    pointed = event.target;
    placeHint();
    if (connecting) {
      return;
    }
    hovered = event.target;
    placeTools();
  });
  cy.on('mouseout', 'node, edge', hideSoon);
  // Cytoscape has no mouseout when the pointer leaves the canvas.
  container.addEventListener('mouseleave', hideSoon);
  cy.on('render', placeTools);
  cy.on('render', placeHint);

  connectButton.addEventListener('mousedown', function (event) {
    const node = activeElement();
    if (event.button !== 0 || !node || node.empty() || !node.isNode()) {
      return;
    }
    event.preventDefault();
    edgeHandles.start(node);
  });

  cy.on('ehstart', function () {
    connecting = true;
    placeTools();
  });

  cy.on('ehcomplete', function (event, source, target, edge) {
    edge.remove(); // R creates the relationship, and sends it back
    send('map_connect', { from: source.id(), to: target.id() });
  });

  cy.on('ehstop', function () {
    connecting = false;
    hovered = null;
    placeTools();
  });

  window.addEventListener('mouseup', function () {
    if (connecting) {
      edgeHandles.stop();
    }
  });

  removeButton.addEventListener('click', function () {
    const element = activeElement();
    if (element && element.nonempty()) {
      send('map_remove', element.id());
    }
  });

  document.addEventListener('keydown', function (event) {
    const typing = event.target.closest('input, textarea, select, .modal');
    const selected = cy.elements(':selected').first();
    const touring = document.body.classList.contains('driver-active');
    if ((event.key === 'Delete' || event.key === 'Backspace') && !typing && !touring && !yamlView && selected.nonempty()) {
      event.preventDefault();
      send('map_remove', selected.id());
    }
    if (event.key === 'Escape' && !typing && !touring && !event.defaultPrevented && selected.nonempty()) {
      deselect();
    }
  });

  // Dialog to confirm a removal ---------------------------------------------

  const mac = /Mac|iPhone|iPad/.test(navigator.platform);
  document.documentElement.classList.toggle('systemic-mac', mac);

  // The reason can be typed right away, then Cmd+Enter or Ctrl+Enter removes.
  $(document).on('shown.bs.modal', function () {
    const reason = document.getElementById('remove_reason');
    if (reason) {
      reason.focus();
    }
  });

  document.addEventListener('keydown', function (event) {
    const confirm = document.getElementById('confirm_remove');
    const chord = mac ? event.metaKey : event.ctrlKey;
    if (event.key === 'Enter' && chord && !event.repeat && confirm) {
      event.preventDefault();
      confirm.focus(); // leaves the field being typed in, so that it is sent
      confirm.click();
    }
  });

  // Storage can be blocked: the choice then lasts as long as the page.
  function remember(name, value) {
    try {
      localStorage.setItem(name, value);
    } catch (e) { }
  }

  function recall(name) {
    try {
      return localStorage.getItem(name);
    } catch (e) {
      return null;
    }
  }

  function rememberAsk(value) {
    remember('systemic-ask-removal', value);
  }

  function askRemoval() {
    return recall('systemic-ask-removal') !== 'false';
  }

  Shiny.addCustomMessageHandler('systemic:ask-removal', rememberAsk);

  $(document).on('change', '.systemic-ask input', function () {
    rememberAsk(this.checked);
    send('ask_removal', this.checked);
  });

  // Toolbar ---------------------------------------------------------------

  document.getElementById('systemic-fit').addEventListener('click', fit);

  // Around the middle of what is shown. Cytoscape stays within its limits.
  function zoomBy(factor) {
    cy.zoom({
      level: cy.zoom() * factor,
      renderedPosition: { x: cy.width() / 2, y: cy.height() / 2 }
    });
  }

  document.getElementById('systemic-zoom-in').addEventListener('click', function () {
    zoomBy(1.25);
  });
  document.getElementById('systemic-zoom-out').addEventListener('click', function () {
    zoomBy(1 / 1.25);
  });

  $(document).on('click', '[data-layout]', function () {
    if (cy.nodes().nonempty()) {
      arrange(this.dataset.layout);
      fit();
    }
  });

  document.getElementById('open_button').addEventListener('click', function () {
    const input = document.getElementById('open_file');
    input.value = ''; // the same file can be opened again
    input.click();
  });

  // YAML --------------------------------------------------------------------

  // It covers the map. The tools of the map do nothing in the meantime.
  const yamlBox = document.getElementById('systemic-yaml');
  const yamlEditor = document.getElementById('yaml');
  const viewButton = document.getElementById('systemic-view-as');
  let yamlView = false;
  let yamlShown = null; // the item that the text was scrolled to

  // What cannot be used in this view, or on an earlier version.
  function updateBar() {
    container.inert = yamlView;
    tools.inert = yamlView;
    document.getElementById('systemic-view').inert = yamlView;
    ['systemic-arrange', 'add_entity'].forEach(function (id) {
      document.getElementById(id).inert = yamlView || readOnly;
    });
    document.getElementById('systemic-template').inert = readOnly;
  }

  // The bar of a version takes some of the height of the map.
  new MutationObserver(function () {
    cy.resize();
    fit();
  }).observe(document.getElementById('version_bar'), { childList: true });

  function viewAsYaml(value) {
    yamlView = value;
    yamlShown = null;
    yamlBox.hidden = !value;
    updateBar();
    const label = viewButton.querySelector('[data-label]');
    label.dataset.label = value ? 'view_map' : 'view_yaml';
    label.textContent = labels[label.dataset.label] || label.textContent;
    send('yaml_view', value);
  }

  viewButton.addEventListener('click', function () {
    viewAsYaml(!yamlView);
  });

  Shiny.addCustomMessageHandler('systemic:yaml', async function (message) {
    await customElements.whenDefined('bslib-code-editor');
    await yamlEditor.initPromise;
    const scroller = yamlEditor.querySelector('.prism-code-editor');
    const top = scroller.scrollTop;
    yamlEditor.value = message.text;
    scroller.scrollTop = top;
    const lines = scroller.querySelectorAll('.pce-line');
    lines.forEach(function (line, i) {
      line.classList.toggle('systemic-selected-line',
        Boolean(message.lines) && i + 1 >= message.lines[0] && i + 1 <= message.lines[1]);
      line.classList.toggle('systemic-added-line', Boolean(message.marks) && message.marks[i] === '+');
      line.classList.toggle('systemic-removed-line', Boolean(message.marks) && message.marks[i] === '-');
    });
    const first = message.lines ? message.lines[0] - 1 :
      (message.marks || []).findIndex(function (mark) { return mark; });
    // Not at each edit, only for another item.
    if (message.marks && message.id !== yamlShown) {
      scroller.scrollTop = 0;
    }
    if (lines[first] && message.id !== yamlShown) {
      const line = lines[first];
      scroller.scrollTop += line.getBoundingClientRect().top -
        scroller.getBoundingClientRect().top - scroller.clientHeight / 4;
    }
    yamlShown = message.id;
  });

  // Unsaved changes -------------------------------------------------------

  let unsaved = false;

  Shiny.addCustomMessageHandler('systemic:unsaved', function (value) {
    unsaved = value;
  });

  // The desktop application asks before it quits. There, this would silently
  // prevent it from quitting.
  const desktop = / Electron\//.test(navigator.userAgent);

  window.addEventListener('beforeunload', function (event) {
    if (unsaved && !desktop) {
      event.preventDefault();
      event.returnValue = ''; // needed by some browsers
    }
  });

  // Tour ------------------------------------------------------------------

  let labels = {}; // in the language of the page

  // Entities and relationships are drawn on a canvas. This stands for one of
  // them, to point at.
  const tourTarget = document.createElement('div');
  tourTarget.id = 'systemic-tour-target';
  tools.appendChild(tourTarget);

  function pointAt(element) {
    const box = element.renderedBoundingBox({ includeOverlays: false });
    tourTarget.style.left = box.x1 + 'px';
    tourTarget.style.top = box.y1 + 'px';
    tourTarget.style.width = box.w + 'px';
    tourTarget.style.height = box.h + 'px';
  }

  function activeTab() {
    const link = document.querySelector('.systemic-sidebar .nav-link.active');
    return link ? link.dataset.value : 'project';
  }

  const tabsToggle = document.querySelector('.bslib-sidebar-layout > .collapse-toggle');

  function tabsAreOpen() {
    return tabsToggle.getAttribute('aria-expanded') === 'true';
  }

  function showTab(name) {
    if (!tabsAreOpen()) {
      tabsToggle.click();
    }
    if (name !== activeTab()) {
      document.querySelector('.systemic-sidebar [data-value="' + name + '"]').click();
    }
  }

  // The tour lasts until it is ended, which brings back the map that was open
  // before. Closing its last step, or any other, keeps the example.
  const tourButton = document.getElementById('systemic-tour');
  let touring = false;
  let tabBefore = null;
  let tabsWereOpen = true;

  function labelTourButton() {
    tourButton.dataset.label = touring ? 'end_tour' : 'tour';
    tourButton.textContent = labels[tourButton.dataset.label] || tourButton.textContent;
    tourButton.classList.toggle('btn-outline-secondary', !touring);
    tourButton.classList.toggle('btn-warning', touring);
  }

  tourButton.addEventListener('click', function () {
    this.blur();
    send(touring ? 'tour_end' : 'tour_start', true);
  });

  let partsBefore = null; // what was open in the Project tab

  Shiny.addCustomMessageHandler('systemic:touring', function (value) {
    if (touring && !value && tabBefore) {
      showTab(tabBefore);
      if (!tabsWereOpen) {
        tabsToggle.click();
      }
    }
    if (touring && !value && partsBefore) {
      openParts.clear();
      partsBefore.forEach(function (name) { openParts.add(name); });
      partsBefore = null;
      showOpenParts();
    }
    touring = value;
    labelTourButton();
  });

  Shiny.addCustomMessageHandler('systemic:tour', function (steps) {
    if (yamlView) {
      viewAsYaml(false);
    }
    tabBefore = activeTab();
    tabsWereOpen = tabsAreOpen();
    partsBefore = partsBefore || new Set(openParts);

    const guide = window.driver.js.driver({
      steps: steps.map(function (step, i) {
        const item = step.item ? cy.getElementById(step.item) : null;
        const popover = { title: step.title, description: step.text };
        if (i === steps.length - 1) {
          popover.showProgress = false;
          popover.popoverClass = 'systemic-tour-end';
          popover.onNextClick = function () {
            guide.destroy();
            send('tour_end', true);
          };
          popover.onPopoverRender = function (parts) {
            const keep = document.createElement('button');
            keep.type = 'button';
            keep.id = 'systemic-tour-keep';
            keep.textContent = labels.keep_example;
            keep.addEventListener('click', function () { guide.destroy(); });
            parts.footerButtons.insertBefore(keep, parts.nextButton);
          };
        }
        return {
          element: step.element || (item ? '#systemic-tour-target' : undefined),
          popover: popover,
          onHighlightStarted: function () {
            if (item) {
              if (!item.selected()) {
                cy.elements(':selected').unselect();
                item.select();
              }
              // Now, so that the step points at where the item ends up.
              selectedPanel.hidden = false;
              uncover(item, 0);
              pointAt(item);
            }
            if (step.tab && step.tab !== 'selection') {
              deselect();
              showTab(step.tab);
            }
            [].concat(step.open || []).forEach(function (name) { openParts.add(name); });
            showOpenParts();
          }
        };
      }),
      showProgress: true,
      progressText: '{{current}} / {{total}}',
      nextBtnText: labels.next_step,
      prevBtnText: labels.previous_step,
      doneBtnText: labels.end_tour,
      disableActiveInteraction: true,
      stagePadding: 4
    });
    guide.drive();
  });

  // Language --------------------------------------------------------------

  Shiny.addCustomMessageHandler('systemic:labels', function (message) {
    document.documentElement.lang = message.language;
    labels = message.labels;
    document.querySelectorAll('[data-label]').forEach(function (element) {
      element.textContent = message.labels[element.dataset.label];
    });
    [
      [connectButton, 'connect'],
      [removeButton, 'remove'],
      [deselectButton, 'deselect'],
      [document.getElementById('systemic-help'), 'help'],
      [document.getElementById('systemic-zoom-in'), 'zoom_in'],
      [document.getElementById('systemic-zoom-out'), 'zoom_out'],
      [document.getElementById('systemic-fit'), 'fit'],
      [textButton, 'show_text']
    ].forEach(function (pair) {
      pair[0].title = message.labels[pair[1]];
      pair[0].setAttribute('aria-label', message.labels[pair[1]]);
    });
  });

  $(document).on('click', '[data-systemplate]', function () {
    send('systemplate', this.dataset.systemplate);
  });

  $(document).on('click', '[data-language]', function () {
    send('language', this.dataset.language);
  });

  // Forms -----------------------------------------------------------------

  $(document).on('change', '.systemic-field', function () {
    send('field_edit', {
      path: JSON.parse(this.dataset.path),
      field: this.dataset.field,
      kind: this.dataset.kind,
      value: this.value
    });
  });

  $(document).on('click', '.systemic-remove-field:not(.systemic-remove-listed)', function () {
    send('field_edit', {
      path: JSON.parse(this.dataset.path),
      field: this.dataset.field,
      kind: 'text',
      value: '',
      remove: true
    });
  });

  function addField(box) {
    send('field_add', {
      path: JSON.parse(box.dataset.path),
      field: box.querySelector('.systemic-add-name').value,
      value: box.querySelector('.systemic-add-value').value
    });
  }

  function recordVersion(box) {
    const input = box.querySelector('input');
    send('version_record', input.value);
    input.value = ''; // not a message for the next version
  }

  // What is written for the next version is kept when the form is drawn again.
  $(document).on('change', '.systemic-add-version input', function () {
    send('version_message', this.value);
  });
  $(document).on('change', '.systemic-why', function () {
    send('reason_edit', {
      section: this.dataset.section,
      id: this.dataset.id,
      change: this.dataset.change,
      value: this.value
    });
  });

  // The form of the project is drawn again when something is added or removed.
  // What was open, and how far the lists of types were scrolled, stays the same.
  const openParts = new Set(['entityTypes', 'relationshipTypes']);
  const scrolled = {};
  let newType = null;

  function partName(part) {
    return part.dataset.fold || part.dataset.type;
  }

  document.addEventListener('toggle', function (event) {
    const part = event.target;
    if (!part.matches('.systemic-fold, .systemic-type') || !part.isConnected) {
      return;
    }
    if (!part.open) {
      openParts.delete(partName(part));
    } else if (!openParts.has(partName(part))) {
      openParts.add(partName(part));
      if (part.matches('.systemic-type')) {
        part.scrollIntoView({ block: 'nearest' }); // it can open below the end of the list
      }
    }
  }, true); // toggle does not bubble

  document.addEventListener('scroll', function (event) {
    if (event.target.matches && event.target.matches('.systemic-types')) {
      scrolled[partName(event.target.closest('.systemic-fold'))] = event.target.scrollTop;
    }
  }, true); // neither does scroll

  function showOpenParts() {
    document.querySelectorAll('#project .systemic-fold, #project .systemic-type').forEach(function (part) {
      part.open = openParts.has(partName(part));
    });
  }

  new MutationObserver(function () {
    showOpenParts();
    document.querySelectorAll('.systemic-types').forEach(function (types) {
      types.scrollTop = scrolled[partName(types.closest('.systemic-fold'))] || 0;
      types.querySelectorAll('.systemic-type').forEach(function (type) {
        if (partName(type) === newType) {
          newType = null;
          type.scrollIntoView({ block: 'nearest' });
        }
      });
    });
  }).observe(document.getElementById('project'), { childList: true });

  $(document).on('change', '.systemic-type .systemic-field', function () {
    const type = this.closest('.systemic-type');
    const shown = type.querySelector('[data-shows="' + this.dataset.field + '"]');
    const swatch = type.querySelector('.systemic-swatch');
    if (shown) {
      shown.textContent = this.value;
    } else if (this.dataset.field === 'pencolor') {
      swatch.style.borderColor = this.value;
    } else if (this.dataset.field === 'style') {
      swatch.style.borderStyle = this.value || swatch.dataset.style;
    }
  });

  // A new type opens, to be edited.
  function addType(box) {
    const id = box.querySelector('input').value.trim();
    newType = box.dataset.section + ' ' + id;
    openParts.add(newType);
    send('type_add', { section: box.dataset.section, id: id });
  }

  $(document).on('change', '.systemic-listed .systemic-field', function () {
    const shown = this.closest('.systemic-listed')
      .querySelector('[data-shows="' + this.dataset.field + '"]');
    if (shown) {
      shown.textContent = this.value;
    }
  });

  // The form is drawn again with the new item. The focus goes back to the box, to
  // add the next one.
  function addListed(box) {
    const name = box.querySelector('input').value;
    const field = box.closest('.systemic-list').dataset.field;
    if (name.trim()) {
      $('#project').one('shiny:value', function () {
        setTimeout(function () {
          document.querySelector('.systemic-list[data-field="' + field + '"] .systemic-add-listed input').focus();
        });
      });
    }
    send('list_add', { field: field, name: name });
  }

  $(document).on('click', '.systemic-add-listed button', function () {
    addListed(this.parentElement);
  });
  $(document).on('keydown', '.systemic-add-listed input', function (event) {
    if (event.key === 'Enter') {
      addListed(this.parentElement);
    }
  });
  $(document).on('click', '.systemic-remove-listed', function () {
    send('list_remove', {
      field: this.closest('.systemic-list').dataset.field,
      index: this.dataset.index
    });
  });

  $(document).on('click', '.systemic-add-field button', function () {
    addField(this.parentElement);
  });
  $(document).on('click', '.systemic-add-type button', function () {
    addType(this.parentElement);
  });
  $(document).on('click', '.systemic-add-version button', function () {
    recordVersion(this.parentElement);
  });
  $(document).on('keydown', '.systemic-add-version input', function (event) {
    if (event.key === 'Enter') {
      recordVersion(this.parentElement);
    }
  });
  $(document).on('click', '.systemic-view-version', function () {
    send('version_view', this.dataset.version);
  });
  $(document).on('click', '.systemic-restore', function () {
    send('version_restore', this.dataset.version);
  });
  $(document).on('click', '.systemic-restore-item', function () {
    send('item_restore', {
      section: this.dataset.section,
      id: this.dataset.id,
      alone: this.dataset.alone === 'true'
    });
  });
  $(document).on('click', '.systemic-delete-item', function () {
    send('item_delete', { section: this.dataset.section, id: this.dataset.id });
  });
  $(document).on('keydown', '.systemic-add-field input, .systemic-add-type input', function (event) {
    if (event.key === 'Enter') {
      const box = this.parentElement;
      (box.classList.contains('systemic-add-type') ? addType : addField)(box);
    }
  });

  new ResizeObserver(function () { cy.resize(); }).observe(container);

  $(document).one('shiny:sessioninitialized', function () {
    send('ask_removal', askRemoval());
    send('map_ready', document.documentElement.lang);
  });
});
