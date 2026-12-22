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
#' @param package_id Package id.
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return Parsed package object (list).
#' @family packages
#' @examples
#' \dontrun{
#' od_get_package(1)
#' }
#' @export
od_get_package <- function(package_id, conn = NULL) {
  conn <- .od_conn(conn)
  package_id <- .od_coerce_string(package_id)
  package_id <- .od_check_id(package_id, "package_id")
  od_request("GET", paste0("/packages/", package_id), conn = conn)
}

#' Get blobs for a package
#'
#' @inheritParams od_get_package
#' @param as_tibble If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()].
#' @return A tibble of blobs (default), or a list when `as_tibble = FALSE`.
#' @family packages
#' @examples
#' \dontrun{
#' od_get_package_blobs(1)
#' }
#' @export
od_get_package_blobs <- function(package_id, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  package_id <- .od_coerce_string(package_id)
  package_id <- .od_check_id(package_id, "package_id")
  payload <- od_request("GET", paste0("/packages/", package_id, "/blobs"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get labels for a package
#'
#' @inheritParams od_get_package_blobs
#' @return A tibble of labels (default), or a list when `as_tibble = FALSE`.
#' @family packages
#' @examples
#' \dontrun{
#' od_get_package_labels(1)
#' }
#' @export
od_get_package_labels <- function(package_id, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  package_id <- .od_coerce_string(package_id)
  package_id <- .od_check_id(package_id, "package_id")
  payload <- od_request("GET", paste0("/packages/", package_id, "/labels"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Deprecated package functions
#'
#' `od_get_pack()`, `od_get_pack_blobs()` and `od_get_pack_labels()` are
#' deprecated since onedevr 0.11.0 and will be removed in 0.13.0. Use
#' [od_get_package()], [od_get_package_blobs()] and [od_get_package_labels()].
#'
#' @param pack_id Package id.
#' @param as_tibble See [od_get_package_blobs()].
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return See the replacement functions.
#' @name od_get_pack
#' @family packages
#' @export
od_get_pack <- function(pack_id, conn = NULL) {
  .od_deprecated("od_get_pack", "od_get_package")
  od_get_package(pack_id, conn = conn)
}

#' @rdname od_get_pack
#' @export
od_get_pack_blobs <- function(pack_id, as_tibble = NULL, conn = NULL) {
  .od_deprecated("od_get_pack_blobs", "od_get_package_blobs")
  od_get_package_blobs(pack_id, as_tibble = as_tibble, conn = conn)
}

#' @rdname od_get_pack
#' @export
od_get_pack_labels <- function(pack_id, as_tibble = NULL, conn = NULL) {
  .od_deprecated("od_get_pack_labels", "od_get_package_labels")
  od_get_package_labels(pack_id, as_tibble = as_tibble, conn = conn)
}
