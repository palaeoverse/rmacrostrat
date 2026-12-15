test_that("get_map_points works", {
  rmacrostrat_test_checks(fn = get_map_points,
                          check_args = list(point_id = 1,
                                            list(min_lng = -80, min_lat = 40,
                                                 max_lng = -70, max_lat = 50),
                                            list(source_id = 34,
                                                 comments = "vertical")),
                          fail_args = list(min_lat = 43, # needs other args
                                           # invalid lat/lng values
                                           list(min_lng = -80, min_lat = -200,
                                                max_lng = -70, max_lat = 50),
                                           list(min_lng = -80, min_lat = 40,
                                                max_lng = -70, max_lat = 300),
                                           list(min_lng = -200, min_lat = 40,
                                                max_lng = -70, max_lat = 50),
                                           list(min_lng = -80, min_lat = 40,
                                                max_lng = 200, max_lat = 50),
                                           list(min_lng = -80, min_lat = 40,
                                                max_lng = -70, max_lat = 30),
                                           list(min_lng = -80, min_lat = 40,
                                                max_lng = -90, max_lat = 50),
                                           # wrong argument
                                           lithology_set = "sedimentary",
                                           # wrong type
                                           point_id = "test"),
                          fail_msgs = c("`min_lng`, `max_lng`, `min_lat` and",
                                        "`min_lat` should be more than -90.",
                                        "`max_lat` should be less than 90.",
                                        "`min_lng` should be more than -180.",
                                        "`max_lng` should be less than 180.",
                                        "should be less than `max_lat`.",
                                        "should be less than `max_lng`.",
                                        err$unused, err$class),
                          warn_args = list(point_id = -1,
                                           list(source_id = 34,
                                                certainty = "zzzz")),
                          col_no = 9)
  expect_true(is.data.frame(get_map_points(point_id = 1, sf = FALSE)))
  expect_false(any(class(get_map_points(point_id = 1, sf = FALSE)) == "sf"))
})
