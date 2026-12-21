#' Query OneDev issues
#'
#' Limited to the connection project unless `project` or `all_projects` says
#' otherwise, as `tod` lists the current project.
#' An `order by ...` suffix in `query` stays outside any parentheses added for
#' filters.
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
#' @param project {character|numeric} Project path or id. Default: `NULL`, the
#'   connection project; with no project in the connection, the whole instance.
#' @param all_projects {logical} `TRUE` lists the whole instance that the token
#'   may see; issue numbers are then not unique. Default: `FALSE`.
#' @return {tibble|list} A tibble of issues (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /issues
#' @family issues
#' @examples
#' \dontrun{
#' od_query_issues(state = "Open", count = 20L)
#' od_query_issues(project = "group/my-project", state = "Open")
#' od_query_issues(query = '~GeoJSON~ order by "Number" desc')
#' }
#' @export
od_query_issues <- function(
  query = NULL,
  state = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL,
  project = NULL,
  all_projects = FALSE
) {
  conn <- .od_conn(conn)
  query <- .od_coerce_string(query)
  state <- .od_coerce_string(state)

  if (!nzchar(query) && !nzchar(state)) {
    state <- conn$default_issue_state %||% ""
  }
  state_clause <- if (nzchar(state)) {
    paste0('"State" is ', .od_quote_query_value(state))
  } else {
    ""
  }
  project_clause <- .od_list_scope(project, all_projects, "Project", conn)
  query <- .od_list_query(query, c(state_clause, project_clause))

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
#' installation-specific; [od_get_issue_field_specs()] lists what a project
#' accepts.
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
#' Posts the documented `POST /issues` body with `projectId`. Options left at
#' `NULL` are not sent, so the server applies its defaults. All input is checked
#' before the first request.
#'
#' Pass UTF-8 strings from R. On Windows, `cmd.exe` / legacy codepages may
#' corrupt non-ASCII characters in CLI wrappers; prefer calling from R
#' directly or stick to ASCII in shell-driven scripts.
#'
#' Time tracking needs a OneDev subscription; without one the server answers
#' HTTP 406 (so this part is not verified live).
#'
#' With `attachments` the issue is created through `/~api/tod/create-issue`,
#' which takes project paths and iteration names (ids are mapped back to names).
#' The reply is returned as the server sends it and is not necessarily the issue
#' object; a reply that is not an object is returned as `list(reply = ...)`.
#' `own_estimated_time` cannot be combined with `attachments`, because `tod`
#' counts it in another unit. If such a call fails, check on the server before
#' retrying, to avoid a duplicate.
#'
#' @param title {character} Issue title.
#' @param description {character} Issue description (Markdown). Default: `""`.
#' @param fields {list} Named list of custom fields (installation-specific, see
#'   [od_get_issue_field_specs()]). Give a multi-value field with a single value
#'   as `list("value")` so that it is sent as an array. Default: `list()`.
#' @param iteration_ids {numeric|character} Optional iteration ids or names (see
#'   [od_resolve_iteration_ids()]); names are looked up in the project the issue
#'   is created in. Sent as `iterationIds`. Default: `NULL`.
#' @param project {character} Optional project path or numeric id to create the
#'   issue in. Default: `NULL`, the connection project.
#' @param confidential {logical} Optional; `TRUE` creates a confidential issue.
#'   Default: `NULL`.
#' @param own_estimated_time {numeric} Optional estimated time of this issue
#'   only in **hours**, as in `tod`; fractions must be whole minutes (`1.5`).
#'   With `attachments` only whole hours. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed created issue. If the issue was created but fetching it
#'   failed, a warning is raised and the result is `list(id = <internal id>)`
#'   without `number`; do not retry the creation in that case.
#' @endpoint POST /issues
#' @endpoint GET /projects/{projectId}
#' @endpoint POST /tod/create-issue
#' @family issues
#' @examples
#' \dontrun{
#' od_create_issue(title = "API test", description = "From R")
#' od_create_issue("Rotate the key", project = "group/ops", confidential = TRUE)
#' }
#' @export
od_create_issue <- function(
  title,
  description = "",
  fields = list(),
  iteration_ids = NULL,
  conn = NULL,
  project = NULL,
  confidential = NULL,
  own_estimated_time = NULL,
  attachments = NULL
) {
  files <- .od_attachment_files(attachments)
  title <- .od_check_text(title, "title")
  description <- .od_check_text(description %||% "", "description", allow_empty = TRUE)
  fields <- .od_check_fields(fields)
  iterations <- .od_check_iterations(iteration_ids)
  if (!is.null(project)) {
    project <- .od_check_text(project, "project")
  }
  if (!is.null(confidential)) {
    confidential <- .od_check_flag(confidential, "confidential")
  }
  minutes <- NULL
  if (!is.null(own_estimated_time)) {
    minutes <- .od_estimate_minutes(own_estimated_time)
  }

  if (length(files)) {
    # tod takes hours, the REST API (probably) minutes: do not guess.
    # the tod operation takes whole hours only
    if (!is.null(minutes) && minutes %% 60L != 0L) {
      stop(
        "With `attachments`, `own_estimated_time` must be whole hours;",
        " set it afterwards with od_issue_set_own_estimated_time().",
        call. = FALSE
      )
    }
    return(.od_create_issue_with_attachments(
      title, description, fields, iterations, project, confidential,
      if (!is.null(minutes)) minutes %/% 60L, files, .od_conn(conn)
    ))
  }

  conn <- .od_conn(conn)
  project_id <- as.integer(od_resolve_project_id(project = project, conn = conn))

  body <- list(
    projectId = project_id,
    title = title,
    description = description
  )
  body$confidential <- confidential
  body$ownEstimatedTime <- minutes
  body$fields <- fields
  if (length(iterations) > 0L) {
    body$iterationIds <- as.list(od_resolve_iteration_ids(
      iterations,
      project = if (!is.null(project)) as.character(project_id),
      conn = conn
    ))
  }

  created <- od_request("POST", "/issues", body = body, conn = conn)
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

#' Create an issue with attachments through `/~api/tod/create-issue`
#' @noRd
.od_create_issue_with_attachments <- function(title, description, fields, iterations,
                                              project, confidential, hours, files, conn) {
  reserved <- c("title", "description", "iterations", "ownEstimatedTime", "confidential")
  clash <- intersect(names(fields), reserved)
  if (length(clash)) {
    stop(
      "A custom field named ", paste0("'", clash, "'", collapse = ", "),
      " cannot be sent together with `attachments`.",
      call. = FALSE
    )
  }
  # NA would be sent as a value.
  fields <- Filter(function(x) !(is.atomic(x) && all(is.na(x))), as.list(fields))

  query <- if (is.null(project)) {
    list(currentProject = .od_current_project(conn))
  } else {
    list(project = .od_project_path_of(project, conn))
  }

  data <- c(
    list(title = title),
    if (nzchar(description)) list(description = description),
    fields
  )
  if (length(iterations) > 0L) {
    data$iterations <- as.list(.od_iteration_names(iterations, project, conn))
  }
  data$confidential <- confidential
  data$ownEstimatedTime <- hours

  created <- .od_markdown_post(
    "create-issue", query = query, content_or_data = data,
    attachments = files, conn = conn
  )
  # A caller reading `$number` must not fail after the issue was created.
  if (is.null(created) || is.list(created)) created else list(reply = created)
}

#' Iteration names for iteration ids and names
#' @noRd
.od_iteration_names <- function(iterations, project, conn) {
  text <- vapply(iterations, .od_strip_hash, character(1), USE.NAMES = FALSE)
  is_id <- grepl("^[0-9]+$", text)
  if (!any(is_id)) {
    return(text)
  }
  items <- od_list_iterations(
    project = project, count = 10000L, as_tibble = FALSE, conn = conn
  )
  ids <- vapply(items, function(it) .od_id_string(it$id) %||% "", character(1))
  for (i in which(is_id)) {
    hit <- which(ids == text[[i]])
    name <- if (length(hit) == 1L) .od_coerce_string(items[[hit]]$name, trim = FALSE) else ""
    if (!nzchar(name)) {
      stop("No iteration with id ", text[[i]], " in the project.", call. = FALSE)
    }
    text[[i]] <- name
  }
  text
}

#' Set an issue title
#'
#' The text is sent unchanged: the endpoint stores the body as it arrives, so a
#' JSON string would keep literal quotes.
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
  .od_post_value(issue_number, "issue", "/title", title, conn = conn)
}

#' Set an issue description
#'
#' The text is sent unchanged, as for [od_issue_set_title()]. Prefer UTF-8 from R; Windows `cmd` may mangle
#' non-ASCII in CLI wrappers.
#'
#' With `attachments` the request goes to `/~api/tod/edit-issue`, whose reply
#' may have another shape. Leave `description` out (`NULL`) to keep the text and
#' have the files appended to it, as `tod issue edit --attach` does. `""` empties
#' the description.
#'
#' @param issue_number {character|numeric} UI number.
#' @param description {character} New description (Markdown). It replaces the old
#'   one. `NULL` (only with `attachments`) sends no description. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issues/{issueId}/description
#' @endpoint POST /tod/edit-issue
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_description(145, "Updated body")
#' # Keep the description and append a file
#' od_issue_set_description(145, attachments = "build.log")
#' }
#' @export
od_issue_set_description <- function(issue_number, description = NULL, conn = NULL, attachments = NULL) {
  files <- .od_attachment_files(attachments)
  if (!is.null(description) || !length(files)) {
    description <- .od_check_text(description, "description", allow_empty = TRUE)
  }
  conn <- .od_conn(conn)
  if (length(files)) {
    return(.od_markdown_post(
      "edit-issue",
      query = .od_tod_item_query(issue_number, "issue", conn),
      content_or_data = list(description = description),
      attachments = files,
      conn = conn
    ))
  }
  .od_post_value(issue_number, "issue", "/description", description, conn = conn)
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
#' State names are installation- and board-specific (e.g. `"Closed"` vs
#' `"Done"`); use a name that exists on the project's issue board.
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param state {character} Target state name (e.g. `"Closed"`).
#' @param comment {character} Optional comment on the state change (Markdown).
#'   `NULL` or `""` sends none. Default: `NULL`.
#' @param fields {list} Optional named list of fields to set with the
#'   transition. Give a multi-value field with a single value as
#'   `list("value")`. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /issues/{issueId}/state-transitions
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_transition_state(145, "Closed")
#' od_issue_transition_state(145, "Closed", comment = "Fixed in 1.2")
#' }
#' @export
od_issue_transition_state <- function(
  issue_number,
  state,
  conn = NULL,
  comment = NULL,
  fields = NULL
) {
  state <- .od_check_text(state, "state")
  if (!is.null(comment)) {
    comment <- .od_check_text(comment, "comment", allow_empty = TRUE)
  }
  fields <- .od_check_fields(fields)

  conn <- .od_conn(conn)
  body <- list(state = state)
  body$fields <- fields
  if (!is.null(comment) && nzchar(comment)) {
    body$comment <- comment
  }
  od_request(
    method = "POST",
    endpoint = .od_ref_path(issue_number, "issue", "/state-transitions", conn = conn),
    body = body,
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
#' cannot be determined (for example a token that may not call
#' `GET /users/me` and no `ONEDEV_USERNAME`), the comment is posted through
#' `/~api/tod/add-issue-comment` instead, where the server takes the author
#' from the token. Pass `user` to name the author explicitly.
#'
#' Before retrying after an error, check with [od_get_issue_comments()] whether
#' the comment was created anyway, to avoid duplicates.
#'
#' With `attachments` the request goes to `/~api/tod/*` instead of the REST
#' API: `user` is then an error, `content` may be `""`, and the reply may have
#' another shape.
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param content {character} Comment body (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param user {character|numeric} Optional author: login name or numeric user
#'   id, sent as `userId`. Default: `NULL`, which uses the current user (id from
#'   `GET /users/me`, else the login name from [od_whoami()]). If the current
#'   user cannot be determined, the tod operation is used (see Details). A
#'   `user` that is given but cannot be resolved is an error.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /issue-comments
#' @endpoint POST /tod/add-issue-comment
#' @family issues
#' @examples
#' \dontrun{
#' od_add_issue_comment(145, "Looks good")
#' od_add_issue_comment(145, "Looks good", user = "alice")
#' }
#' @export
od_add_issue_comment <- function(issue_number, content, conn = NULL, user = NULL, attachments = NULL) {
  files <- .od_attachment_files(attachments)
  content <- .od_check_text(content, "content", allow_empty = TRUE)
  if (length(files)) {
    return(.od_comment_with_attachments(
      "add-issue-comment", issue_number, "issue", content, user, files, conn
    ))
  }
  conn <- .od_conn(conn)
  # Without an author OneDev answers HTTP 500 (verified live), so default to
  # the current user. If that cannot be determined, post through the tod
  # operation, which takes the author from the token.
  user_id <- .od_comment_user_id(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (is.null(user_id) || !nzchar(as.character(user_id)[1])) {
    return(.od_comment_with_attachments(
      "add-issue-comment", issue_number, "issue", content, NULL, character(), conn
    ))
  }
  issue_id <- as.integer(od_resolve_issue_id(issue_number, conn = conn))
  body <- list(
    issueId = issue_id,
    content = content,
    userId = as.integer(user_id)
  )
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

#' Make an issue confidential or public
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param confidential {logical} `TRUE` or `FALSE`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /issues/{issueId}/confidential
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_confidential(145, TRUE)
#' }
#' @export
od_issue_set_confidential <- function(issue_number, confidential, conn = NULL) {
  confidential <- .od_check_flag(confidential, "confidential")
  conn <- .od_conn(conn)
  .od_post_value(issue_number, "issue", "/confidential", confidential, conn = conn)
}

#' Set the estimated time of an issue
#'
#' The REST API counts in minutes (read from the source of OneDev 17.2.11), so
#' hours are multiplied by 60. Issues read with [od_get_issue()] report
#' `ownEstimatedTime` in minutes.
#'
#' Time tracking needs a OneDev subscription; without one the server answers
#' HTTP 406 (so this part is not verified live).
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param own_estimated_time {numeric} Estimated time in **hours**, as in `tod`.
#'   Fractions must be whole minutes: `1.5` or `0.25`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /issues/{issueId}/own-estimated-time
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_own_estimated_time(145, 1.5)
#' }
#' @export
od_issue_set_own_estimated_time <- function(issue_number, own_estimated_time, conn = NULL) {
  minutes <- .od_estimate_minutes(own_estimated_time)
  conn <- .od_conn(conn)
  .od_post_value(issue_number, "issue", "/own-estimated-time", minutes, conn = conn)
}

#' Set the iterations of an issue
#'
#' Replaces all iterations of the issue; [od_add_issue_iterations()] keeps the
#' ones the issue has and adds to them.
#'
#' @param issue_number {character|numeric} UI number (`145` or `"#145"`).
#' @param iteration_ids {numeric|character} Iteration ids or names (see
#'   [od_resolve_iteration_ids()]); names are looked up in the project of the
#'   issue. `integer(0)` removes the issue from all iterations.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /issues/{issueId}/iterations
#' @family issues
#' @examples
#' \dontrun{
#' od_issue_set_iterations(145, c("Version 3.0.0", "Version 3.1.0"))
#' od_issue_set_iterations(145, integer(0))
#' }
#' @export
od_issue_set_iterations <- function(issue_number, iteration_ids, conn = NULL) {
  if (is.null(iteration_ids)) {
    stop("`iteration_ids` is required; use `integer(0)` to remove all iterations.", call. = FALSE)
  }
  iterations <- .od_check_iterations(iteration_ids)
  .od_issue_reference(issue_number)
  conn <- .od_conn(conn)

  ids <- integer(0)
  if (length(iterations) > 0L) {
    project <- NULL
    if (is.character(iterations) && !all(grepl("^[0-9]+$", iterations))) {
      ref <- .od_ref(issue_number, "issue")
      if (!is.null(ref$path)) {
        project <- ref$path
      } else if (!is.null(ref$key)) {
        project <- as.character(od_get_issue(issue_number, conn = conn)$projectId)
      }
    }
    ids <- od_resolve_iteration_ids(iterations, project = project, conn = conn)
  }
  .od_post_value(issue_number, "issue", "/iterations", ids, conn = conn, array = TRUE)
}

#' Link two issues
#'
#' Adds the target issue as `link_name` of the source issue, as `tod issue link`
#' does. The valid names come from [od_get_issue_link_names()]. Both issues may
#' be given as `145`, `"#145"`, `"group/project#145"` or `"PROJ-145"`; the
#' server resolves bare numbers in the connection project. The server changes
#' data on a `GET` here, so the request never uses the response cache.
#'
#' @param issue_number {character|numeric} Source issue.
#' @param link_name {character} Link name, e.g. `"Child Issue"`
#'   (installation-specific).
#' @param target_number {character|numeric} Target issue.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {character} Reply of the server.
#' @endpoint GET /tod/link-issues
#' @family issues
#' @examples
#' \dontrun{
#' od_link_issues(145, "Child Issue", 146)
#' }
#' @export
od_link_issues <- function(issue_number, link_name, target_number, conn = NULL) {
  .od_change_issue_link(
    "link-issues", issue_number, link_name, target_number,
    method = "GET", conn = conn
  )
}

#' Remove a link between two issues
#'
#' The counterpart of [od_link_issues()]. It is an error if the link does not
#' exist.
#'
#' @inheritParams od_link_issues
#' @return {character} Reply of the server.
#' @endpoint POST /tod/unlink-issues
#' @family issues
#' @examples
#' \dontrun{
#' od_unlink_issues(145, "Child Issue", 146)
#' }
#' @export
od_unlink_issues <- function(issue_number, link_name, target_number, conn = NULL) {
  .od_change_issue_link(
    "unlink-issues", issue_number, link_name, target_number,
    method = "POST", conn = conn
  )
}

#' Names of the issue links the server offers
#'
#' These are the values accepted as `link_name` by [od_link_issues()] and
#' [od_unlink_issues()].
#'
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {character} Link names. A reply that is not a plain list of names is
#'   returned as parsed.
#' @endpoint GET /tod/get-valid-issue-links
#' @family issues
#' @examples
#' \dontrun{
#' od_get_issue_link_names()
#' }
#' @export
od_get_issue_link_names <- function(conn = NULL) {
  reply <- .od_tod("get-valid-issue-links", conn = conn)
  is_name <- function(x) is.character(x) && length(x) == 1L
  if (is.null(reply)) {
    character(0)
  } else if (is.list(reply) && all(vapply(reply, is_name, logical(1)))) {
    as.character(unlist(reply, use.names = FALSE))
  } else {
    reply
  }
}

#' Log time spent on an issue
#'
#' Records work of the current user, as `tod issue log-work` does.
#'
#' Time tracking needs a OneDev subscription; without one the server answers
#' HTTP 406 (so this part is not verified live).
#'
#' @param issue_number {character|numeric} Issue as `145`, `"#145"`,
#'   `"group/project#145"` or `"PROJ-145"`.
#' @param hours {numeric} Time spent, a positive whole number of hours.
#' @param note {character} Optional note on the work (Markdown). Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {character} Reply of the server.
#' @endpoint POST /tod/log-work
#' @family issues
#' @examples
#' \dontrun{
#' od_log_issue_work(145, 2, "Reviewed the design")
#' }
#' @export
od_log_issue_work <- function(issue_number, hours, note = NULL, conn = NULL) {
  reference <- .od_issue_reference(issue_number)
  hours <- .od_check_whole(hours, "hours", min = 1L)
  # The endpoint always takes a text body; without a note it is empty.
  note <- if (is.null(note)) "" else .od_check_text(note, "note", allow_empty = TRUE)
  conn <- .od_conn(conn)
  .od_tod(
    "log-work",
    query = list(
      currentProject = .od_current_project(conn),
      reference = reference,
      spentHours = as.character(hours)
    ),
    body = note,
    method = "POST",
    conn = conn
  )
}

#' Create the branch of an issue on the server
#'
#' Creates the issue branch if it does not exist yet and returns its name, so
#' calling it again is safe. Nothing changes in a local checkout.
#'
#' @inheritParams od_log_issue_work
#' @return {character} Branch name.
#' @endpoint POST /tod/ensure-issue-branch
#' @family issues
#' @examples
#' \dontrun{
#' od_ensure_issue_branch(145)
#' }
#' @export
od_ensure_issue_branch <- function(issue_number, conn = NULL) {
  reference <- .od_issue_reference(issue_number)
  conn <- .od_conn(conn)
  branch <- .od_coerce_string(.od_tod(
    "ensure-issue-branch",
    query = list(
      currentProject = .od_current_project(conn),
      reference = reference
    ),
    method = "POST",
    conn = conn
  ))
  if (is.na(branch) || !nzchar(branch)) {
    stop("OneDev returned no branch name for issue ", reference, ".", call. = FALSE)
  }
  branch
}

#' Issue fields a project accepts
#'
#' The catalogue of custom fields with their types, allowed values and whether
#' they are required when an issue is created. This describes what can be
#' written; [od_get_issue_fields()] returns the values of one existing issue.
#'
#' @param project {character} Optional project path. Default: `NULL`, the
#'   connection project.
#' @param as_tibble {logical} If `TRUE`, return a tibble with one row per field
#'   and the columns `name`, `type`, `description`, `requiredOnCreate` and
#'   `enum` (list column of allowed values). Default: `FALSE`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list|tibble} Named list with one element per field, as the server
#'   describes it (`type`, `enum`, `description`, `requiredOnCreate`), or a
#'   tibble.
#' @endpoint GET /tod/get-valid-issue-fields
#' @family issues
#' @examples
#' \dontrun{
#' od_get_issue_field_specs()$Type$enum
#' od_get_issue_field_specs("group/project", as_tibble = TRUE)
#' }
#' @export
od_get_issue_field_specs <- function(project = NULL, as_tibble = FALSE, conn = NULL) {
  if (!is.null(project)) {
    project <- .od_check_text(project, "project")
  }
  as_tibble <- .od_check_flag(as_tibble, "as_tibble")
  conn <- .od_conn(conn)
  specs <- .od_tod(
    "get-valid-issue-fields",
    query = list(project = project %||% .od_current_project(conn)),
    conn = conn
  )
  if (!as_tibble) {
    return(specs %||% list())
  }
  .od_field_specs_tibble(specs)
}

# One row per field. Allowed values of a multi-value field may be nested below
# `items`, as in a JSON schema.
.od_field_specs_tibble <- function(specs) {
  specs <- as.list(specs)
  text <- function(x) as.character(x %||% NA_character_)[1]
  tibble::tibble(
    name = as.character(names(specs) %||% character(0)),
    type = vapply(unname(specs), function(x) text(x$type), character(1)),
    description = vapply(unname(specs), function(x) text(x$description), character(1)),
    requiredOnCreate = vapply(
      unname(specs),
      function(x) as.logical(x$requiredOnCreate %||% NA)[1],
      logical(1)
    ),
    enum = lapply(
      unname(specs),
      function(x) as.character(unlist(x$enum %||% x$items$enum, use.names = FALSE))
    )
  )
}

# A validated issue reference without the leading "#", as the tod operations
# take it.
.od_issue_reference <- function(x) {
  if (length(x) != 1L || is.na(x)) {
    stop("The issue reference must be a single value.", call. = FALSE)
  }
  text <- .od_strip_hash(x)
  .od_ref(text, "issue")
  text
}

# Shared by od_link_issues() and od_unlink_issues(). `link-issues` is a GET
# that changes data.
.od_change_issue_link <- function(operation, source, link_name, target, method, conn) {
  source <- .od_issue_reference(source)
  link_name <- .od_check_text(link_name, "link_name")
  target <- .od_issue_reference(target)
  conn <- .od_conn(conn)
  .od_tod(
    operation,
    query = list(
      currentProject = .od_current_project(conn),
      sourceReference = source,
      linkName = link_name,
      targetReference = target
    ),
    method = method,
    conn = conn,
    changes_data = identical(method, "GET")
  )
}

.od_check_flag <- function(x, name) {
  if (!isTRUE(x) && !isFALSE(x)) {
    stop("`", name, "` must be TRUE or FALSE.", call. = FALSE)
  }
  isTRUE(x)
}

.od_check_whole <- function(x, name, min = 0L) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x != round(x) ||
      x < min || x > .Machine$integer.max) {
    stop(
      "`", name, "` must be a single ",
      if (min > 0L) "positive" else "non-negative", " whole number.",
      call. = FALSE
    )
  }
  as.integer(x)
}

# `NULL` when there is nothing to send.
.od_check_fields <- function(fields) {
  if (length(fields) == 0L) {
    return(NULL)
  }
  keys <- names(fields)
  if (!is.list(fields) || is.null(keys) || anyNA(keys) || any(!nzchar(keys))) {
    stop("`fields` must be a named list.", call. = FALSE)
  }
  fields
}

# Iteration ids and names as one atomic vector, `integer(0)` for none.
.od_check_iterations <- function(x) {
  x <- unlist(x, use.names = FALSE)
  if (is.factor(x)) {
    x <- as.character(x)
  }
  if (length(x) == 0L) {
    return(integer(0))
  }
  valid <- if (is.numeric(x)) {
    all(is.finite(x) & x == round(x) & x > 0)
  } else {
    is.character(x) && !anyNA(x) && all(nzchar(trimws(x)))
  }
  if (!valid) {
    stop("`iteration_ids` must be iteration ids or names.", call. = FALSE)
  }
  x
}

# tod takes estimates in hours; the REST API stores minutes.
.od_estimate_minutes <- function(hours) {
  minutes <- if (is.numeric(hours) && length(hours) == 1L) hours * 60 else NA_real_
  if (is.na(minutes) || !is.finite(minutes) || minutes < 0 ||
        abs(minutes - round(minutes)) > 1e-6 || minutes > .Machine$integer.max) {
    stop(
      "`own_estimated_time` must be a number of hours (0 or more) that is a ",
      "whole number of minutes.",
      call. = FALSE
    )
  }
  as.integer(round(minutes))
}
