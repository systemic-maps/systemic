# Agent instructions for systemic

R package that reads, writes, checks and edits system maps in the
SYSTEMIC format, a YAML-based standard. `run_systemic()` is a Shiny
editor, drawn with Cytoscape.js.

## Build and test

Run R with English messages:

```sh
LANGUAGE=en Rscript -e 'devtools::test()'
LANGUAGE=en Rscript -e 'devtools::document()'
LANGUAGE=en Rscript -e 'devtools::check()'
```

- `README.md` is generated: edit `README.Rmd`, then run
  `devtools::build_readme()`.
- The tests of the translations are skipped in the `C` and `C.UTF-8`
  locales, and `R CMD check` skips the one that needs `po/`. Run
  `devtools::test()` in a locale such as `en_US.UTF-8` after changing a
  message.
- Tests cover the server of the editor with `shiny::testServer()`, not
  `editor.js`. Try changes to the canvas in a browser.

## Where things are

| Path | Content |
| --- | --- |
| `R/systemic.R`, `R/yaml.R` | Read and write `.systemic` files |
| `R/sysmap.R` | Versions of a map, and `.sysmap` files |
| `R/edit.R` | Changes to a map, as functions that return the new map |
| `R/validate.R` | Checks |
| `R/cytoscape.R` | From a map to Cytoscape elements and styles |
| `R/app.R`, `R/forms.R`, `R/tour.R` | The editor |
| `R/language.R`, `po/` | Translations |
| `inst/app/www/editor.js` | The canvas |
| `dev/cytoscape/` | An early prototype, not part of the package |

## Invariants

- **Nothing in a file is lost but YAML comments.** A `systemic` object
  mirrors the file, and fields that the package does not know are kept
  and written back. Do not turn it into tibbles to edit it:
  `systemic_tables()` is for analysis only.
- **YAML is read as in YAML 1.2.** Only `true` and `false` are logical,
  sequences stay lists, and integers that R cannot represent are kept
  verbatim. Read and write through `yaml_parse()` and `yaml_format()`.
- **The R session owns the map.** `editor.js` draws what R sends, and
  reports what the user does as Shiny inputs. It holds no map of its own.
- **Checks report, they never block.** A map with problems can be opened,
  edited and saved. What cannot be drawn is left out of the canvas, not
  of the map.
- **Unsaved changes are not lost without asking.**
- **The editor works without a network connection.** JavaScript libraries
  are bundled in `inst/app/www/vendor`, never loaded from a CDN, and
  listed with their version and license in `inst/COPYRIGHTS`.

`entity_position` and the `.sysmap` format are provisional, not part of
the SYSTEMIC standard. The format is described at the top of
`R/sysmap.R`: keep that description up to date.

## Messages and languages

- Every message shown to users goes through `gettext()`, `gettextf()` or
  `ngettext()`, in English, as a whole sentence rather than pieces put
  together.
- After changing a message, run `tools::update_pkg_po(".")` and translate
  it in each `po/R-<language>.po`. A test fails when a translation is
  missing. See `po/README.md`.
- A Shiny process can serve users in several languages. In the server,
  code that makes text runs in `localized()`, so that it uses the
  language of its session.
- Text that is always on the page is in `static_labels()`. `editor.js`
  has no text of its own.

## Conventions

- Roxygen with markdown, testthat 3e.
- Call other packages with `::`. Report errors with `cli::cli_abort()`.
- Note changes that users can see in `NEWS.md`.
