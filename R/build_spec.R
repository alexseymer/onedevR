#' Get the OneDev build-spec YAML schema
#'
#' Downloads `GET /~api/build-spec-schema.yml` (`tod build get-spec-schema`).
#'
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {character} Schema YAML as a character scalar.
#' @endpoint GET /build-spec-schema.yml
#' @family builds
#' @examples
#' \dontrun{
#' schema <- od_get_build_spec_schema()
#' }
#' @export
od_get_build_spec_schema <- function(conn = NULL) {
  conn <- .od_conn(conn)
  .od_request_text("GET", "/build-spec-schema.yml", conn = conn)
}

#' Validate and upgrade a build-spec YAML document
#'
#' Posts the YAML as `text/plain` to `POST /~api/tod/check-build-spec`
#' (`tod build check-spec`). Returns the validated (and possibly upgraded)
#' YAML; writing it back to disk is the caller's job.
#'
#' @param content {character} Build-spec YAML text.
#' @param branch {character} Branch name used for validation context.
#' @param project {character} Project path; defaults to the connection project.
#'   Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {character} Validated YAML text.
#' @endpoint POST /tod/check-build-spec
#' @family builds
#' @examples
#' \dontrun{
#' yaml <- paste(readLines(".onedev-buildspec.yml"), collapse = "\n")
#' upgraded <- od_check_build_spec(yaml, branch = "main")
#' writeLines(upgraded, ".onedev-buildspec.yml")
#' }
#' @export
od_check_build_spec <- function(content, branch, project = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  content <- .od_check_text(content, "content", allow_empty = TRUE)
  branch <- .od_coerce_string(branch)
  .od_require(branch, "branch")
  project <- .od_coerce_string(project)
  if (!nzchar(project)) {
    project <- .od_current_project(conn)
  }

  .od_request_text(
    "POST",
    "/tod/check-build-spec",
    query = list(project = project, branch = branch),
    body = .od_raw_text(content, type = "text/plain"),
    conn = conn
  )
}

# A request whose reply is text (YAML): asking for JSON gets HTTP 406.
.od_request_text <- function(method, endpoint, query = NULL, body = NULL, conn = NULL) {
  raw <- .od_request_raw(
    method, endpoint, query = query, body = body, conn = conn, accept = "*/*"
  )
  txt <- rawToChar(raw)
  Encoding(txt) <- "UTF-8"
  txt
}
