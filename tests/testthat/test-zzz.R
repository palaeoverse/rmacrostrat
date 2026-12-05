test_that("zzz works", {
  skip_if_offline(host = "macrostrat.org")

  vers <- api_version()
  expect_true(is(vers, "integer"))
  # this is to let us know if the main API version has changed
  expect_equal(vers, 2)

  res1 <- GET_macrostrat("columns", query = list(interval_name = "Permian"),
                         format = "json")
  expect_true(is(res1, "data.frame"))
  expect_true(nrow(res1) > 1)

  res2 <- GET_macrostrat("columns", query = list(interval_name = "Permian"),
                         format = "json", output = "list")
  expect_true(is(res2, "list"))
  expect_true(length(res2) > 1)

  res3 <- GET_macrostrat("columns", query = list(interval_name = "Permian"),
                        format = "csv")
  expect_true(is(res3, "data.frame"))
  expect_true(nrow(res3) > 1)
  expect_equal(ncol(res1), ncol(res3))
  expect_equal(nrow(res1), nrow(res3))

  res4 <- GET_macrostrat("columns", query = list(interval_name = "Permian"),
                         format = "geojson_bare")
  expect_true(is(res4, "data.frame"))
  expect_true(is(res4, "sf"))
  expect_true(nrow(res4) > 1)

  # errors and warnings
  expect_error(GET_macrostrat("get_columns"),
               class = "rmacrostrat_http_error", regexp = "HTTP 404")
  for (fmt in c("json", "csv", "geojson_bare")) {
    expect_error(GET_macrostrat("columns", query = list(int_id = "Permian"),
                                format = fmt),
                 class = "rmacrostrat_http_error",
                 regexp = "invalid input syntax for type integer")
  }
})

test_that("GET_macrostrat errors are informative", {
  # Connection failures
  expect_error(with_mocked_bindings(GET_macrostrat("columns"),
                                    nslookup = function(...) stop("offline"),
                                    .package = "rmacrostrat"),
               class = "rmacrostrat_connection_error")
  timeout_get <- function(...) stop("Timeout was reached")
  expect_error(with_mocked_bindings(GET_macrostrat("columns"),
                                    nslookup = function(...) "127.0.0.1",
                                    GET = timeout_get,
                                    .package = "rmacrostrat"),
               class = "rmacrostrat_connection_error",
               regexp = "Timeout was reached")
  # HTTP errors include the status and the API's own message
  expect_error(with_mock_response(500, '{"error":{"message":"invalid input"}}',
                                  GET_macrostrat("columns")),
               class = "rmacrostrat_http_error",
               regexp = "HTTP 500.*invalid input")
  # Database errors may only report a code
  expect_error(with_mock_response(500, '{"error":{"message":{"code":"42601"}}}',
                                  GET_macrostrat("columns")),
               class = "rmacrostrat_http_error", regexp = "code 42601")
  expect_error(with_mock_response(404, "", GET_macrostrat("columns")),
               class = "rmacrostrat_http_error", regexp = "HTTP 404")
  # Query errors reported with a successful status
  query_error <- '{"error":{"message":"Invalid query"}}'
  for (fmt in c("json", "geojson", "csv")) {
    expect_error(with_mock_response(200, query_error,
                                    GET_macrostrat("columns", format = fmt)),
                 class = "rmacrostrat_api_error", regexp = "Invalid query")
  }
  # Unreadable responses
  for (fmt in c("json", "geojson", "csv")) {
    expect_error(with_mock_response(200, "<html>Maintenance</html>",
                                    GET_macrostrat("columns", format = fmt)),
                 class = "rmacrostrat_response_error")
    expect_error(with_mock_response(200, "",
                                    GET_macrostrat("columns", format = fmt)),
                 class = "rmacrostrat_response_error")
  }
  # Unexpected response structure
  expect_error(with_mock_response(200, '{"success":{"v":2}}',
                                  GET_macrostrat("columns")),
               class = "rmacrostrat_response_error", regexp = "no data found")
  bad_geojson <- paste0('{"type":"FeatureCollection","features":[',
                        '{"type":"Feature","properties":{"id":1},',
                        '"geometry":{"type":"Point",',
                        '"coordinates":["a","b"]}}]}')
  expect_error(with_mock_response(200, bad_geojson,
                                  GET_macrostrat("columns",
                                                 format = "geojson")),
               class = "rmacrostrat_response_error", regexp = "invalid GeoJSON")
  expect_error(with_mock_response(503, "", api_version()),
               class = "rmacrostrat_http_error")
  # Valid responses are still returned
  dat <- with_mock_response(200, '{"success":{"v":2,"data":[{"a":1},{"a":2}]}}',
                            GET_macrostrat("columns"))
  expect_equal(nrow(dat), 2)
  expect_warning(with_mock_response(200, '{"success":{"v":2,"data":[]}}',
                                    GET_macrostrat("columns")),
                 "No results")
})

test_that("GET_macrostrat works around API bugs", {
  # Unrecognised filter values return HTTP 500 instead of no results
  enum_error <- paste0('{"error":{"message":{"code":"22P02",',
                       '"routine":"enum_in"}}}')
  expect_warning(dat <- with_mock_response(500, enum_error,
                                           GET_macrostrat("defs/econs")),
                 "did not recognise", fixed = TRUE)
  expect_length(dat, 0)
  enum_msg <- '{"error":{"message":"invalid input value for enum x: \\"y\\""}}'
  expect_warning(dat <- with_mock_response(500, enum_msg,
                                           GET_macrostrat("columns",
                                                          format = "geojson")),
                 "did not recognise", fixed = TRUE)
  expect_true(is(dat, "sf"))
  expect_equal(nrow(dat), 0)
  # Other server errors are not affected
  expect_error(with_mock_response(500, enum_error,
                                  GET_macrostrat("defs/econs", format = "csv")),
               class = "rmacrostrat_http_error")
  int_error <- '{"error":{"message":"invalid input syntax for type integer"}}'
  expect_error(with_mock_response(500, int_error, GET_macrostrat("columns")),
               class = "rmacrostrat_http_error")
  expect_error(with_mock_response(502, enum_error,
                                  GET_macrostrat("defs/econs")),
               class = "rmacrostrat_http_error")
  # GeoJSON coordinates returned as strings
  str_geojson <- paste0('{"type":"FeatureCollection","features":[',
                        '{"type":"Feature","properties":{"id":1},',
                        '"geometry":{"type":"Point",',
                        '"coordinates":["-83.7","3.5e1"]}}]}')
  dat <- with_mock_response(200, str_geojson,
                            GET_macrostrat("measurements", format = "geojson"))
  expect_true(is(dat, "sf"))
  expect_equal(unname(sf::st_coordinates(dat)[1, ]), c(-83.7, 35))
})

test_that("request_macrostrat retries temporary server errors", {
  ok <- '{"success":{"v":2,"data":[{"a":1}]}}'
  # Count requests and waits
  n_get <- 0
  waits <- list()
  with_requests <- function(statuses, code) {
    n_get <<- 0
    waits <<- list()
    with_mocked_bindings(code,
                         nslookup = function(...) "127.0.0.1",
                         GET = function(...) {
                           n_get <<- n_get + 1
                           status <- statuses[min(n_get, length(statuses))]
                           fake_response(status, if (status == 200) ok else "")
                         },
                         retry_wait = function(attempt, status) {
                           waits[[length(waits) + 1]] <<- c(attempt, status)
                         },
                         .package = "rmacrostrat")
  }
  # Succeeds after a temporary error
  dat <- with_requests(c(502, 200), GET_macrostrat("columns"))
  expect_equal(nrow(dat), 1)
  expect_equal(n_get, 2)
  expect_equal(waits, list(c(1, 502)))
  # Gives up after three attempts
  expect_error(with_requests(503, GET_macrostrat("columns")),
               class = "rmacrostrat_http_error", regexp = "HTTP 503")
  expect_equal(n_get, 3)
  expect_equal(waits, list(c(1, 503), c(2, 503)))
  # Other errors are not retried
  for (status in c(404, 500)) {
    expect_error(with_requests(status, GET_macrostrat("columns")),
                 class = "rmacrostrat_http_error")
    expect_equal(n_get, 1)
  }
  # Waits are reported
  expect_message(retry_wait(1, 504), "HTTP 504. Retrying in 1 second...",
                 fixed = TRUE)
})
