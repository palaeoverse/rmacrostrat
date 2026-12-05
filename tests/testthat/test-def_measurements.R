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

test_that("def_measurements filters measurement_class locally", {
  defs <- data.frame(measure_id = 1:2, name = c("a", "b"), type = c("x", "y"),
                     class = c("geochemical", "geophysical"), t_units = 1)
  query <- NULL
  fake_get <- function(endpoint, query, ...) {
    query <<- query
    defs
  }
  dat <- with_mocked_bindings(def_measurements(measurement_class =
                                                 "geophysical"),
                              GET_macrostrat = fake_get,
                              .package = "rmacrostrat")
  expect_equal(dat$measure_id, 2L)
  # measurement_class is not sent to the API, but other filters are
  expect_false("measurement_class" %in% names(query))
  with_mocked_bindings(def_measurements(measure_id = 1,
                                        measurement_class = "geochemical"),
                       GET_macrostrat = fake_get, .package = "rmacrostrat")
  expect_equal(query$measure_id, 1)
  expect_warning(dat <- with_mocked_bindings(
    def_measurements(measurement_class = "test"),
    GET_macrostrat = fake_get, .package = "rmacrostrat"
  ), "No results", fixed = TRUE)
  expect_length(dat, 0)
})
