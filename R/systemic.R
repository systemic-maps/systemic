#' Read a SYSTEMIC file
#'
#' @param file Path to a SYSTEMIC file.
#'
#' @return An object of class `systemic`.
#' @export
#'
#' @examples
#' system <- read_systemic(example_systemic())
#' system$entities
#' system$relationships
read_systemic <- function(file) {
  data <- yaml::read_yaml(check_file_exist(file))

  if (!is.list(data) || is.null(data[["SYSTEMIC"]])) {
    stop("Invalid SYSTEMIC file.", call. = FALSE)
  }

  data <- jsonlite::fromJSON(
    jsonlite::toJSON(
      data[["SYSTEMIC"]],
      auto_unbox = TRUE,
      null = "null"
    ),
    simplifyDataFrame = TRUE,
    flatten = TRUE
  )

  tables <- vapply(data, is.data.frame, logical(1))
  data[tables] <- lapply(data[tables], tibble::as_tibble)

  structure(data, class = "systemic")
}

#' Example SYSTEMIC file
#'
#' @return The path to an example SYSTEMIC file.
#' @export
#'
#' @examples
#' example_systemic()
example_systemic <- function() {
  system.file(
    "examples", "example.systemic",
    package = "systemic",
    mustWork = TRUE
  )
}
