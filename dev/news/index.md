# Changelog

## rmacrostrat (development version)

- Added get_tiles to retrieve vectorized map tile data from the
  [Macrostrat tile server](https://tiles.macrostrat.org/)
- Examples that query the Macrostrat API now only run in interactive
  sessions (`@examplesIf interactive()`), so CRAN checks no longer fail
  when the API is unavailable or has changed
- rmacrostrat now requires data.table \>= 1.16.0
- Removed the `exp` argument from
  [`def_drilling_sites()`](https://rmacrostrat.palaeoverse.org/dev/reference/def_drilling_sites.md),
  because the Macrostrat API no longer supports it

## rmacrostrat 1.0.0

CRAN release: 2024-10-18

- Accepted peer-reviewed version
- Updated citation file
- Minor changes to stratigraphic column vignette

## rmacrostrat 0.0.2

CRAN release: 2024-09-17

- Minor changes to geological completeness vignette
- Minor changes to docs (get_eodp)

## rmacrostrat 0.0.1

CRAN release: 2024-07-31

- Initial CRAN submission.
