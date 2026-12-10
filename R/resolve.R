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

#' Parse a reference to an issue, build or pull request
#'
#' @param x `145`, `"#145"`, `"group/project#145"` or `"PROJ-145"`.
#' @param label Human label for errors.
#' @return List with `number` and at most one of `path` and `key`.
#' @noRd
.od_ref <- function(x, label = "item") {
  # a one-cell table, e.g. issues[1, "number"], worked before 0.8.0
  if (is.data.frame(x) && identical(dim(x), c(1L, 1L))) {
    x <- x[[1]]
  }
  # as.character() would take the first element of list(id = 36) as the number
  .od_check_scalar(x, label)
  text <- .od_strip_hash(x)
  if (grepl("^[0-9]+$", text)) {
    return(list(number = text, path = NULL, key = NULL))
  }
  m <- regmatches(text, regexec("^([^#\"*?]+)#([0-9]+)$", text))[[1]]
  if (length(m) == 3L) {
    return(list(number = m[[3]], path = m[[2]], key = NULL))
  }
  m <- regmatches(text, regexec("^([A-Za-z][A-Za-z0-9_]*)-([0-9]+)$", text))[[1]]
  if (length(m) == 3L) {
    return(list(number = m[[3]], path = NULL, key = m[[2]]))
  }
  stop(
    "The ", label, " reference must look like 145, \"#145\", ",
    "\"group/project#145\" or \"PROJ-145\", not \"", text, "\".",
    call. = FALSE
  )
}

#' Resolve a reference to the internal id, never across projects
#'
#' OneDev numbers are unique per project, not per instance. A bare number is
#' looked up in the connection project, `path#n` in that project, `KEY-n` in the
#' project with that key. Every hit is checked against the project; a missing or
#' ambiguous number is an error. The form `"Number" is "path#n"` is not used:
#' the server answers it with HTTP 406 "Invalid number" (verified live).
#'
#' @param kind One of `"issue"`, `"build"`, `"pull"`.
#' @param number Reference, see `.od_ref()`.
#' @param conn Connection list.
#' @param label Human label for errors (`"issue"`, `"build"`, ...).
#' @return Character internal id.
#' @noRd
.od_resolve_number_id <- function(kind, number, conn, label) {
  ref <- .od_ref(number, label)
  # A moved or deleted item keeps its old hit in the response cache, so a
  # number is always resolved against the server.
  cache_enabled <- .onedevr_cache_env$cache_options$enabled
  .onedevr_cache_env$cache_options$enabled <- FALSE
  on.exit(.onedevr_cache_env$cache_options$enabled <- cache_enabled)
  # Pull requests have a source and a target project; the number belongs to
  # the target.
  criterion <- if (kind == "pull") "Target Project" else "Project"
  id_field <- if (kind == "pull") "targetProjectId" else "projectId"
  search <- switch(
    kind,
    issue = od_query_issues,
    build = od_query_builds,
    pull = od_query_pull_requests,
    stop(paste0("Unknown resolve kind: ", kind), call. = FALSE)
  )

  if (is.null(ref$key)) {
    project <- if (is.null(ref$path)) {
      .od_connection_project(conn)
    } else {
      list(id = .od_project_id_from_path(ref$path, conn), path = ref$path)
    }
    where <- paste0("project '", project$path, "'")
    query <- paste0(
      '"', criterion, '" is ', .od_quote_query_value(project$path),
      ' and "Number" is ', .od_quote_query_value(paste0("#", ref$number))
    )
    belongs <- function(x) identical(as.character(x[[id_field]]), as.character(project$id))
  } else {
    where <- paste0("the project with key '", ref$key, "'")
    query <- paste0('"Number" is ', .od_quote_query_value(paste0(ref$key, "-", ref$number)))
    # Do not trust the server's reading of the key: check the project's own.
    belongs <- function(x) {
      scope <- x$numberScopeId %||% x[[id_field]]
      if (is.null(scope)) {
        return(FALSE)
      }
      key <- od_request("GET", paste0("/projects/", scope), conn = conn)$key
      identical(toupper(.od_coerce_string(key)), toupper(ref$key))
    }
  }

  items <- .od_normalize_collection(
    search(
      query = query, count = 2L, offset = 0L, as_tibble = FALSE, conn = conn,
      all_projects = TRUE
    )
  )
  # The query asks for one number; a reply with another one is not the item.
  same_number <- function(x) {
    is.null(x[["number"]]) || isTRUE(as.numeric(x[["number"]]) == as.numeric(ref$number))
  }
  items <- Filter(function(x) is.list(x) && same_number(x) && belongs(x), items)

  if (length(items) != 1L || is.null(items[[1]]$id)) {
    stop(
      "OneDev ", label, " #", ref$number,
      if (length(items) > 1L) " is ambiguous" else " was not found",
      " in ", where, ".",
      call. = FALSE
    )
  }
  as.character(items[[1]]$id)
}

#' REST path of the item behind a reference
#'
#' @param ref Reference, see `.od_ref()`.
#' @param kind `"issue"`, `"build"` or `"pull"`.
#' @param suffix Path below the item, e.g. `"/title"`.
#' @param conn Connection list.
#' @return Character, e.g. `"/pulls/900/title"`.
#' @noRd
.od_ref_path <- function(ref, kind, suffix = "", conn = NULL) {
  resolve <- switch(
    kind,
    issue = od_resolve_issue_id,
    build = od_resolve_build_id,
    pull = od_resolve_pull_request_id,
    stop(paste0("Unknown resolve kind: ", kind), call. = FALSE)
  )
  root <- c(issue = "/issues/", build = "/builds/", pull = "/pulls/")[[kind]]
  paste0(root, resolve(ref, conn = conn), suffix)
}

#' POST a single value to a property of an item
#'
#' Text is sent unchanged (a JSON string would be stored with its quotes),
#' logicals and numbers as JSON scalars, and with `array = TRUE` the value stays
#' a JSON array even if it has one element.
#'
#' @param ref,kind,suffix,conn See `.od_ref_path()`.
#' @param value Value to send.
#' @param array Send `value` as a JSON array.
#' @return Parsed response.
#' @noRd
.od_post_value <- function(ref, kind, suffix, value, conn = NULL, array = FALSE) {
  body <- if (isTRUE(array)) {
    as.list(unname(value))
  } else if (is.character(value)) {
    .od_raw_text(value)
  } else {
    value
  }
  od_request("POST", .od_ref_path(ref, kind, suffix, conn = conn), body = body, conn = conn)
}

#' Resolve a UI issue number to the internal REST id
#'
#' OneDev UI numbers (`#145`) differ from internal REST `id` values. High-level
#' helpers always take the UI number or a reference: `145` or `"#145"` (looked
#' up in the connection project: `project_id`, else the project path),
#' `"group/project#145"` or `"PROJ-145"`. A number that does not exist in that
#' project is an error. Items of a fork network share one number sequence, and
#' only those of the named project itself are found.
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
    .od_check_id(number, "internal id")
  } else {
    resolver(number, conn = conn)
  }
}
