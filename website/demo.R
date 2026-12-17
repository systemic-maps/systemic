# Records demo.mp4 and its first image, demo.jpg: plays a scenario in the editor, in
# a Chrome without a window. .github/workflows/website.yaml runs it each time it
# makes the website. It needs callr, chromote, av and pkgload. From the root of the
# package:
#
#   Rscript website/demo.R

fps <- 20
port <- 7470
frames <- tempfile("frames")
dir.create(frames)

app <- callr::r_bg(function(port) {
  pkgload::load_all(".", quiet = TRUE)
  print(run_systemic(example_systemic(), port = port, launch.browser = FALSE, language = "en"))
}, list(port), env = c(callr::rcmd_safe_env(), LANGUAGE = "en"))
for (i in 1:100) {
  ready <- tryCatch({
    close(suppressWarnings(socketConnection(port = port, open = "r+", timeout = 1)))
    TRUE
  }, error = function(e) FALSE)
  if (ready) break
  Sys.sleep(0.2)
}

b <- chromote::ChromoteSession$new(width = 1280, height = 720)
b$Emulation$setDeviceMetricsOverride(
  width = 1280, height = 720, deviceScaleFactor = 1.5, mobile = FALSE
)
js <- function(...) {
  result <- b$Runtime$evaluate(sprintf(...), returnByValue = TRUE, awaitPromise = TRUE)
  if (!is.null(result$exceptionDetails)) stop(result$exceptionDetails$exception$description)
  result$result$value
}

# Filming ------------------------------------------------------------------

count <- 0L
film <- function(seconds = 1 / fps) {
  for (i in seq_len(max(1, round(seconds * fps)))) {
    count <<- count + 1L
    image <- b$Page$captureScreenshot(format = "jpeg", quality = 92)$data
    writeBin(jsonlite::base64_dec(image), file.path(frames, sprintf("%05d.jpg", count)))
  }
}

say <- function(text) js("demoCaption.textContent = %s", jsonlite::toJSON(text, auto_unbox = TRUE))

pointer <- c(1130, 560)
mouse <- function(type, at = pointer, clicks = 1) {
  pressed <- type != "mouseMoved"
  b$Input$dispatchMouseEvent(
    type = type, x = at[[1]], y = at[[2]], clickCount = if (pressed) clicks else 0,
    button = if (pressed || dragging) "left" else "none", buttons = as.integer(dragging)
  )
}
dragging <- FALSE
move <- function(to, seconds = 0.7) {
  from <- pointer
  steps <- round(seconds * fps)
  for (i in seq_len(steps)) {
    part <- (1 - cos(pi * i / steps)) / 2
    pointer <<- from + (to - from) * part
    js("demoCursor.style.transform = 'translate(%fpx, %fpx)'", pointer[[1]], pointer[[2]])
    mouse("mouseMoved")
    film()
  }
}
click <- function(times = 1) {
  for (i in seq_len(times)) {
    mouse("mousePressed", clicks = i)
    mouse("mouseReleased", clicks = i)
  }
  film(0.3)
}
type <- function(text) {
  for (letter in strsplit(text, "")[[1]]) {
    b$Input$insertText(letter)
    film()
  }
  film(0.3)
}
enter <- function() {
  for (type in c("keyDown", "keyUp")) {
    b$Input$dispatchKeyEvent(type = type, key = "Enter", code = "Enter", windowsVirtualKeyCode = 13)
  }
}

middle_of <- function(selector) {
  unlist(js("(() => {
    const box = document.querySelector(%s).getBoundingClientRect();
    return [box.x + box.width / 2, box.y + box.height / 2];
  })()", jsonlite::toJSON(selector, auto_unbox = TRUE)))
}
entity_at <- function(label) {
  unlist(js("(() => {
    const at = systemicMap.nodes().filter(n => n.data('label') === %s).renderedPosition();
    const map = document.getElementById('systemic-map').getBoundingClientRect();
    return [map.x + at.x, map.y + at.y];
  })()", jsonlite::toJSON(label, auto_unbox = TRUE)))
}

# The scenario -------------------------------------------------------------

b$Page$navigate(sprintf("http://127.0.0.1:%d", port))
for (i in 1:60) {
  Sys.sleep(0.25)
  if (isTRUE(js("Boolean(window.systemicMap && systemicMap.nodes().length)"))) break
}
Sys.sleep(1)
js("
  document.body.insertAdjacentHTML('beforeend', `
    <div id='demoCaption' style='position: fixed; left: 50%%; bottom: 44px; transform: translateX(-50%%);
      z-index: 9999; padding: 8px 18px; border-radius: 20px; background: rgba(33, 37, 41, 0.92);
      color: #fff; font-size: 19px; white-space: nowrap; pointer-events: none'></div>
    <svg id='demoCursor' width='24' height='24' viewBox='0 0 24 24' style='position: fixed; left: -3px;
      top: -2px; z-index: 10000; pointer-events: none'>
      <path d='M3 2 L3 19 L7.5 15 L10.5 21.5 L13.5 20 L10.5 14 L16.5 14 Z' fill='#000' stroke='#fff' stroke-width='1.5'/>
    </svg>`);
  demoCursor.style.transform = 'translate(1130px, 560px)'; true")

say("A system map: what contributes to loneliness, and what it leads to")
film(2.2)

say("Select an entity to see what is known about it")
move(entity_at("Low literacy"))
click()
film(1.5)
move(middle_of("#systemic-deselect"))
click()

say("Double-click to add an entity")
new <- c(entity_at("Low literacy")[[1]], entity_at("A person's experienced loneliness")[[2]])
move(new)
click(2)
film(0.6)
type("Loss of a partner")
js("document.activeElement.blur(); true")
film(0.5)
move(middle_of("#systemic-deselect"))
click()
film(0.3)

say("Drag its dot to another entity to relate them")
move(entity_at("Loss of a partner"))
film(0.3)
move(middle_of(".systemic-connect"), 0.4)
mouse("mousePressed")
dragging <- TRUE
move(entity_at("A person's experienced loneliness"), 1)
dragging <- FALSE
mouse("mouseReleased")
film(1.2)
if (!isTRUE(js("document.getElementById('systemic-selected').hidden"))) {
  move(middle_of("#systemic-deselect"))
  click()
}

say("Record a version, and say what changed")
move(middle_of("[data-value=history]"))
click()
film(0.4)
move(middle_of(".systemic-add-version input"))
click()
type("Added after the first session")
enter()
film(1.2)

say("Go back to any version, to look at it or to restore it")
move(middle_of(".systemic-version:last-child .systemic-view-version"))
click()
film(1.6)
move(middle_of(".systemic-version-bar button:nth-child(2)"))
click()
film(1)

say("The file is YAML, and shows what changed")
move(middle_of("#systemic-view-as"))
click()
film(2.6)

# Better no video than one where something did not work.
played <- js("
  systemicMap.nodes().length === 9 && systemicMap.edges().length === 8 &&
  document.querySelectorAll('.systemic-version').length === 2 &&
  document.querySelectorAll('.systemic-added-line').length > 0")
if (!isTRUE(played)) stop("The scenario did not go as planned.")

# Encoding -----------------------------------------------------------------

images <- list.files(frames, full.names = TRUE)
av::av_encode_video(images, "website/demo.mp4", framerate = fps, vfilter = "format=yuv420p", verbose = FALSE)
file.copy(images[[1]], "website/demo.jpg", overwrite = TRUE)
message(length(images) / fps, " seconds, ", round(file.size("website/demo.mp4") / 1e6, 1), " MB")
b$close()
app$kill()
