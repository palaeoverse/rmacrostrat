test_that("def_strat_name_concepts works", {
  rmacrostrat_test_checks(fn = def_strat_name_concepts,
                          check_args = list(strat_concept_name = "Dakota",
                                            strat_concept_id = 8212,
                                            strat_concept_like = "Manc",
                                            list(last_id = 0, page_size = 5)),
                          fail_args = list(# wrong argument
                                           strat_concept_group = 70,
                                           # wrong type
                                           strat_concept_id = "test",
                                           # page_size needs last_id
                                           page_size = 5),
                          fail_msgs = c(err$unused, err$class, err$page),
                          warn_args = list(strat_concept_id = -604),
                          col_no = 12, check_null = TRUE)
  expect_equal(nrow(def_strat_name_concepts(last_id = 0, page_size = 5)), 5)
})
