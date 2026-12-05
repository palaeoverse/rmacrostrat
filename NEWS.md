# rmacrostrat (development version)

* Added get_tiles to retrieve vectorized map tile data from the [Macrostrat tile server](https://tiles.macrostrat.org/)
* More informative errors when Macrostrat is unreachable, times out, returns an HTTP error, or returns a response that cannot be read. Errors include the HTTP status and any message from the Macrostrat API, and have classes (e.g. `rmacrostrat_http_error`) inheriting from `rmacrostrat_error`
* Temporary workarounds for Macrostrat API bugs: `def_plates(plate_id = )` filters results locally when the API fails, `def_measurements()` always filters by `measurement_class` locally, `get_measurements(sf = TRUE)` handles coordinates returned as strings, and unrecognised values for some filters (e.g. `econ_type` in `def_econs()`) return no results with a warning instead of an error
* Requests are retried up to twice, after a short random wait, when Macrostrat returns HTTP 502, 503, or 504 (e.g. during a brief outage) or cannot be reached. Each attempt times out after 60 seconds

# rmacrostrat 1.0.0

* Accepted peer-reviewed version
* Updated citation file
* Minor changes to stratigraphic column vignette

# rmacrostrat 0.0.2

* Minor changes to geological completeness vignette
* Minor changes to docs (get_eodp)

# rmacrostrat 0.0.1

* Initial CRAN submission.
