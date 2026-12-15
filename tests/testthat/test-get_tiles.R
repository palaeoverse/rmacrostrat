test_that("get_tiles works", {
  skip_if_offline(host = "tiles.macrostrat.org")
  invisible(capture.output(ex1 <- get_tiles()))
  expect_length(ex1, 2)
  expect_s3_class(ex1$units, "sf")
  expect_s3_class(ex1$lines, "sf")
  expect_true(all(c("lith_class1", "lith_type1") %in% names(ex1$units)))
  expect_true("oriented" %in% names(ex1$lines))

  invisible(capture.output(ex2 <- get_tiles(zoom = 1, combined = FALSE)))
  expect_length(ex2, 4)
  expect_length(ex2[[1]], 2)
  expect_s3_class(ex2[[1]]$units, "sf")
  expect_s3_class(ex2[[1]]$lines, "sf")

  invisible(capture.output(ex3 <- get_tiles(zoom = 2, x = 0:1, y = 1)))
  expect_setequal(unique(ex3$units$tile), c("0/1", "1/1"))

  # tile with data and empty tile
  expect_no_warning(
    invisible(capture.output(ex4 <- get_tiles(zoom = 6, x = 3:4, y = 27)))
  )
  expect_equal(unique(ex4$units$tile), "3/27")
  expect_equal(unique(ex4$lines$tile), "3/27")

  # only empty tiles
  expect_warning(
    invisible(capture.output(ex5 <- get_tiles(zoom = 6, x = 2, y = 28))),
    "No lines or units"
  )
  expect_s3_class(ex5$lines, "sf")
  expect_s3_class(ex5$units, "sf")
  expect_equal(nrow(ex5$lines), 0)
  expect_equal(nrow(ex5$units), 0)

  # layer missing from all tiles
  units_only <- list("0/0" = list(units = ex2[[1]]$units[1:2, ]))
  expect_warning(ex6 <- combine_tiles(units_only), "No lines found")
  expect_equal(nrow(ex6$units), 2)
  expect_equal(nrow(ex6$lines), 0)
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
  expect_error(get_tiles(zoom = 2, x = c(0, 5)), "x must be between 0 and 3",
               fixed = TRUE)
  expect_error(get_tiles(zoom = 2, y = c(-1, 0)), "y must be between 0 and 3",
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

test_that("get_tiles retries temporary server errors", {
  # Succeeds after a temporary error
  res <- with_mock_retries(c(502, 200),
                           capture.output(get_tiles(combined = FALSE)),
                           body = "")
  expect_false(inherits(res$value, "error"))
  expect_equal(res$requests, 2)
  expect_equal(res$timeout_ms, 60000)
  # Gives up after three attempts
  res <- with_mock_retries(503, capture.output(get_tiles()))
  expect_s3_class(res$value, "rmacrostrat_http_error")
  expect_equal(res$requests, 3)
  # Missing tiles are not retried
  res <- with_mock_retries(404, capture.output(get_tiles()))
  expect_match(conditionMessage(res$value), "Tile does not exist")
  expect_equal(res$requests, 1)
})
