# rmacrostrat (development version)

* Added get_tiles to retrieve vectorized map tile data from the [Macrostrat tile server](https://tiles.macrostrat.org/)
* Examples that query the Macrostrat API now only run in interactive sessions (`@examplesIf interactive()`), so CRAN checks no longer fail when the API is unavailable or has changed
* rmacrostrat now requires data.table >= 1.16.0
* Removed the `exp` argument from `def_drilling_sites()`, because the Macrostrat API no longer supports it
* More informative errors when Macrostrat is unreachable, times out, returns an HTTP error, or returns a response that cannot be read. Errors include the HTTP status and any message from the Macrostrat API, and have classes (e.g. `rmacrostrat_http_error`) inheriting from `rmacrostrat_error`
* Temporary workarounds for Macrostrat API bugs: `def_plates(plate_id = )` and `def_measurements(measurement_class = )` filter results locally when the API fails, `get_measurements(sf = TRUE)` handles coordinates returned as strings, and unrecognised values for some filters (e.g. `econ_type` in `def_econs()`) return no results with a warning instead of an error
* New arguments for Macrostrat API parameters that were not yet supported (each checked to change the API's results): `column_id` in `def_drilling_sites()`; `timescale_id` in `def_intervals()`; `strat_concept_like`, `last_id`, and `page_size` in `def_strat_name_concepts()`; `strat_name_exact`, `last_id`, and `page_size` in `def_strat_names()`; `structure_like` in `def_structures()`; `strat_name_concept_id` and `column_status` in `get_columns()`, `get_sections()`, and `get_units()`; `column_group_id` and `lithology_group` in `get_columns()`; `column_type` in `get_sections()` and `get_units()`; `show_position`, `summarize_measures`, and `geom_age` in `get_units()`; `strat_name_concept_id` in `get_fossils()`; and `certainty` and `comments` in `get_map_points()`
* `def_grain_sizes(grain_classification = )` now filters results (it was sent to the API under a name the API ignores), and `def_columns(status = )` now uses the API's current parameter name
* The `sf` argument is no longer sent to the Macrostrat API as a query parameter (the API ignored it, and now warns about unknown parameters)
* Requests are retried up to four times, after a short random wait that grows with each retry, when Macrostrat returns HTTP 502, 503, or 504 (e.g. during a brief outage) or cannot be reached. Each attempt times out after 60 seconds

# rmacrostrat 1.0.0

* Accepted peer-reviewed version
* Updated citation file
* Minor changes to stratigraphic column vignette

# rmacrostrat 0.0.2

* Minor changes to geological completeness vignette
* Minor changes to docs (get_eodp)

# rmacrostrat 0.0.1

* Initial CRAN submission.
