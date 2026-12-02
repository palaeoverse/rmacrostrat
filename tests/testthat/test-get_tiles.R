test_that("get_tiles works", {
  skip_if_offline(host = "tiles.macrostrat.org")
  invisible(capture.output(ex1 <- get_tiles()))
  expect_length(ex1, 2)
  expect_s3_class(ex1$units, "sf")
  expect_s3_class(ex1$lines, "sf")

  invisible(capture.output(ex2 <- get_tiles(zoom = 1, combined = FALSE)))
  expect_length(ex2, 4)
  expect_length(ex2[[1]], 2)
  expect_s3_class(ex2[[1]]$units, "sf")
  expect_s3_class(ex2[[1]]$lines, "sf")
})

test_that("get_tiles checks arguments", {
  expect_error(get_tiles(zoom = NULL), "zoom must be specified", fixed = TRUE)
  suppressMessages(expect_error(get_tiles(zoom = "small"), err$class,
                                fixed = TRUE))
  expect_error(get_tiles(zoom = -1), "zoom must be greater than or equal to 0",
               fixed = TRUE)
  suppressMessages(expect_error(get_tiles(x = "left"), err$class, fixed = TRUE))
  expect_error(get_tiles(x = -1), "x must be between 0 and 0", fixed = TRUE)
  suppressMessages(expect_error(get_tiles(y = "right"), err$class,
                                fixed = TRUE))
  suppressMessages(expect_error(get_tiles(combined = "yes"), err$class,
                                fixed = TRUE))
  expect_error(get_tiles(zoom = 2, x = 5), "x must be between 0 and 3",
               fixed = TRUE)
  expect_error(get_tiles(zoom = 2, y = 5), "y must be between 0 and 3",
               fixed = TRUE)
})

test_that("get_tiles errors are informative", {
  # Missing tiles
  expect_error(with_mock_response(404, "", capture.output(get_tiles())),
               class = "rmacrostrat_http_error", regexp = "Tile does not exist")
  # Server errors
  expect_error(with_mock_response(503, "", capture.output(get_tiles())),
               class = "rmacrostrat_http_error", regexp = "HTTP 503")
  # Unreadable tile data
  expect_error(with_mock_response(200, as.raw(1:10),
                                  capture.output(get_tiles())),
               class = "rmacrostrat_response_error",
               regexp = "invalid tile data")
})
