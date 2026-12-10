#' Query OneDev issues
#'
#' Not limited to the connection project: this returns the matching issues of
#' the whole instance that the token may see. To scope it to one project, add
#' `'"Project" is "group/name"'` to `query` (verified live: 85 of 85 issues of a
#' project, all with that project's id). Issue numbers are per project.
#'
#' For fuzzy title/description search use OneDev text criteria such as
#' `~GeoJSON~` (see [od_get_query_description()] with `kind = "issue"`). Forms
#' like `"Title" contains "…"` are often rejected (HTTP 406) by the issue query
#' parser — prefer the server grammar from `od_get_query_description("issue")`.
#'
#' @param query {character} Raw OneDev issue query string (see [od_get_query_description()]
#'   / OneDev query DSL). Example: `'"Project" is "group/project" and "Number" is "#145"'`. Default: `NULL`.
#' @param state {character} Optional state filter (e.g. `"Open"`). Combined with `query`
#'   via `and`. When both are empty, falls back to `conn$default_issue_state`
#'   (`ONEDEV_ISSUE_STATE`). Default: `NULL`.
#' @param count {integer} Maximum number of results (default `100`). OneDev returns at most 100 per request; larger values are fetched in several requests.
#' @param offset {integer} Result offset (default `0`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]; if `FALSE`, the raw list payload / items. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#'
#' @return {tibble|list} A tibble of issues (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /issues
#' @family issues
#' @examples
#' \dontrun{
#' od_query_issues(state = "Open", count = 20L)
#' od_query_issues(query = "~GeoJSON~")
#' }
#' @export
od_query_issues <- function(
  query = NULL,
  state = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  query <- .od_coerce_string(query)
  state <- .od_coerce_string(state)

  if (!nzchar(query) && !nzchar(state)) {
    state <- conn$default_issue_state %||% ""
  }
  if (nzchar(state)) {
    state_clause <- paste0('"State" is ', .od_quote_query_value(state))
    query <- if (nzchar(query)) {
      paste0("(", query, ") and ", state_clause)
    } else {
      state_clause
    }
  }

  payload <- .od_get_list(
    "/issues",
    query = if (nzchar(query)) query else NULL,
    count = count,
    offset = offset,
    conn = conn,
    request = od_request
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get a single issue by UI number
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `issue_number` as the internal REST
#'   id (debugging only). Default: `FALSE`.
#' @return {list} Parsed issue object.
#' @endpoint GET /issues/{issueId}
#' @family issues
#' @examples
#' \dontrun{
#' od_get_issue(145)
#' }
#' @export
od_get_issue <- function(issue_number, conn = NULL, use_internal_id = FALSE) {
  conn <- .od_conn(conn)
  issue_id <- .od_resolve_entity_id(
    issue_number,
    od_resolve_issue_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  od_request("GET", paste0("/issues/", issue_id), conn = conn)
}

#' Get custom fields for an issue
#'
#' Calls `GET /issues/{id}/fields`. Field names and allowed values are
#' installation-specific (see `project_plan.md` sec 10).
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `issue_number` as the internal REST
#'   id (debugging only). Default: `FALSE`.
#' @return {list} Named list (or map) of field name -> value.
#' @endpoint GET /issues/{issueId}/fields
#' @family issues
#' @examples
#' \dontrun{
#' od_get_issue_fields(145)
#' }
#' @export
od_get_issue_fields <- function(issue_number, conn = NULL, use_internal_id = FALSE) {
  conn <- .od_conn(conn)
  issue_id <- .od_resolve_entity_id(
    issue_number,
    od_resolve_issue_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  od_request("GET", paste0("/issues/", issue_id, "/fields"), conn = conn)
}

#' Create a OneDev issue
#'
#' Tries both common create body shapes (`projectId` scalar and
#' `project = list(id = ...)`) via the internal request-variants helper.
#'
#' Pass UTF-8 strings from R. On Windows, `cmd.exe` / legacy codepages may
#' corrupt non-ASCII characters in CLI wrappers; prefer calling from R
#' directly or stick to ASCII in shell-driven scripts.
#'
#' @param title {character} Issue title.
#' @param description {character} Issue description (Markdown). Default: `""`.
#' @param fields {list} Named list of custom fields (installation-specific). Default: `list()`.
#' @param iteration_ids {numeric|character} Optional iteration ids or names (see
#'   [od_resolve_iteration_ids()]); sent as `iterationIds` in the create body. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Parsed created issue. If the issue was created but fetching it
#'   failed, a warning is raised and the result is `list(id = <internal id>)`
#'   without `number`; do not retry the creation in that case.
#' @endpoint POST /issues
#' @family issues
#' @examples
#' \dontrun{
#' od_create_issue(title = "API test", description = "From R")
#' }
#' @export
od_create_issue <- function(
  title,
  description = "",
  fields = list(),
  iteration_ids = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  project_id <- as.integer(od_resolve_project_id(conn = conn))
  title <- as.character(title)[1]
  description <- as.character(description %||% "")[1]

  base_a <- list(
    projectId = project_id,
    title = title,
    description = description
  )
  base_b <- list(
    project = list(id = project_id),
    title = title,
    description = description
  )
  if (length(fields) > 0) {
    base_a$fields <- fields
    base_b$fields <- fields
  }
  if (!is.null(iteration_ids) && length(iteration_ids) > 0) {
    ids <- as.list(od_resolve_iteration_ids(iteration_ids, conn = conn))
    base_a$iterationIds <- ids
    base_b$iterationIds <- ids
  }

  created <- .od_request_with_variants(
    method = "POST",
    endpoint = "/issues",
    body_variants = list(base_a, base_b),
    conn = conn
  )
  # OneDev answers the create POST with the new issue's internal id, not the
  # issue object. Fetch the issue so the result has the documented shape
  # (`$number` is the UI number). The issue exists at this point: if the fetch
  # fails, warn and return the id, so a caller does not retry and create a
  # duplicate.
  if (is.atomic(created) && length(created) == 1L && !is.na(created) &&
      grepl("^[0-9]+$", as.character(created))) {
    id <- as.character(created)
    created <- tryCatch(
      od_get_issue(id, conn = conn, use_internal_id = TRUE),
      error = function(e) {
        warning(
          "Issue created with internal id ", id, ", but fetching it failed: ",
          conditionMessage(e), ". Do not retry the creation.",
          call. = FALSE
        )
        list(id = as.integer(id))
      }
    )
  }
  created
}

#' Set an issue title
#'
#' Sends the raw JSON string body first (then the object form) so OneDev does
#' not accept `list(title=)` and store the JSON literal as the title.
#' Prefer UTF-8 from R; Windows `cmd` may mangle non-ASCII in CLI wrappers.
#'
#' @param issue_number {character|numeric} UI number.
#' @param title {character} New title.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issues/{issueId}/title
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_title(145, "New title")
#' }
#' @export
od_issue_set_title <- function(issue_number, title, conn = NULL) {
  title <- .od_check_text(title, "title")
  conn <- .od_conn(conn)
  issue_id <- od_resolve_issue_id(issue_number, conn = conn)
  .od_request_with_variants(
    method = "POST",
    endpoint = paste0("/issues/", issue_id, "/title"),
    # The endpoint stores the body as it arrives, so the first variant is the
    # plain text. A JSON string would be stored with literal quotes (verified
    # live); the other two are fallbacks for servers that parse the body.
    body_variants = list(
      .od_raw_text(title),
      as.character(title)[1],
      list(title = as.character(title)[1])
    ),
    conn = conn
  )
}

#' Set an issue description
#'
#' Sends the raw JSON string body first (then the object form), same rationale
#' as [od_issue_set_title()]. Prefer UTF-8 from R; Windows `cmd` may mangle
#' non-ASCII in CLI wrappers.
#'
#' @param issue_number {character|numeric} UI number.
#' @param description {character} New description (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issues/{issueId}/description
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_description(145, "Updated body")
#' }
#' @export
od_issue_set_description <- function(issue_number, description, conn = NULL) {
  description <- .od_check_text(description, "description", allow_empty = TRUE)
  conn <- .od_conn(conn)
  issue_id <- od_resolve_issue_id(issue_number, conn = conn)
  .od_request_with_variants(
    method = "POST",
    endpoint = paste0("/issues/", issue_id, "/description"),
    # Plain text first, as for the title (a JSON string is stored with literal quotes).
    body_variants = list(
      .od_raw_text(description),
      as.character(description)[1],
      list(description = as.character(description)[1])
    ),
    conn = conn
  )
}

#' Set custom issue fields
#'
#' @param issue_number {character|numeric} UI number.
#' @param fields {list} Named list of field values (installation-specific schema).
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issues/{issueId}/fields
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_fields(145, list(Priority = "Normal"))
#' }
#' @export
od_issue_set_fields <- function(issue_number, fields, conn = NULL) {
  conn <- .od_conn(conn)
  if (!is.list(fields) || is.null(names(fields)) || any(!nzchar(names(fields)))) {
    stop("`fields` must be a named list.", call. = FALSE)
  }
  issue_id <- od_resolve_issue_id(issue_number, conn = conn)
  od_request(
    method = "POST",
    endpoint = paste0("/issues/", issue_id, "/fields"),
    body = fields,
    conn = conn
  )
}

#' Transition an issue to a new state
#'
#' Tries the known body shapes (`list(state=)`, `list(transition=)`, raw
#' string) - see `project_plan.md` sec 10 and `tod issue change-state`.
#' State names are installation- and board-specific (e.g. `"Closed"` vs
#' `"Done"`); use a name that exists on the project's issue board.
#'
#' @param issue_number {character|numeric} UI number.
#' @param state {character} Target state name (e.g. `"Closed"`).
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issues/{issueId}/state-transitions
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_transition_state(145, "Closed")
#' }
#' @export
od_issue_transition_state <- function(issue_number, state, conn = NULL) {
  conn <- .od_conn(conn)
  issue_id <- od_resolve_issue_id(issue_number, conn = conn)
  state <- as.character(state)[1]
  .od_request_with_variants(
    method = "POST",
    endpoint = paste0("/issues/", issue_id, "/state-transitions"),
    body_variants = list(
      list(state = state),
      list(transition = state),
      state
    ),
    conn = conn
  )
}

#' Get comments on an issue
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `issue_number` as the internal REST id. Default: `FALSE`.
#' @return {tibble|list} A tibble of comments (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /issues/{issueId}/comments
#' @family issues
#' @examples
#' \dontrun{
#' od_get_issue_comments(145)
#' }
#' @export
od_get_issue_comments <- function(
  issue_number,
  as_tibble = NULL,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  issue_id <- .od_resolve_entity_id(
    issue_number,
    od_resolve_issue_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  payload <- od_request("GET", paste0("/issues/", issue_id, "/comments"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Add a comment to an issue
#'
#' Posts to `POST /issue-comments` with `issueId` + `content`. A body with a
#' nested `issue` object is rejected by OneDev (HTTP 400, unrecognized field
#' `issue`), so only this shape is sent.
#'
#' The documented request body (OneDev REST API help,
#' `IssueComment.CREATE_BODY`) also has an optional `userId`, the author of the
#' comment. By default it is not sent and the server uses the authenticated
#' user. A request without `userId` returned HTTP 500 on a live instance, so by
#' default the current user from [od_whoami()] is sent. If the current user
#' cannot be determined (for example a token without an identity), no
#' `userId` is sent. Pass `user` to name the author explicitly.
#'
#' Before retrying after an error, check with [od_get_issue_comments()] whether
#' the comment was created anyway, to avoid duplicates.
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param content {character} Comment body (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param user {character|numeric} Optional author: login name or numeric user
#'   id, sent as `userId`. Default: `NULL`, which uses the current user (id from
#'   `GET /users/me`, else the login name from [od_whoami()]). If the current
#'   user cannot be determined, no `userId` is sent. A `user` that is given but
#'   cannot be resolved is an error.
#' @return {list} Parsed API response.
#' @endpoint POST /issue-comments
#' @family issues
#' @examples
#' \dontrun{
#' od_add_issue_comment(145, "Looks good")
#' od_add_issue_comment(145, "Looks good", user = "alice")
#' }
#' @export
od_add_issue_comment <- function(issue_number, content, conn = NULL, user = NULL) {
  conn <- .od_conn(conn)
  issue_id <- as.integer(od_resolve_issue_id(issue_number, conn = conn))
  body <- list(
    issueId = issue_id,
    content = as.character(content)[1]
  )
  # Without an author OneDev answers HTTP 500 (verified live), so default to
  # the current user. If that cannot be determined, send no userId.
  user_id <- .od_comment_user_id(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (!is.null(user_id) && nzchar(as.character(user_id)[1])) {
    body$userId <- as.integer(user_id)
  }
  od_request(
    method = "POST",
    endpoint = "/issue-comments",
    body = body,
    conn = conn
  )
}

#' Link an issue to a pull request
#'
#' **Availability:** the OneDev instance used to verify this package does not list
#' `POST /issues/{issueId}/pull-requests` in its REST API description (`/~api/help`), so this
#' function can fail with HTTP 404 or 405 on other instances too. It is not verified
#' against a live server; such a failure carries a hint.
#'
#' Creates a link between an issue and a pull request, indicating the PR is
#' related to or closes the issue.
#'
#' @param issue_number {character|numeric} UI issue number (`145` or `"#145"`).
#' @param pull_request_number {character|numeric} UI pull request number (`42` or `"#42"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issues/{issueId}/pull-requests
#' @family issues
#' @examples
#' \dontrun{
#' od_link_issue_to_pull_request(145, 42)
#' }
#' @export
od_link_issue_to_pull_request <- function(
  issue_number,
  pull_request_number,
  conn = NULL
) {
  conn <- .od_conn(conn)
  issue_id <- as.integer(od_resolve_issue_id(issue_number, conn = conn))
  pr_id <- as.integer(od_resolve_pull_request_id(pull_request_number, conn = conn))
  .od_request_unlisted(
    method = "POST",
    endpoint = paste0("/issues/", issue_id, "/pull-requests"),
    body = list(pullRequestId = pr_id),
    conn = conn,
    request = od_request
  )
}

#' Get pull requests linked to an issue
#'
#' Retrieves all pull requests that are linked to a specific issue.
#'
#' @param issue_number {character|numeric} UI issue number (`145` or `"#145"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `issue_number` as the internal REST id. Default: `FALSE`.
#' @return {tibble|list} A tibble of linked pull requests (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /issues/{issueId}/pulls
#' @family issues
#' @examples
#' \dontrun{
#' od_get_issue_pull_requests(145)
#' }
#' @export
od_get_issue_pull_requests <- function(
  issue_number,
  as_tibble = NULL,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  issue_id <- .od_resolve_entity_id(
    issue_number,
    od_resolve_issue_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  payload <- od_request(
    "GET",
    paste0("/issues/", issue_id, "/pulls"),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Remove a link between an issue and a pull request
#'
#' **Availability:** the OneDev instance used to verify this package does not list
#' `DELETE /issues/{issueId}/pull-requests/{prId}` in its REST API description (`/~api/help`), so this
#' function can fail with HTTP 404 or 405 on other instances too. It is not verified
#' against a live server; such a failure carries a hint.
#'
#' Removes the link between an issue and a pull request.
#'
#' @param issue_number {character|numeric} UI issue number (`145` or `"#145"`).
#' @param pull_request_number {character|numeric} UI pull request number (`42` or `"#42"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint DELETE /issues/{issueId}/pull-requests/{prId}
#' @family issues
#' @examples
#' \dontrun{
#' od_unlink_issue_from_pull_request(145, 42)
#' }
#' @export
od_unlink_issue_from_pull_request <- function(
  issue_number,
  pull_request_number,
  conn = NULL
) {
  conn <- .od_conn(conn)
  issue_id <- as.integer(od_resolve_issue_id(issue_number, conn = conn))
  pr_id <- as.integer(od_resolve_pull_request_id(pull_request_number, conn = conn))
  .od_request_unlisted(
    method = "DELETE",
    endpoint = paste0("/issues/", issue_id, "/pull-requests/", pr_id),
    conn = conn,
    request = od_request
  )
}
