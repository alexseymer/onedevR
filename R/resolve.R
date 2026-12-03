#' Build OneDev `"Number" is "..."` query variants for a UI number
#'
#' Some OneDev versions accept `path#n`; others only accept bare `n` / `#n`
#' (path-prefixed values return HTTP 406 "Invalid number"). Try path form
#' first, then (for `scoped = TRUE`) a Project-scoped form, then bare forms.
#' Numbers are only unique per project, so bare forms can hit another project.
#'
#' @noRd
.od_number_query_variants <- function(project_path, number, scoped = FALSE) {
  numeric_part <- .od_strip_hash(number)
  project_path <- .od_coerce_string(project_path)
  variants <- character()
  if (nzchar(project_path)) {
    variants <- c(
      variants,
      paste0('"Number" is ', .od_quote_query_value(paste0(project_path, "#", numeric_part)))
    )
    if (isTRUE(scoped)) {
      variants <- c(
        variants,
        paste0(
          '"Number" is ', .od_quote_query_value(numeric_part),
          ' and "Project" is ', .od_quote_query_value(project_path)
        )
      )
    }
  }
  variants <- c(
    variants,
    paste0('"Number" is ', .od_quote_query_value(paste0("#", numeric_part))),
    paste0('"Number" is ', .od_quote_query_value(numeric_part))
  )
  unique(variants)
}

#' Resolve a UI number via query variants until one succeeds
#'
#' @param kind One of `"issue"`, `"build"`, `"pull"`.
#' @param number UI number.
#' @param conn Connection list.
#' @param label Human label for errors (`"issue"`, `"build"`, ...).
#' @return Character internal id.
#' @noRd
.od_resolve_number_id <- function(kind, number, conn, label) {
  project_path <- od_resolve_project_path(conn = conn)
  numeric_part <- .od_strip_hash(number)
  last_error <- NULL
  scoped <- identical(kind, "issue")
  variants <- .od_number_query_variants(project_path, numeric_part, scoped = scoped)

  for (q in variants) {
    outcome <- tryCatch(
      {
        payload <- switch(
          kind,
          issue = od_query_issues(
            query = q, count = 1L, offset = 0L, as_tibble = FALSE, conn = conn
          ),
          build = od_query_builds(
            query = q, count = 1L, offset = 0L, as_tibble = FALSE, conn = conn
          ),
          pull = od_query_pull_requests(
            query = q, count = 1L, offset = 0L, as_tibble = FALSE, conn = conn
          ),
          stop(paste0("Unknown resolve kind: ", kind), call. = FALSE)
        )
        items <- .od_normalize_collection(payload)
        if (length(items) >= 1L && !is.null(items[[1]]$id)) {
          list(ok = TRUE, id = as.character(items[[1]]$id))
        } else {
          list(ok = FALSE, id = NULL, empty = TRUE)
        }
      },
      error = function(e) {
        last_error <<- e
        list(ok = FALSE, id = NULL)
      }
    )
    if (isTRUE(outcome$ok)) {
      return(outcome$id)
    }
    # The Project-scoped query ran and found nothing: the issue does not exist
    # in this project. Bare forms would match another project's number.
    if (isTRUE(outcome$empty) && grepl(' and "Project" is ', q, fixed = TRUE)) {
      stop(
        paste0("OneDev ", label, " #", numeric_part, " was not found in project ", project_path, "."),
        call. = FALSE
      )
    }
  }

  if (!is.null(last_error)) {
    stop(conditionMessage(last_error), call. = FALSE)
  }
  stop(paste0("OneDev ", label, " #", numeric_part, " was not found."), call. = FALSE)
}

#' Resolve a UI issue number to the internal REST id
#'
#' OneDev UI numbers (`#145`) differ from internal REST `id` values. High-level
#' helpers always take the UI number. Tries `"Number" is "<projectPath>#<n>"`,
#' then `"Number" is "<n>" and "Project" is "<projectPath>"` (numbers are only
#' unique per project; if that query runs and finds nothing the issue is
#' reported as not found), then bare `"#n"` / `"n"` (same idea as [tod](https://github.com/theonedev/tod);
#' bare forms are required on some OneDev versions).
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
#' Same Number-query variants as [od_resolve_issue_id()].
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
#' Same Number-query variants as [od_resolve_issue_id()].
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
