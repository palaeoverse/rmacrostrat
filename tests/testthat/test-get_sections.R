test_that("get_sections works", {
  rmacrostrat_test_checks(fn = get_sections,
                          check_args = list(section_id = 1,
                                            column_id = 10,
                                            age = 73,
                                            list(lat = 45, lng = -100),
                                            list(age_top = 70,
                                                 age_bottom = 75),
                                            lithology = "sandstone",
                                            environ_type = "siliciclastic",
                                            strat_name_concept_id = 8598,
                                            list(column_id = 10,
                                                 column_type = "column",
                                                 column_status = "active")),
                          fail_args = list(lat = 43, # needs lng
                                           lng = 43, # needs lat
                                           age_top = 50, # needs age_bottom
                                           # invalid longitude value
                                           list(lat = 43, lng = -300),
                                           # invalid latitude value
                                           list(lat = 110, lng = -100),
                                           # age_top must be less
                                           list(age_top = 100, age_bottom = 50),
                                           # wrong argument
                                           lithology_set = "sedimentary",
                                           # wrong type
                                           section_id = "test",
                                           # invalid value
                                           column_status = "test"),
                          fail_msgs = c(err$lng_needed, err$lat_needed,
                                        err$age_both, err$lng_range,
                                        err$lat_range, err$age_order,
                                        err$unused, err$class,
                                        err$column_status),
                          warn_args = list(section_id = -50),
                          col_no = 12)
})

test_that("get_sections filters by column group", {
  skip_if_offline(host = "macrostrat.org")
  dat <- get_sections(column_group_id = 17)
  expect_true(nrow(dat) > 0)
  expect_true(all(dat$col_id %in% def_columns(column_group_id = 17)$col_id))
})
