# rmacrostrat (development version)

* Added get_tiles to retrieve vectorized map tile data from the [Macrostrat tile server](https://tiles.macrostrat.org/)
* Examples that query the Macrostrat API now only run in interactive sessions (`@examplesIf interactive()`), so CRAN checks no longer fail when the API is unavailable or has changed
* Removed the `exp` argument from `def_drilling_sites()`, because the Macrostrat API no longer supports it (it was ignored, so all drilling sites were returned)

# rmacrostrat 1.0.0

* Accepted peer-reviewed version
* Updated citation file
* Minor changes to stratigraphic column vignette

# rmacrostrat 0.0.2

* Minor changes to geological completeness vignette
* Minor changes to docs (get_eodp)

# rmacrostrat 0.0.1

* Initial CRAN submission.
