# Sequences stay lists, so that `[x]` is not written back as `x`.
# As in YAML 1.2, only `true` and `false` are logical: `no` or `y` are text.
# Integers that R cannot represent are kept verbatim.
yaml_parse <- function(text) {
  yaml::yaml.load(
    paste(text, collapse = "\n"),
    handlers = list(
      seq = as.list,
      "bool#yes" = function(x) if (tolower(x) == "true") TRUE else x,
      "bool#no" = function(x) if (tolower(x) == "false") FALSE else x,
      int = function(x) {
        value <- suppressWarnings(as.integer(x))
        if (is.na(value)) structure(x, class = "verbatim") else value
      }
    )
  )
}

parse_input <- function(text) {
  tryCatch(yaml_parse(text), error = function(e) {
    cli::cli_abort(gettext("This is not valid YAML, so the field was not changed."))
  })
}

yaml_format <- function(x) {
  text <- yaml::as.yaml(
    x,
    indent.mapping.sequence = TRUE,
    handlers = list(
      logical = yaml::verbatim_logical,
      numeric = function(x) {
        text <- format(x, digits = 15, trim = TRUE)
        if (is.finite(x) && !grepl("[.e]", text)) text <- paste0(text, ".0")
        structure(text, class = "verbatim")
      }
    )
  )
  sub("\n$", "", text)
}

is_mapping <- function(x) is.list(x) && !is.null(names(x))

# The first and last line of an item in the text of a map, or NULL. The text is
# from format_systemic(), so items are indented, and start with a dash.
item_lines <- function(text, section, id) {
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  found <- grep(sprintf("^ *(- )?%s: [\"']?%s[\"']?$", id_field(section), id), lines)
  if (length(found) == 0L) return(NULL)
  indent <- function(x) nchar(sub("^( *).*", "\\1", x))
  dashes <- grep("^ *- ", lines)
  field <- sub("^( *)- ", "\\1  ", lines[found[[1]]])
  starts <- dashes[dashes <= found[[1]] & indent(lines[dashes]) == indent(field) - 2L]
  if (length(starts) == 0L) return(NULL)
  first <- max(starts)
  after <- which(seq_along(lines) > first & nzchar(lines) & indent(lines) <= indent(lines[first]))
  c(first, if (length(after)) min(after) - 1L else length(lines))
}
