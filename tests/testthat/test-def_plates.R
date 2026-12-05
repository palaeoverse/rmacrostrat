test_that("def_plates works", {
  rmacrostrat_test_checks(fn = def_plates,
                          check_args = list(plate_id = 604),
                          fail_args = list(# wrong argument
                                           plate_group = 70,
                                           # wrong type
                                           plate_id = "test"),
                          fail_msgs = c(err$unused, err$class),
                          warn_args = list(plate_id = -604),
                          col_no = 2, check_null = TRUE)
})

test_that("def_plates works around plate_id API bug", {
  plates <- paste0('{"success":{"v":2,"data":[{"plate_id":101,"name":"A"},',
                   '{"plate_id":604,"name":"B"},{"plate_id":701,"name":"C"}]}}')
  plate_error <- '{"error":{"message":{"code":"42601"}}}'
  # Plates are filtered locally if filtering by plate_id fails
  responses <- list(fake_response(500, plate_error), fake_response(200, plates))
  dat <- with_mock_responses(responses, def_plates(plate_id = c(604, 701)))
  expect_equal(dat, data.frame(plate_id = c(604L, 701L), name = c("B", "C")))
  expect_warning(dat <- with_mock_responses(responses,
                                            def_plates(plate_id = -604)),
                 "No results", fixed = TRUE)
  expect_length(dat, 0)
  # Any server error triggers the workaround
  # (502 is retried twice first)
  dat <- with_mock_responses(c(rep(list(fake_response(502, "")), 3),
                               list(fake_response(200, plates))),
                             def_plates(plate_id = 604))
  expect_equal(dat$name, "B")
  # Errors are still raised if Macrostrat is unavailable
  expect_error(with_mock_response(503, "", def_plates(plate_id = 604)),
               class = "rmacrostrat_http_error", regexp = "HTTP 503")
  # Other errors are not affected
  expect_error(with_mock_response(404, "", def_plates(plate_id = 604)),
               class = "rmacrostrat_http_error", regexp = "HTTP 404")
  expect_error(with_mock_response(500, plate_error, def_plates()),
               class = "rmacrostrat_http_error", regexp = "HTTP 500")
})
