#' Project that UI numbers are looked up in
#'
#' The id is the configured `project_id` or is resolved from the project path,
#' the same project that [od_create_issue()] writes to. With a configured id the
#' path is read from the server, so a stale or wrong `project_path` cannot move
#' the lookup to another project.
#'
#' @param conn Connection list.
#' @return List with `id` and `path` (character).
#' @noRd
.od_connection_project <- function(conn) {
  id <- od_resolve_project_id(conn = conn)
  path <- if (nzchar(conn$project_id %||% "")) {
    od_request("GET", paste0("/projects/", id), conn = conn)$path
  } else {
    od_resolve_project_path(conn = conn)
  }
  path <- .od_coerce_string(path)
  if (!nzchar(path)) {
    stop("Could not determine the path of OneDev project ", id, ".", call. = FALSE)
  }
  list(id = id, path = path)
}

#' Resolve a UI number to the internal id, inside the connection project only
#'
#' OneDev numbers are unique per project, not per instance, so the query is
#' always scoped to the project and every hit is checked against its id. A
#' missing or ambiguous number is an error: there is no unscoped fallback,
#' because callers go on to change the item they get. The form
#' `"Number" is "path#n"` is not used; the server answers it with HTTP 406
#' "Invalid number" (verified live).
#'
#' @param kind One of `"issue"`, `"build"`, `"pull"`.
#' @param number UI number.
#' @param conn Connection list.
#' @param label Human label for errors (`"issue"`, `"build"`, ...).
#' @return Character internal id.
#' @noRd
.od_resolve_number_id <- function(kind, number, conn, label) {
  numeric_part <- .od_strip_hash(number)
  if (!grepl("^[0-9]+$", numeric_part)) {
    stop(
      "The ", label, " number must look like 145 or \"#145\", not \"", numeric_part, "\".",
      call. = FALSE
    )
  }
  project <- .od_connection_project(conn)

  # Pull requests have a source and a target project; the number belongs to
  # the target.
  criterion <- if (kind == "pull") "Target Project" else "Project"
  id_field <- if (kind == "pull") "targetProjectId" else "projectId"
  query <- paste0(
    '"', criterion, '" is ', .od_quote_query_value(project$path),
    ' and "Number" is ', .od_quote_query_value(paste0("#", numeric_part))
  )
  search <- switch(
    kind,
    issue = od_query_issues,
    build = od_query_builds,
    pull = od_query_pull_requests,
    stop(paste0("Unknown resolve kind: ", kind), call. = FALSE)
  )
  items <- .od_normalize_collection(
    search(query = query, count = 2L, offset = 0L, as_tibble = FALSE, conn = conn)
  )
  items <- Filter(
    function(x) identical(as.character(x[[id_field]]), as.character(project$id)),
    items
  )

  if (length(items) != 1L || is.null(items[[1]]$id)) {
    stop(
      "OneDev ", label, " #", numeric_part,
      if (length(items) > 1L) " is ambiguous" else " was not found",
      " in project '", project$path, "'.",
      call. = FALSE
    )
  }
  as.character(items[[1]]$id)
}

#' Resolve a UI issue number to the internal REST id
#'
#' OneDev UI numbers (`#145`) differ from internal REST `id` values. High-level
#' helpers always take the UI number. The number is looked up only in the
#' project of the connection (`project_id`, else the project path); a number
#' that does not exist there is an error. Items of a fork network share one
#' number sequence, and only those of the connection project itself are found.
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {character} Character internal issue id.
#' @family issues
#' @examples
#' \dontrun{
#' od_resolve_issue_id(145)
#' }
#' @export
od_resolve_issue_id <- function(issue_number, conn = NULL) {
  conn <- .od_conn(conn)
  .od_resolve_number_id("issue", issue_number, conn, "issue")
}

#' Resolve a UI build number to the internal REST id
#'
#' Looked up in the connection project, as [od_resolve_issue_id()] does.
#'
#' @param build_number {character|numeric} UI number (`100` or `"#100"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {character} Character internal build id.
#' @family builds
#' @examples
#' \dontrun{
#' od_resolve_build_id(100)
#' }
#' @export
od_resolve_build_id <- function(build_number, conn = NULL) {
  conn <- .od_conn(conn)
  .od_resolve_number_id("build", build_number, conn, "build")
}

#' Resolve a UI pull request number to the internal REST id
#'
#' Looked up among the pull requests that target the connection project, as
#' [od_resolve_issue_id()] does for issues.
#'
#' @param pull_request_number {character|numeric} UI number (`42` or `"#42"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {character} Character internal pull request id.
#' @family pull requests
#' @examples
#' \dontrun{
#' od_resolve_pull_request_id(1)
#' }
#' @export
od_resolve_pull_request_id <- function(pull_request_number, conn = NULL) {
  conn <- .od_conn(conn)
  .od_resolve_number_id("pull", pull_request_number, conn, "pull request")
}

#' Internal helper: resolve entity ID with optional internal fallback
#'
#' Consolidates the repeated pattern of checking `use_internal_id` and either
#' stripping the hash or calling a resolver function. Used by issue/build/PR
#' helper functions.
#'
#' @param number UI number (e.g., issue/build/PR number).
#' @param resolver Function to call for resolution (e.g., `od_resolve_issue_id`).
#' @param use_internal_id If `TRUE`, treat `number` as internal id.
#' @param conn Connection list.
#' @return Character internal id.
#' @noRd
.od_resolve_entity_id <- function(number, resolver, use_internal_id = FALSE, conn = NULL) {
  if (isTRUE(use_internal_id)) {
    .od_strip_hash(number)
  } else {
    resolver(number, conn = conn)
  }
}
