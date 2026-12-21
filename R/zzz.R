#' API root (base URL)
#' @keywords internal
root <- function() "https://macrostrat.org/"

#' Signal an rmacrostrat error (internal)
#'
#' Raises an error with class \code{c(class, "rmacrostrat_error")}, so callers
#' and tests can check for specific failures.
#'
#' @param message \code{character}. The error message.
#' @param class \code{character}. The error subclass. One of
#'   "rmacrostrat_connection_error" (Macrostrat could not be reached),
#'   "rmacrostrat_http_error" (Macrostrat returned an HTTP error status),
#'   "rmacrostrat_api_error" (Macrostrat reported an error with the query), or
#'   "rmacrostrat_response_error" (the response could not be read).
#' @param ... Additional fields to store in the condition (e.g. \code{status}).
#' @keywords internal
macrostrat_error <- function(message, class, ...) {
  stop(structure(
    class = c(class, "rmacrostrat_error", "error", "condition"),
    list(message = message, call = NULL, ...)
  ))
}

#' Send a GET request to Macrostrat (internal)
#'
#' A wrapper around [httr::GET()] that applies a timeout and turns connection
#' failures into informative errors.
#'
#' @param ... Arguments passed to [httr::GET()].
#' @return An \code{httr} response object.
#' @importFrom httr GET timeout
#' @keywords internal
request_macrostrat <- function(...) {
  tryCatch(
    GET(..., timeout(300)),
    error = function(e) {
      macrostrat_error(
        paste0("Could not connect to Macrostrat (", conditionMessage(e),
               "). Macrostrat may be unavailable or you may have no internet ",
               "connection."),
        "rmacrostrat_connection_error"
      )
    }
  )
}

#' Extract an error message from a Macrostrat API response (internal)
#'
#' @param lst \code{list}. A parsed JSON response.
#' @return A \code{character} error message, or \code{NULL} if the response
#'   does not contain an error.
#' @keywords internal
api_error_message <- function(lst) {
  if (!is.list(lst) || !"error" %in% names(lst)) return(NULL)
  msg <- lst$error$message
  if (is.character(msg)) return(paste(msg, collapse = " "))
  if (is.list(msg) && is.character(msg$message)) return(msg$message)
  # Database errors may only report an error code
  if (is.list(msg) && !is.null(msg$code)) {
    return(paste0("database error (code ", msg$code, ")"))
  }
  "unknown error"
}

#' Check a Macrostrat response for HTTP errors (internal)
#'
#' @param res An \code{httr} response object.
#' @return \code{res} (invisibly) if the request was successful; otherwise an
#'   error of class "rmacrostrat_http_error".
#' @importFrom httr content http_error status_code
#' @importFrom jsonlite fromJSON
#' @keywords internal
check_response <- function(res) {
  if (!http_error(res)) return(invisible(res))
  status <- status_code(res)
  # Use the API's own error message, if there is one
  api_msg <- tryCatch(
    api_error_message(fromJSON(content(res, as = "text", encoding = "UTF-8"))),
    error = function(e) NULL
  )
  detail <- if (is.null(api_msg)) "" else
    paste0(" Error message from the Macrostrat API: ", api_msg)
  if (status == 404) {
    msg <- "Content not found (HTTP 404). Check your request."
  } else if (status >= 500) {
    msg <- paste0("Macrostrat returned a server error (HTTP ", status, "). ",
                  "This may be a temporary problem with Macrostrat or an ",
                  "invalid value in your request.")
  } else {
    msg <- paste0("Macrostrat could not process the request (HTTP ", status,
                  "). Check your request.")
  }
  macrostrat_error(paste0(msg, detail), "rmacrostrat_http_error",
                   status = status)
}

#' Signal an unreadable Macrostrat response (internal)
#'
#' @param problem \code{character}. A description of the problem.
#' @keywords internal
unexpected_response <- function(problem) {
  macrostrat_error(
    paste0("Macrostrat returned an unexpected response (", problem, "). ",
           "Macrostrat may be unavailable or the API may have changed."),
    "rmacrostrat_response_error"
  )
}

#' Get API version
#' @importFrom httr content
#' @keywords internal
api_version <- function() {
  res <- request_macrostrat(url = root(), path = "api")
  check_response(res)
  cont <- content(res, as = "text", encoding = "UTF-8")
  lst <- tryCatch(fromJSON(cont), error = function(e) {
    unexpected_response("not valid JSON")
  })
  ver <- lst$success$v
  if (is.null(ver)) unexpected_response("no API version found")
  return(ver)
}

#' Fetch data from Macrostrat
#'
#' This function fetches data from [Macrostrat](https://macrostrat.org) via the
#' Application Programming Interface (API). This is the core function for
#' handling user requests.
#'
#' @param endpoint \code{character}. The API endpoint to retrieve data from
#'   Macrostrat.
#' @param query \code{character}. The API query to retrieve data from
#'   Macrostrat.
#' @param format \code{character}. The format that data should be downloaded in.
#'   Either: "csv", "json" (the default), or "geojson".
#' @param output \code{character}. If \code{format} is "json", what format
#'   should the output be in? Valid options are "list" (the default) or "df"
#'   (data.frame). If "df" is chosen, all metadata will be lost.
#'
#' @return A \code{data.frame} (if \code{format} is "csv" or "json" and \code{output} is "df"), a \code{list} (if \code{format} is "json" and \code{output} is "list"), or
#'   \code{sf} object (if \code{format} is "geojson"). Errors are raised with
#'   class "rmacrostrat_error" and a subclass describing the problem (see
#'   [macrostrat_error()]).
#' @importFrom jsonlite fromJSON
#' @importFrom httr content parse_url
#' @importFrom curl nslookup
#' @importFrom geojsonsf geojson_sf
#' @importFrom sf st_sf
#' @importFrom utils read.csv
#' @keywords internal
GET_macrostrat <- function(endpoint, query = list(), format = "json",
                           output = "df") {
  # Remove NULL arguments
  query_clean <- filter_args(query)
  # Is Macrostrat and the user online?
  tryCatch(
    {
      nslookup(parse_url(root())$hostname)
    },
    error = function(e) {
      macrostrat_error(
        "Macrostrat is unavailable or you have no internet connection.",
        "rmacrostrat_connection_error"
      )
    }
  )
  if (format == "geojson") format <- "geojson_bare"
  # Update query
  full_query <- c(query_clean, format = format)
  full_query$response <- "long"
  # Switch vectors to comma-separated strings and booleans to strings
  full_query <- lapply(full_query, function(x) {
    if (length(x) > 1) {
      return(paste0(x, collapse = ","))
    } else if (is.logical(x)) {
      return(tolower(x))
    }
    return(x)
  })
  # Build path route
  path <- paste0("api/v2/", endpoint)
  # Fetch data
  res <- request_macrostrat(url = root(), path = path, query = full_query)
  # Check for error
  check_response(res)
  # Extract content
  cont <- content(res, as = "text", encoding = "UTF-8")
  if (is.na(cont) || !nzchar(trimws(cont))) {
    unexpected_response("empty response")
  }
  if (format == "csv") {
    suppressWarnings(dat <- read.csv(text = cont))
    # JSON or HTML bodies are not valid CSV
    if (ncol(dat) == 1 || grepl("^\\s*[{<]", cont)) {
      # The API may report query errors as JSON instead of CSV
      api_msg <- tryCatch(api_error_message(fromJSON(cont)),
                          error = function(e) NULL)
      if (is.null(api_msg)) unexpected_response("not valid CSV")
      macrostrat_error(
        paste("Error when trying query. Error message from the Macrostrat",
              "API:", api_msg),
        "rmacrostrat_api_error"
      )
    }
  } else {
    lst <- tryCatch(fromJSON(cont), error = function(e) {
      unexpected_response("not valid JSON")
    })
    api_msg <- api_error_message(lst)
    if (!is.null(api_msg)) {
      macrostrat_error(
        paste("Error when trying query. Error message from the Macrostrat",
              "API:", api_msg),
        "rmacrostrat_api_error"
      )
    }
    if (format == "json") {
      no_data <- !is.list(lst$success) ||
        (output == "df" && !"data" %in% names(lst$success))
      if (no_data) unexpected_response("no data found")
      if (output == "df") {
        dat <- lst$success$data
      } else {
        dat <- lst$success
      }
    } else if (format == "geojson_bare") {
      if (!identical(lst$type, "FeatureCollection")) {
        unexpected_response("not a GeoJSON FeatureCollection")
      }
      dat <- lst$features$properties
      dat$geometry <- tryCatch(geojson_sf(cont)$geometry, error = function(e) {
        unexpected_response(paste("invalid GeoJSON:", conditionMessage(e)))
      })
      dat <- st_sf(dat)
    }
  }
  if ((is.list(dat) && length(dat) == 0) ||
      (is.data.frame(dat) && nrow(dat) == 0)) {
    warning("No results returned for query.", call. = FALSE)
  }
  # Return data
  return(dat)
}
