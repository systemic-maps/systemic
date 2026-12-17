
<!-- README.md is generated from README.Rmd. Please edit that file -->

# systemic

<!-- badges: start -->
[![R-CMD-check](https://github.com/systemic-maps/systemic/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/systemic-maps/systemic/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

systemic reads, writes, checks and edits system maps in the SYSTEMIC
format, a YAML-based standard to document entities, their relationships,
and the discussions around them.

This is a work in progress.

## Installation

``` r
# install.packages("pak")
pak::pak("systemic-maps/systemic")
```

## Edit a map

``` r
library(systemic)

run_systemic()                    # start from an empty map
run_systemic(example_systemic("obesity"))  # or open a file
```

- Double-click the background to add an entity.
- Drag the orange dot of an entity to another one to relate them.
- Select an entity or a relationship to edit its properties. Any other
  field can be added, with a YAML value.
- File \> Save writes the map to a SYSTEMIC file, with the position of
  each entity in `entity_position` (provisional, not part of the
  SYSTEMIC standard yet). YAML comments are not kept.
- Removed entities stay in the file, with `entity_status: removed`, and
  can be restored from the Removed tab. Relationships have a similar
  `relationship_status` (provisional). What was added since the last
  version is deleted right away.

The editor can also save a `.sysmap` file, which holds the map and its
earlier versions, so that any of them can be restored. Each version has
a message, and can say why each entity or relationship was added,
removed or edited. This format is provisional. It is a zip archive,
where each version is a `.systemic` file.

The editor is in English and Dutch. It starts in the language that the
browser prefers, and has a menu to change it.
`run_systemic(language = "nl")` or `?lang=nl` in the address also set
it. On a server, R must not run in the `C` or `C.UTF-8` locale, as
messages are not translated there: use for example `LANG=en_US.UTF-8`.
See `po/README.md` to add a language.

To deploy the editor on Shiny Server, use this `app.R`:

``` r
systemic::run_systemic()
```

## Use maps in R

``` r
library(systemic)

system <- read_systemic(example_systemic())
systemic_tables(system)$relationships
#> # A tibble: 7 × 4
#>   relationship_id relationship_from            relationship_to relationship_type
#>   <chr>           <chr>                        <chr>           <chr>            
#> 1 rel_01          employment_opportunities_86… loneliness_867… causal           
#> 2 rel_02          social_network_size_86797pmp loneliness_867… causal           
#> 3 rel_03          mild_intellectual_disabilit… loneliness_867… causal           
#> 4 rel_04          local_facilities_86797d86    loneliness_867… causal           
#> 5 rel_05          literacy_86798xl7            loneliness_867… causal           
#> 6 rel_06          loneliness_86796mcc          mental_health_… causal           
#> 7 rel_7           loneliness_86796mcc          physical_healt… causal

validate_systemic(system)
#> # A tibble: 8 × 4
#>   severity section  id                                    message               
#>   <chr>    <chr>    <chr>                                 <chr>                 
#> 1 warning  entities loneliness_86796mcc                   "entity_level \"perso…
#> 2 warning  entities mental_health_problems_86798bhc       "entity_level \"perso…
#> 3 warning  entities physical_health_problems_867976zl     "entity_level \"perso…
#> 4 warning  entities literacy_86798xl7                     "entity_level \"perso…
#> 5 warning  entities local_facilities_86797d86             "entity_level \"neigh…
#> 6 warning  entities mild_intellectual_disability_86797ksg "entity_level \"neigh…
#> 7 warning  entities social_network_size_86797pmp          "entity_level \"neigh…
#> 8 warning  entities employment_opportunities_86797rz1     "entity_level \"neigh…
```

`write_systemic()` writes a map to a file.
