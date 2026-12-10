#' Query OneDev packages
#'
#' Calls `GET /packages`.
#'
#' Not limited to the connection project: this returns the matching packages of the
#' whole instance. To scope it to one project, add `'"Project" is "group/name"'`
#' to `query` (verified live).
#'
#' @param query Optional package query string (e.g.
#'   `'"Type" is "Container Image"'`).
#' @param count Maximum number of results (default `100`). OneDev returns at most 100 per request; larger values are fetched in several requests.
#' @param offset Result offset (default `0`).
#' @param as_tibble If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()].
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return A tibble of packages (default), or a list when `as_tibble = FALSE`.
#' @family packages
#' @examples
#' \dontrun{
#' od_query_packages(count = 20L)
#' }
#' @export
od_query_packages <- function(
  query = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  query <- .od_coerce_string(query)
  payload <- .od_get_list(
    "/packages",
    query = if (nzchar(query)) query else NULL,
    count = count,
    offset = offset,
    conn = conn,
    request = od_request
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get a package by id
#'
#' @param pack_id Package id.
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return Parsed package object (list).
#' @family packages
#' @examples
#' \dontrun{
#' od_get_pack(1)
#' }
#' @export
od_get_pack <- function(pack_id, conn = NULL) {
  conn <- .od_conn(conn)
  pack_id <- .od_coerce_string(pack_id)
  pack_id <- .od_check_id(pack_id, "pack_id")
  od_request("GET", paste0("/packages/", pack_id), conn = conn)
}

#' Get blobs for a package
#'
#' @param pack_id Package id.
#' @param as_tibble If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()].
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return A tibble of blobs (default), or a list when `as_tibble = FALSE`.
#' @family packages
#' @examples
#' \dontrun{
#' od_get_pack_blobs(1)
#' }
#' @export
od_get_pack_blobs <- function(pack_id, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  pack_id <- .od_coerce_string(pack_id)
  pack_id <- .od_check_id(pack_id, "pack_id")
  payload <- od_request("GET", paste0("/packages/", pack_id, "/blobs"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get labels for a package
#'
#' @param pack_id Package id.
#' @param as_tibble If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()].
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return A tibble of labels (default), or a list when `as_tibble = FALSE`.
#' @family packages
#' @examples
#' \dontrun{
#' od_get_pack_labels(1)
#' }
#' @export
od_get_pack_labels <- function(pack_id, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  pack_id <- .od_coerce_string(pack_id)
  pack_id <- .od_check_id(pack_id, "pack_id")
  payload <- od_request("GET", paste0("/packages/", pack_id, "/labels"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}
