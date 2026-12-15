test_that("def_strat_names works", {
  rmacrostrat_test_checks(fn = def_strat_names,
                          check_args = list(strat_name = "Hell Creek",
                                            strat_name_exact = "Hell Creek",
                                            list(last_id = 0, page_size = 5),
                                            list(interval_name = "Campanian",
                                                 rank = "Fm")),
                          fail_args = list(# wrong argument
                                           strat_group = 70,
                                           # wrong type
                                           strat_name = 1,
                                           # wrong rule
                                           rule = "test",
                                           # page_size needs last_id
                                           page_size = 5),
                          fail_msgs = c(err$unused, err$class,
                                        "`rule` can only be 'all' or 'down'.",
                                        err$page),
                          warn_args = list(strat_name = "test",
                                           # no exact match
                                           strat_name_exact = "Hell",
                                           # warning when using rule incorrectly
                                           rule = "all"),
                          col_no = 24, check_null = TRUE)
  expect_equal(nrow(def_strat_names(last_id = 0, page_size = 5)), 5)
})
