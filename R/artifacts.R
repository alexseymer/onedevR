#' Normalize an artifact path for OneDev artifact endpoints
#' @noRd
.od_artifact_path <- function(artifact_path = NULL, leading_slash = FALSE) {
  path <- .od_coerce_string(artifact_path)
  path <- sub("^/+", "", path)
  if (!nzchar(path)) {
    return("")
  }
  .od_check_segments(path, "artifact_path")
  encoded <- paste(
    vapply(
      strsplit(path, "/", fixed = TRUE)[[1]],
      utils::URLencode,
      character(1),
      reserved = TRUE
    ),
    collapse = "/"
  )
  if (isTRUE(leading_slash)) paste0("/", encoded) else encoded
}


#' List build artifact metadata
#'
#' Calls `GET /artifacts/{buildId}/infos[/{path}]`. Omit `artifact_path` for the
#' artifact root; pass a relative path to list a subdirectory.
#'
#' @param build_number UI number (`100` or `"#100"`).
#' @param artifact_path Optional relative artifact path (no leading `/`).
#' @param as_tibble If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()].
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @param use_internal_id If `TRUE`, treat `build_number` as the internal REST id.
#' @return A tibble of artifact info (default), or a list when `as_tibble = FALSE`.
#' @family builds
#' @examples
#' \dontrun{
#' od_list_build_artifacts(100)
#' }
#' @export
od_list_build_artifacts <- function(
  build_number,
  artifact_path = NULL,
  as_tibble = NULL,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  build_id <- .od_resolve_entity_id(
    build_number,
    od_resolve_build_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  suffix <- .od_artifact_path(artifact_path, leading_slash = TRUE)
  payload <- od_request(
    "GET",
    paste0("/artifacts/", build_id, "/infos", suffix),
    conn = conn
  )
  # Root (and directory) responses are a single node with `children`; files are
  # a list of FileInfo objects. Prefer children when present so tibbles do not
  # choke on a null root `path`.
  if (is.list(payload) && !is.null(payload$children)) {
    payload <- payload$children
  }
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Download a build artifact to a local file
#'
#' Calls `GET /artifacts/{buildId}/contents/{artifactPath}` and writes the raw
#' bytes to `path`.
#'
#' @param build_number UI number (`100` or `"#100"`).
#' @param artifact_path Relative artifact path (required).
#' @param path Local destination file path.
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @param use_internal_id If `TRUE`, treat `build_number` as the internal REST id.
#' @return Normalized destination path, invisibly.
#' @family builds
#' @examples
#' \dontrun{
#' od_download_build_artifact(100, "report.txt", tempfile())
#' }
#' @export
od_download_build_artifact <- function(
  build_number,
  artifact_path,
  path,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  build_id <- .od_resolve_entity_id(
    build_number,
    od_resolve_build_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  rel <- .od_artifact_path(artifact_path, leading_slash = FALSE)
  .od_require(rel, "artifact_path")
  path <- as.character(path)[1]
  .od_require(path, "path")

  raw <- .od_request_raw(
    method = "GET",
    endpoint = paste0("/artifacts/", build_id, "/contents/", rel),
    conn = conn,
    accept = "*/*"
  )
  dir <- dirname(path)
  if (!dir.exists(dir) && !identical(dir, ".")) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  writeBin(raw, path)
  invisible(normalizePath(path, winslash = "/", mustWork = TRUE))
}
