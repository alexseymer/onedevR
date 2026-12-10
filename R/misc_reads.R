#' List valid label names on this OneDev server
#'
#' Calls `GET /~api/tod/get-valid-labels` (`tod get-valid-labels`). Useful when
#' choosing labels for [od_create_pull_request()].
#'
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {character} Label names.
#' @endpoint GET /tod/get-valid-labels
#' @family utilities
#' @examples
#' \dontrun{
#' od_get_valid_labels()
#' }
#' @export
od_get_valid_labels <- function(conn = NULL) {
  conn <- .od_conn(conn)
  payload <- .od_tod("get-valid-labels", conn = conn)
  if (is.null(payload)) {
    return(character())
  }
  if (is.character(payload)) {
    return(payload)
  }
  if (is.list(payload)) {
    return(vapply(payload, function(x) {
      if (is.character(x) || is.numeric(x)) {
        as.character(x)[1]
      } else if (is.list(x)) {
        as.character(x$name %||% x$label %||% "")[1]
      } else {
        as.character(x)[1]
      }
    }, character(1)))
  }
  as.character(payload)
}

#' Convert a natural-language datetime to Unix milliseconds
#'
#' Calls `GET /~api/tod/get-unix-timestamp` (`tod get-unix-timestamp`). The
#' result is a double so millisecond values beyond 32-bit integers are safe.
#'
#' @param description {character} Datetime description (e.g. `"today"`,
#'   `"2025-01-01 12:00:00"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {numeric} Unix timestamp in milliseconds (double).
#' @endpoint GET /tod/get-unix-timestamp
#' @family utilities
#' @examples
#' \dontrun{
#' od_get_unix_timestamp("today")
#' }
#' @export
od_get_unix_timestamp <- function(description, conn = NULL) {
  conn <- .od_conn(conn)
  description <- .od_coerce_string(description)
  .od_require(description, "description")

  payload <- .od_tod(
    "get-unix-timestamp",
    query = list(dateTimeDescription = description),
    conn = conn
  )
  ms <- if (is.list(payload) && !is.null(payload[[1]]) && length(payload) == 1L) {
    payload[[1]]
  } else {
    payload
  }
  as.numeric(ms)[1]
}
