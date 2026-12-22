test_that("def_grain_sizes works", {
  rmacrostrat_test_checks(fn = def_grain_sizes,
                          check_args = list(grain_group = "Gravel",
                                            grain_classification = "Wentworth"),
                          fail_args = list(# wrong argument
                                           grain_system = "Gravel",
                                           # wrong type
                                           grain_group = 1),
                          fail_msgs = c(err$unused, err$class),
                          warn_args = list(grain_group = "test"),
                          col_no = 8, check_null = TRUE)
  # grain_classification filters the results
  expect_lt(nrow(def_grain_sizes(grain_classification = "Wentworth")),
            nrow(def_grain_sizes()))
})
