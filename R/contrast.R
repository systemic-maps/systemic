# The text of an entity must be readable on its fill. The color that the map
# asks for is used when it has enough contrast, otherwise white or black,
# whichever is the most readable. One of them always has enough contrast.

# Minimum for normal text in the Web Content Accessibility Guidelines (AA).
minimum_contrast <- 4.5

readable_color <- function(color, fill) {
  contrast <- contrast_ratio(color, fill)
  if (is.na(contrast) || contrast >= minimum_contrast) return(color)
  if (contrast_ratio("#ffffff", fill) >= contrast_ratio("#000000", fill)) "#ffffff" else "#000000"
}

# NA when one of the colors is not known to R.
contrast_ratio <- function(x, y) {
  luminance <- sort(c(relative_luminance(x), relative_luminance(y)), na.last = TRUE)
  (luminance[[2]] + 0.05) / (luminance[[1]] + 0.05)
}

relative_luminance <- function(color) {
  rgb <- tryCatch(grDevices::col2rgb(color)[, 1] / 255, error = function(e) rep(NA_real_, 3))
  linear <- ifelse(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
  sum(linear * c(0.2126, 0.7152, 0.0722))
}

# The fill and text colors that the map asks for, from aesthetics in order of
# precedence. Those of the map itself come last, and then the default ones.
entity_colors <- function(x, ...) {
  asked <- function(name) {
    for (source in list(..., x$global_aesthetics$aesthetics_node)) {
      value <- if (is_mapping(source)) as_text(source[[name]]) else ""
      if (nzchar(value)) return(cytoscape_value(value, name))
    }
    default_systemplate()$aesthetics$aesthetics_node[[name]]
  }
  list(
    fill = asked("fillcolor"),
    text = asked("fontcolor")
  )
}
