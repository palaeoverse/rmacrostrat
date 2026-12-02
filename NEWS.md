# rmacrostrat (development version)

* Added get_tiles to retrieve vectorized map tile data from the [Macrostrat tile server](https://tiles.macrostrat.org/)
* More informative errors when Macrostrat is unreachable, times out, returns an HTTP error, or returns a response that cannot be read. Errors include the HTTP status and any message from the Macrostrat API, and have classes (e.g. `rmacrostrat_http_error`) inheriting from `rmacrostrat_error`

# rmacrostrat 1.0.0

* Accepted peer-reviewed version
* Updated citation file
* Minor changes to stratigraphic column vignette

# rmacrostrat 0.0.2

* Minor changes to geological completeness vignette
* Minor changes to docs (get_eodp)

# rmacrostrat 0.0.1

* Initial CRAN submission.
