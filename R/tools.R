#' @importFrom rlang caller_env
check_file_exist <- function(file, error_call = caller_env()) {
  if (!fs::file_exists(file)) {
    cli::cli_abort(gettext("File {.file {file}} does not exist"), call = error_call)
  }

  invisible(file)
}
