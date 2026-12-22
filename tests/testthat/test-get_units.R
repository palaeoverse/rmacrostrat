test_that("get_units works", {
  rmacrostrat_test_checks(fn = get_units,
                          def_args = list(sf = TRUE),
                          check_args = list(strat_name = "Hell Creek",
                                            list(lng = -110.9, lat = 48.4),
                                            strat_name_concept_id = 8598,
                                            list(column_id = 17,
                                                 column_type = "column",
                                                 column_status = "active")),
                          fail_args = list(lat = 43, # needs lng
                                           lng = -110.9, #needs lat
                                           age_top = 50, # needs age_bottom
                                           # invalid longitude value
                                           list(lat = 43, lng = -300),
                                           # invalid latitude value
                                           list(lat = -100, lng = 48.4),
                                           # age_top must be less
                                           list(age_top = 100, age_bottom = 50),
                                           # wrong argument
                                           lithology_set = "sedimentary",
                                           # wrong type
                                           column_id = "test",
                                           # invalid values
                                           column_status = "test",
                                           geom_age = "test"),
                          fail_msgs = c(err$lng_needed, err$lat_needed,
                                        err$age_both, err$lng_range,
                                        err$lat_range, err$age_order,
                                        err$unused, err$class,
                                        err$column_status, err$geom_age),
                          warn_args = list(column_id = -10),
                          col_no = 42)
  rmacrostrat_test_checks(fn = get_units,
                          def_args = list(sf = FALSE),
                          check_args = list(strat_name = "Hell Creek",
                                            list(lng = -110.9, lat = 48.4),
                                            strat_name_concept_id = 8598,
                                            list(column_id = 17,
                                                 column_type = "column",
                                                 column_status = "active")),
                          fail_args = list(lat = 43, # needs lng
                                           lng = -110.9, #needs lat
                                           age_top = 50, # needs age_bottom
                                           # invalid longitude value
                                           list(lat = 43, lng = -300),
                                           # invalid latitude value
                                           list(lat = -100, lng = 48.4),
                                           # age_top must be less
                                           list(age_top = 100, age_bottom = 50),
                                           # wrong argument
                                           lithology_set = "sedimentary",
                                           # wrong type
                                           column_id = "test",
                                           # invalid values
                                           column_status = "test",
                                           geom_age = "test"),
                          fail_msgs = c(err$lng_needed, err$lat_needed,
                                        err$age_both, err$lng_range,
                                        err$lat_range, err$age_order,
                                        err$unused, err$class,
                                        err$column_status, err$geom_age),
                          warn_args = list(column_id = -10),
                          col_no = 43)
})

test_that("get_units optional outputs work", {
  skip_if_offline(host = "macrostrat.org")
  dat <- get_units(column_id = 351, show_position = TRUE,
                   summarize_measures = TRUE)
  expect_true(all(c("t_pos", "b_pos") %in% names(dat)))
  measures <- do.call(rbind, dat$measure[lengths(dat$measure) > 0])
  expect_true(all(c("measure_id", "mean", "stddev", "n") %in% names(measures)))
  # Paleocoordinates differ from modern coordinates
  modern <- get_units(column_id = 17, sf = TRUE)
  top <- get_units(column_id = 17, sf = TRUE, geom_age = "top")
  expect_false(isTRUE(all.equal(sf::st_coordinates(modern),
                                sf::st_coordinates(top))))
  expect_warning(get_units(column_id = 17, geom_age = "top"),
                 "only used when `sf = TRUE`", fixed = TRUE)
})

test_that("get_units filters by column group", {
  skip_if_offline(host = "macrostrat.org")
  dat <- get_units(column_group_id = 17)
  expect_true(nrow(dat) > 0)
  expect_true(all(dat$col_id %in% def_columns(column_group_id = 17)$col_id))
})
