# gettext() does not translate in the C locale, nor in C.UTF-8, which is the
# default of many Linux servers and containers.
can_translate <- function() {
  !grepl("^(C|POSIX)([.]|$)", Sys.getlocale("LC_MESSAGES"))
}

skip_if_not_translated <- function() {
  skip_if_not(can_translate(), "Messages are not translated in this locale")
}
