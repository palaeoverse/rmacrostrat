test_that("def_measurements works", {
  rmacrostrat_test_checks(fn = def_measurements,
                          check_args = list(measure_id = c(1, 2, 4),
                                            measurement_class = "geochemical"),
                          fail_args = list(# wrong argument
                                           measure_group = 70,
                                           # wrong type
                                           measure_id = "test"),
                          fail_msgs = c(err$unused, err$class),
                          warn_args = list(measurement_class = "test"),
                          col_no = 5, check_null = TRUE)
})

test_that("def_measurements works around measurement_class API bug", {
  defs <- paste0('{"success":{"v":2,"data":[',
                 '{"measure_id":1,"name":"a","type":"x","class":"geochemical",',
                 '"t_units":1},',
                 '{"measure_id":2,"name":"b","type":"y","class":"geophysics",',
                 '"t_units":1}]}}')
  # Classes are filtered locally if filtering by measurement_class fails
  # (502 is retried twice first)
  responses <- c(rep(list(fake_response(502, "")), 3),
                 list(fake_response(200, defs)))
  dat <- with_mock_responses(responses,
                             def_measurements(measurement_class = "geophysics"))
  expect_equal(dat$measure_id, 2)
  expect_warning(dat <- with_mock_responses(responses,
                                            def_measurements(measurement_class =
                                                               "test")),
                 "No results", fixed = TRUE)
  expect_length(dat, 0)
  # Any server error triggers the workaround
  dat <- with_mock_responses(list(fake_response(500, ""),
                                  fake_response(200, defs)),
                             def_measurements(measurement_class = "geophysics"))
  expect_equal(dat$measure_id, 2)
  # Errors are still raised if Macrostrat is unavailable
  expect_error(with_mock_response(503, "",
                                  def_measurements(measurement_class = "a")),
               class = "rmacrostrat_http_error", regexp = "HTTP 503")
  # Other errors are not affected
  expect_error(with_mock_response(404, "",
                                  def_measurements(measurement_class = "a")),
               class = "rmacrostrat_http_error", regexp = "HTTP 404")
  expect_error(with_mock_response(502, "", def_measurements()),
               class = "rmacrostrat_http_error", regexp = "HTTP 502")
})
