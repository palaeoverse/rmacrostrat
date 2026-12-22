# fn: the name of the function to be tested
# col_no: the number of columns expected (when sf = FALSE)
# def_args: the default arguments to use for all tests
# check_args: sets of arguments to check, all of which should PASS
# fail_args: sets of arguments to check, all of which should FAIL
# fail_msgs: the expected error message (or part of it) for each of
#   fail_args, in the same order
# warn_args: sets of arguments to check, all of which should throw warnings
# check_sf: whether to check the function with both sf = FALSE and sf = TRUE
#   note that some endpoints return different numbers of columns depending on
#   the format, so you may need to run the checks separately using `def_args`
# check_null: whether to check the function with ONLY the default arguments
rmacrostrat_test_checks <- function(fn, col_no, def_args = list(),
                                    check_args = list(), fail_args = list(),
                                    fail_msgs = character(), warn_args = list(),
                                    check_sf = FALSE, check_null = FALSE) {
  skip_if_offline(host = "macrostrat.org")
  if (check_sf) {
    # check explicitly with sf
    def_args$sf <- TRUE
    generic_checks(fn, col_no + 1, def_args, check_args, fail_args, fail_msgs,
                   warn_args,
                   clss = c("data.frame", "sf"), check_null = check_null)
    # check explicitly without sf
    def_args$sf <- FALSE
    generic_checks(fn, col_no, def_args, check_args, fail_args, fail_msgs,
                   warn_args,
                   clss = "data.frame", not_clss = "sf",
                   check_null = check_null)
  } else {
    generic_checks(fn, col_no, def_args, check_args, fail_args, fail_msgs,
                   warn_args,
                   clss = "data.frame", check_null = check_null)
  }
}

generic_checks <- function(fn, col_no, args, check_args, fail_args, fail_msgs,
                           warn_args, clss = c(), not_clss = c(),
                           check_null = FALSE) {
  # check with default arguments (pass if sf is the only argument)
  if (check_null) {
    dat <- do.call(fn, args)
    for (cls in clss) {
      expect_true(is(dat, cls),
                  label = paste0("Whether the specified args (",
                                 paste0(names(args), " = ",
                                        args, collapse = "; "),
                                 ") returned a ", cls, " object"))
    }
    for (cls in not_clss) {
      expect_false(is(dat, cls),
                   label = paste0("Whether the specified args (",
                                  paste0(names(args), " = ",
                                         args, collapse = "; "),
                                  ") returned a ", cls, " object"))
    }
    expect_equal(ncol(dat), col_no,
                 label = paste0("Number of returned columns (", ncol(dat),
                                ") for args (",
                                paste0(names(args), " = ",
                                       args, collapse = "; "),
                                ")"))
    expect_true(nrow(dat) >= 1,
                label = paste0("Whether the specified args (",
                               paste0(names(args), " = ",
                                      args, collapse = "; "),
                               ") returned at least one row"))
  }
  # check individual passing arguments
  for (i in seq_along(check_args)) {
    full_args <- comb_lists(args, check_args, i)
    dat <- do.call(fn, full_args)
    for (cls in clss) {
      expect_true(is(dat, cls),
                  label = paste0("Whether the specified args (",
                                 paste0(names(full_args), " = ",
                                        full_args, collapse = "; "),
                                 ") returned a ", cls, " object"))
    }
    for (cls in not_clss) {
      expect_false(is(dat, cls),
                   label = paste0("Whether the specified args (",
                                  paste0(names(full_args), " = ",
                                         full_args, collapse = "; "),
                                  ") returned a ", cls, " object"))
    }
    expect_equal(ncol(dat), col_no,
                 label = paste0("Number of returned columns (", ncol(dat),
                                ") for args (",
                                paste0(names(full_args), " = ",
                                       full_args, collapse = "; "),
                                ")"))
    expect_true(nrow(dat) >= 1,
                label = paste0("Whether the specified args (",
                               paste0(names(full_args), " = ",
                                      full_args, collapse = "; "),
                               ") returned at least one row"))
  }
  # check individual failing arguments, each with its expected error message
  expect_length(fail_msgs, length(fail_args))
  for (i in seq_along(fail_args)) {
    full_args <- comb_lists(args, fail_args, i)
    suppressMessages(expect_error(
      do.call(fn, full_args),
      regexp = fail_msgs[i], fixed = TRUE,
      label = paste0("Using the specified args (",
                     paste0(names(full_args), " = ",
                            full_args, collapse = "; "), ")")
    ))
  }
  for (i in seq_along(warn_args)) {
    full_args <- comb_lists(args, warn_args, i)
    expect_warning(do.call(fn, full_args),
                   label = paste0(
                     "Using the specified args (",
                     paste0(names(full_args), " = ",
                            full_args, collapse = "; "),
                     ")"
                   ))
  }
}

comb_lists <- function(lst1, lst2, i) {
  if (is.list(lst2[[i]])) {
    return(c(lst1, lst2[[i]]))
  } else {
    return(c(lst1, lst2[i]))
  }
}

# Build a fake httr response for offline tests
fake_response <- function(status, body, url = "https://macrostrat.org/api") {
  structure(list(url = url, status_code = as.integer(status),
                 headers = list(`content-type` = "application/json"),
                 content = if (is.raw(body)) body else charToRaw(body)),
            class = "response")
}

# Evaluate code with every Macrostrat request returning a fake response
with_mock_response <- function(status, body, code) {
  with_mocked_bindings(code,
                       nslookup = function(...) "127.0.0.1",
                       RETRY = function(...) fake_response(status, body),
                       .package = "rmacrostrat")
}

# Evaluate code with Macrostrat requests returning fake responses in turn
with_mock_responses <- function(responses, code) {
  i <- 0
  with_mocked_bindings(code,
                       nslookup = function(...) "127.0.0.1",
                       RETRY = function(...) {
                         i <<- i + 1
                         responses[[i]]
                       },
                       .package = "rmacrostrat")
}

# Evaluate code with each request made by httr::RETRY() returning a fake
# response with the next of `statuses` (NA for a connection failure), without
# waiting between attempts. Returns the result (or error), the number of
# requests made, and the timeout used.
with_mock_retries <- function(statuses, code,
                              body = '{"success":{"v":2,"data":[{"a":1}]}}') {
  requests <- 0
  timeout_ms <- NULL
  value <- tryCatch(
    with_mocked_bindings(
      with_mocked_bindings(
        code,
        request_perform = function(req, handle, refresh = TRUE) {
          requests <<- requests + 1
          timeout_ms <<- req$options$timeout_ms
          status <- statuses[min(requests, length(statuses))]
          if (is.na(status)) stop("Couldn't connect to server")
          fake_response(status, if (status == 200) body else "")
        },
        backoff_full_jitter = function(...) NULL,
        .package = "httr"
      ),
      nslookup = function(...) "127.0.0.1",
      .package = "rmacrostrat"
    ),
    error = function(e) e
  )
  list(value = value, requests = requests, timeout_ms = timeout_ms)
}

# Common argument-validation error messages, for fail_msgs
err <- list(
  unused = "unused argument",
  class = "Invalid class of argument(s).",
  lat_lng = "`lat` and `lng` must both be specified",
  lat_range = "`lat` should be less than 90 and more than -90.",
  lng_range = "`lng` should be less than 180 and more than -180.",
  lat_needed = "`lat` required if `lng` specified.",
  lng_needed = "`lng` required if `lat` specified.",
  age_both = "`age_top` and `age_bottom` must both be specified",
  age_order = "`age_top` must be younger/less than `age_bottom`.",
  page = "`last_id` must be specified when using `page_size`.",
  column_status = "`column_status` must be one of",
  geom_age = "`geom_age` must be one of"
)
