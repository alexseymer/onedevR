# Transport for `/~api/tod/*`, the server-side API of the `tod` CLI. Use it
# only for operations the public REST API does not offer.

#' Call a tod operation
#'
#' @param operation Name below `/~api/tod/`.
#' @param query Named list of query parameters; `NULL`, `NA` and `""` are dropped.
#' @param body Character is sent as `text/plain`, a list as JSON.
#' @param method `"GET"` or `"POST"`.
#' @param conn Connection list.
#' @param changes_data `TRUE` for a `GET` that changes data (`link-issues`), so
#'   that it is never answered from the response cache.
#' @return Parsed response; plain-text replies stay character.
#' @noRd
.od_tod <- function(operation, query = list(), body = NULL, method = "GET",
                    conn = NULL, changes_data = FALSE) {
  conn <- .od_conn(conn)
  endpoint <- paste0("/tod/", operation)
  if (any(lengths(query) > 1L)) {
    stop("Each tod query parameter must be a single value.", call. = FALSE)
  }
  if (is.character(body) && length(body) != 1L) {
    stop("A tod text body must be a single string.", call. = FALSE)
  }
  keep <- vapply(query, function(v) length(v) == 1L && !is.na(v) && nzchar(v), logical(1))
  query <- query[keep]
  if (is.character(body)) {
    body <- .od_raw_text(body, type = "text/plain")
  }
  tryCatch(
    if (isTRUE(changes_data)) {
      .od_cache_drop()
      raw <- .od_request_raw(
        method, endpoint, query = query, body = body, conn = conn,
        accept = "application/json"
      )
      txt <- rawToChar(raw)
      Encoding(txt) <- "UTF-8"
      if (nzchar(txt)) tryCatch(jsonlite::parse_json(txt), error = function(e) txt)
    } else {
      od_request(method, endpoint, query = query, body = body, conn = conn)
    },
    od_http_error = function(e) {
      # tod also answers 404 for a missing item, with a message that says so
      if (identical(as.integer(e$status), 404L) &&
            grepl("(HTTP 404 Not Found|\\[HTTP 404\\])$", conditionMessage(e))) {
        e$message <- paste0(
          conditionMessage(e),
          " (hint: your OneDev server may be too old for this operation,",
          " see od_get_server_version())"
        )
      }
      stop(e)
    }
  )
}

#' Path of the connection project, the `currentProject` of tod operations
#' @noRd
.od_current_project <- function(conn = NULL) {
  .od_connection_project(.od_conn(conn))$path
}

#' Get the OneDev server version
#'
#' Calls `GET /~api/tod/check-version`, as `tod` does before it runs.
#'
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} `serverVersion` and `minRequiredTodVersion`.
#' @endpoint GET /tod/check-version
#' @family utilities
#' @examples
#' \dontrun{
#' od_get_server_version()$serverVersion
#' }
#' @export
od_get_server_version <- function(conn = NULL) {
  .od_tod("check-version", conn = conn)
}
