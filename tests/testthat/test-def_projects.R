test_that("def_projects works", {
  rmacrostrat_test_checks(fn = def_projects,
                          check_args = list(project_id = 4),
                          fail_args = list(# wrong argument
                                           project_group = 70,
                                           # wrong type
                                           project_id = "test"),
                          fail_msgs = c(err$unused, err$class),
                          warn_args = list(project_id = -604),
                          col_no = 12, check_null = TRUE)
})
