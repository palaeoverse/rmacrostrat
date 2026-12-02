test_that("get_paleogeography works", {
  rmacrostrat_test_checks(fn = get_paleogeography,
                          check_args = list(age = 250,
                                            interval_name = "Campanian"),
                          fail_args = list(# wrong argument
                                           interval_age = 50,
                                           # wrong type
                                           age = "test",
                                           list()),
                          fail_msgs = c(err$unused, err$class,
                                        "`age` or `interval_name` must be"),
                          col_no = 2)
})
