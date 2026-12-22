test_that("get_columns works", {
  rmacrostrat_test_checks(fn = get_columns,
                          check_args = list(interval_name = "Permian",
                                            strat_name = "mancos",
                                            list(lat = 43, lng = -89),
                                            list(age_top = 100,
                                                 age_bottom = 150),
                                            strat_name_concept_id = 8598,
                                            list(project_id = 1,
                                                 column_status = "obsolete"),
                                            column_group_id = 17,
                                            list(project_id = 1,
                                                 lithology_group =
                                                   "sandstones")),
                          fail_args = list(lat = 43, # needs lng
                                           age_top = 50, # needs age_bottom
                                           # invalid longitude value
                                           list(lat = 43, lng = -300),
                                           # invalid latitude value
                                           list(lat = -100, lng = -89),
                                           # age_top must be less
                                           list(age_top = 100, age_bottom = 50),
                                           # wrong argument
                                           lithology_set = "sedimentary",
                                           # wrong type
                                           column_id = "test",
                                           # invalid value
                                           column_status = "test"),
                          fail_msgs = c(err$lat_lng, err$age_both,
                                        err$lng_range, err$lat_range,
                                        err$age_order, err$unused, err$class,
                                        err$column_status),
                          warn_args = list(lithology_class = "sedigneous"),
                          col_no = 27, check_sf = TRUE)
})

test_that("get_columns filters by column group", {
  skip_if_offline(host = "macrostrat.org")
  dat <- get_columns(column_group_id = 17)
  expect_true(all(dat$col_group_id == 17))
})
