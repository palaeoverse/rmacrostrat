test_that("utils works", {
  expect_true(check_arguments(x = list(a = 1, b = "test", c = list(y = 0)),
                              ref = list(a = "integer", b = "character",
                                         c = "list")))

  wrong_class <- list(a = "character", b = "character", c = "list")
  suppressMessages(expect_error(
    check_arguments(x = list(a = 1, b = "test", c = list(y = 0)),
                    ref = wrong_class),
    err$class, fixed = TRUE
  ))

  wrong_names <- list(a = "integer", b = "character", c = "list")
  expect_error(
    check_arguments(x = list(x = 1, b = "test", c = list(y = 0)),
                    ref = wrong_names),
    "The following are not valid argument(s): x", fixed = TRUE
  )

  expect_length(filter_args(list(a = NULL, b = 1, c = NULL)), 1)

  expect_true(check_values(NULL, "x", c("a", "b")))
  expect_true(check_values(c("a", "b"), "x", c("a", "b")))
  expect_error(check_values(c("a", "z"), "x", c("a", "b")),
               "`x` must be one of: \"a\", \"b\".", fixed = TRUE)
})
