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
  # JSON can include nested columns (e.g. refs_expanded) that CSV omits
  expect_true(all(names(res3) %in% names(res1)))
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
                                    RETRY = timeout_get,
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
  # Succeeds after a temporary error
  res <- with_mock_retries(c(502, 200), GET_macrostrat("columns"))
  expect_equal(nrow(res$value), 1)
  expect_equal(res$requests, 2)
  expect_equal(res$timeout_ms, 60000)
  res <- with_mock_retries(c(rep(502, 4), 200), GET_macrostrat("columns"))
  expect_equal(nrow(res$value), 1)
  expect_equal(res$requests, 5)
  # Gives up after five attempts
  for (status in 502:504) {
    res <- with_mock_retries(status, GET_macrostrat("columns"))
    expect_s3_class(res$value, "rmacrostrat_http_error")
    expect_match(conditionMessage(res$value), paste("HTTP", status))
    expect_equal(res$requests, 5)
  }
  # Connection failures are also retried
  res <- with_mock_retries(NA, GET_macrostrat("columns"))
  expect_s3_class(res$value, "rmacrostrat_connection_error")
  expect_equal(res$requests, 5)
  # Other errors and successful requests are not retried
  for (status in c(404, 500)) {
    res <- with_mock_retries(status, GET_macrostrat("columns"))
    expect_s3_class(res$value, "rmacrostrat_http_error")
    expect_equal(res$requests, 1)
  }
  res <- with_mock_retries(200, GET_macrostrat("columns"))
  expect_equal(res$requests, 1)
})

test_that("the sf argument is not sent to Macrostrat", {
  urls <- character()
  with_mocked_bindings(
    with_mocked_bindings(
      suppressWarnings(get_columns(column_id = 1, sf = TRUE)),
      request_perform = function(req, handle, refresh = TRUE) {
        urls <<- c(urls, req$url)
        fake_response(200, '{"type":"FeatureCollection","features":[]}')
      },
      .package = "httr"
    ),
    nslookup = function(...) "127.0.0.1",
    .package = "rmacrostrat"
  )
  expect_length(urls, 1)
  expect_match(urls, "format=geojson_bare", fixed = TRUE)
  expect_no_match(urls, "sf=", fixed = TRUE)
})
