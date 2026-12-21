#' List iterations for a OneDev project
#'
#' Calls `GET /projects/{id}/iterations`. Iteration ids are installation- and
#' project-specific; use them with [od_add_issue_iterations()] or
#' [od_create_issue()]'s `iteration_ids` argument.
#'
#' @param project Optional project path or numeric id; defaults to the
#'   connection's project via [od_resolve_project_id()].
#' @param count Maximum number of results (default `100`). OneDev returns at most 100 per request; larger values are fetched in several requests.
#' @param offset Result offset (default `0`).
#' @param as_tibble If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()].
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return A tibble of iterations (default), or a list when `as_tibble = FALSE`.
#' @family issues
#' @examples
#' \dontrun{
#' od_list_iterations()
#' }
#' @export
od_list_iterations <- function(
  project = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  project_id <- od_resolve_project_id(project = project, conn = conn)
  payload <- .od_get_list(
    paste0("/projects/", project_id, "/iterations"),
    count = count,
    offset = offset,
    conn = conn,
    request = od_request
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get a single iteration by id or name
#'
#' Resolves against [od_list_iterations()] for the project. Numeric values and
#' digit-only strings match `id`; otherwise the iteration `name` is matched
#' (case-sensitive).
#'
#' @param iteration {character|numeric} Iteration id or name.
#' @param project Optional project path or numeric id; defaults to the
#'   connection's project via [od_resolve_project_id()].
#' @param count Maximum iterations to scan when resolving (default `100`).
#' @param conn Connection list from [od_get_config()] / [od_connection()].
#' @return A single iteration as a list (`id`, `name`, …).
#' @family issues
#' @examples
#' \dontrun{
#' od_get_iteration("Sprint 5")
#' od_get_iteration(17L)
#' }
#' @export
od_get_iteration <- function(
  iteration,
  project = NULL,
  count = 100L,
  conn = NULL
) {
  conn <- .od_conn(conn)
  key <- .od_coerce_string(iteration)
  .od_require(key, "iteration")

  items <- od_list_iterations(
    project = project,
    count = count,
    offset = 0L,
    as_tibble = FALSE,
    conn = conn
  )

  if (grepl("^[0-9]+$", key)) {
    ids <- vapply(
      items,
      function(it) .od_coerce_string(it$id %||% ""),
      character(1)
    )
    idx <- which(ids == key)
  } else {
    names_vec <- vapply(
      items,
      function(it) .od_coerce_string(it$name %||% ""),
      character(1)
    )
    idx <- which(names_vec == key)
  }

  if (!length(idx)) {
    stop(
      paste0("OneDev iteration '", key, "' was not found."),
      call. = FALSE
    )
  }
  items[[idx[[1]]]]
}

#' Add iterations to an issue
#'
#' Adds the iterations to those the issue already has; none is removed. The
#' endpoint `POST /issues/{id}/iterations` itself replaces the whole list, so
#' this reads `GET /issues/{id}/iterations` first and posts the union (the
#' ones already there, then the new ones, without duplicates). Use
#' [od_issue_set_iterations()] to replace the iterations. The object form
#' `{iterationIds: [...]}` is rejected with HTTP 400 (verified live, see
#' `project_plan.md` sec 10).
#'
#' Two calls are not atomic: an iteration added by someone else between the
#' read and the write is lost.
#'
#' @param issue_number UI number (`145` or `"#145"`).
#' @param iteration_ids Iteration ids or names (see [od_resolve_iteration_ids()]).
#' @param conn Connection list.
#' @return Parsed API response.
#' @endpoint GET /issues/{issueId}/iterations
#' @endpoint POST /issues/{issueId}/iterations
#' @family issues
#' @examples
#' \dontrun{
#' od_add_issue_iterations(145, iteration_ids = 17L)
#' }
#' @export
od_add_issue_iterations <- function(issue_number, iteration_ids, conn = NULL) {
  conn <- .od_conn(conn)
  if (is.null(iteration_ids) || length(iteration_ids) < 1L) {
    stop("`iteration_ids` must contain at least one id.", call. = FALSE)
  }
  issue_id <- od_resolve_issue_id(issue_number, conn = conn)
  # Names are looked up where the issue is, which need not be the connection
  # project.
  project <- NULL
  if (!all(grepl("^[0-9]+$", iteration_ids))) {
    ref <- .od_ref(issue_number, "issue")
    project <- ref$path
    if (!is.null(ref$key)) {
      project <- as.character(
        od_request("GET", paste0("/issues/", issue_id), conn = conn)$projectId
      )
    }
  }
  ids <- as.list(if (is.null(project)) {
    od_resolve_iteration_ids(iteration_ids, conn = conn)
  } else {
    od_resolve_iteration_ids(iteration_ids, project = project, conn = conn)
  })

  # The endpoint replaces the list, so send what the issue has plus the new ids.
  current <- od_request("GET", paste0("/issues/", issue_id, "/iterations"), conn = conn)
  current_ids <- as.integer(vapply(current %||% list(), function(x) x$id, numeric(1)))
  ids <- as.list(unique(c(current_ids, as.integer(unlist(ids)))))

  od_request(
    method = "POST",
    endpoint = paste0("/issues/", issue_id, "/iterations"),
    body = ids,
    conn = conn
  )
}

#' Resolve iteration names to ids
#'
#' Accepts numeric ids (returned as integers) and/or iteration names, which are
#' matched exactly against [od_list_iterations()]. Unknown names raise an error
#' listing the available iterations.
#'
#' @param iterations Character names and/or numeric ids.
#' @param project Optional project path or numeric id.
#' @param conn Connection list.
#' @return Integer vector of iteration ids.
#' @family issues
#' @examples
#' \dontrun{
#' od_resolve_iteration_ids(c("Version 3.0.0", 17L))
#' }
#' @export
od_resolve_iteration_ids <- function(iterations, project = NULL, conn = NULL) {
  if (is.null(iterations) || length(iterations) < 1L) {
    return(integer(0))
  }
  is_id <- is.numeric(iterations) |
    (is.character(iterations) & grepl("^[0-9]+$", iterations))
  ids <- rep(NA_integer_, length(iterations))
  ids[is_id] <- as.integer(iterations[is_id])
  if (any(!is_id)) {
    conn <- .od_conn(conn)
    its <- od_list_iterations(project = project, as_tibble = FALSE, conn = conn)
    known <- vapply(its, function(x) as.character(x$name %||% ""), character(1))
    known_ids <- vapply(its, function(x) as.integer(x$id %||% NA), integer(1))
    for (i in which(!is_id)) {
      hit <- match(as.character(iterations[[i]]), known)
      if (is.na(hit)) {
        stop(
          sprintf(
            "Iteration not found: %s. Available: %s",
            iterations[[i]],
            paste(known, collapse = ", ")
          ),
          call. = FALSE
        )
      }
      ids[i] <- known_ids[[hit]]
    }
  }
  ids
}
