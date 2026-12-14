# Translations

Messages are written in English in the R code, with `gettext()`,
`gettextf()` or `ngettext()`. `R-<language>.po` has their translations.

After changing messages in the code, or a translation:

``` r
tools::update_pkg_po(".")
```

This needs the GNU gettext tools. It updates the `.po` files, and compiles them
to `inst/po`, which is what R uses. Messages that are not translated are shown
in English.

To add a language, copy `R-systemic.pot` to `R-<language>.po`, translate it, and
add the language to `languages` in `R/language.R`.
