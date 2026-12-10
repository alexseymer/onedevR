#' Query OneDev pull requests
#'
#' Not limited to the connection project: with `project = NULL` (the default)
#' this returns the matching pull requests of the whole instance. Pass
#' `project` (path or numeric id) to add `'"Target Project" is "…"'` (verified
#' live). The field `"Project"` is rejected with HTTP 500 for pull requests.
#' An `order by ...` suffix in `query` stays outside any parentheses added for
#' filters.
#'
#' @param query {character} Raw OneDev pull-request query string (see
#'   [od_get_query_description()] with `kind = "pull_request"`). Default: `NULL`.
#' @param status {character} Optional status keyword: `"open"`, `"merged"`, or `"discarded"`
#'   (case-insensitive). Combined with `query` via `and`. Default: `NULL`.
#' @param count {integer} Maximum number of results (default `100`). OneDev returns at most 100 per request; larger values are fetched in several requests.
#' @param offset {integer} Result offset (default `0`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param project {character|numeric} Optional project path or id. Adds
#'   `'"Target Project" is "…"'`. `NULL` keeps instance-wide behaviour. Default: `NULL`.
#'
#' @return {tibble|list} A tibble of pull requests (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /pulls
#' @family pull requests
#' @examples
#' \dontrun{
#' od_query_pull_requests(status = "open", count = 10L)
#' od_query_pull_requests(project = "group/my-project", status = "open")
#' }
#' @export
od_query_pull_requests <- function(
  query = NULL,
  status = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL,
  project = NULL
) {
  conn <- .od_conn(conn)
  query <- .od_coerce_string(query)
  status <- tolower(.od_coerce_string(status))

  status_clause <- ""
  if (nzchar(status)) {
    if (!status %in% c("open", "merged", "discarded")) {
      stop(
        '`status` must be one of "open", "merged", or "discarded".',
        call. = FALSE
      )
    }
    status_clause <- status
  }
  project_clause <- .od_project_list_clause(
    project,
    criterion = "Target Project",
    conn = conn
  )
  query <- .od_list_query(query, c(status_clause, project_clause))

  payload <- .od_get_list(
    "/pulls",
    query = if (nzchar(query)) query else NULL,
    count = count,
    offset = offset,
    conn = conn,
    request = od_request
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get a single pull request by UI number
#'
#' @param pull_request_number {character|numeric} UI number (`42` or `"#42"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `pull_request_number` as the
#'   internal REST id (debugging only). Default: `FALSE`.
#' @return {list} Parsed pull request object.
#' @endpoint GET /pulls/{pullRequestId}
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request(1)
#' }
#' @export
od_get_pull_request <- function(
  pull_request_number,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  request_id <- .od_resolve_entity_id(
    pull_request_number,
    od_resolve_pull_request_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  od_request("GET", paste0("/pulls/", request_id), conn = conn)
}

#' Get comments on a pull request
#'
#' @param pull_request_number {character|numeric} UI number (`42` or `"#42"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `pull_request_number` as the
#'   internal REST id. Default: `FALSE`.
#' @return {tibble|list} A tibble of comments (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /pulls/{pullRequestId}/comments
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_comments(1)
#' }
#' @export
od_get_pull_request_comments <- function(
  pull_request_number,
  as_tibble = NULL,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  request_id <- .od_resolve_entity_id(
    pull_request_number,
    od_resolve_pull_request_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  payload <- od_request("GET", paste0("/pulls/", request_id, "/comments"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get reviews on a pull request
#'
#' @param pull_request_number {character|numeric} UI number (`42` or `"#42"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `pull_request_number` as the
#'   internal REST id. Default: `FALSE`.
#' @return {tibble|list} A tibble of reviews (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /pulls/{pullRequestId}/reviews
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_reviews(1)
#' }
#' @export
od_get_pull_request_reviews <- function(
  pull_request_number,
  as_tibble = NULL,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  request_id <- .od_resolve_entity_id(
    pull_request_number,
    od_resolve_pull_request_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  payload <- od_request("GET", paste0("/pulls/", request_id, "/reviews"), conn = conn)
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Create a pull request
#'
#' @param title {character} PR title.
#' @param source_branch {character} Source branch name.
#' @param target_branch {character} Target branch name (default `"main"`). Default: `"main"`.
#' @param description {character} Optional Markdown description. Default: `""`.
#' @param source_project {character} Optional source project path/id; defaults to the
#'   connection project. Default: `NULL`.
#' @param target_project {character} Optional target project path/id; defaults to
#'   `source_project`. Default: `NULL`.
#' @param reviewer_ids {numeric} Optional numeric user ids. Default: `NULL`.
#' @param assignee_ids {numeric} Optional numeric user ids. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed created PR, or `NULL` if the server returns an empty body.
#' @endpoint POST /pulls
#' @family pull requests
#' @examples
#' \dontrun{
#' od_create_pull_request("Title", source_branch = "feature", target_branch = "main")
#' }
#' @export
od_create_pull_request <- function(
  title,
  source_branch,
  target_branch = "main",
  description = "",
  source_project = NULL,
  target_project = NULL,
  reviewer_ids = NULL,
  assignee_ids = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  source_project_id <- as.integer(
    od_resolve_project_id(project = source_project, conn = conn)
  )
  target_project_id <- if (is.null(target_project)) {
    source_project_id
  } else {
    as.integer(od_resolve_project_id(project = target_project, conn = conn))
  }

  body <- list(
    targetProjectId = target_project_id,
    sourceProjectId = source_project_id,
    targetBranch = as.character(target_branch)[1],
    sourceBranch = as.character(source_branch)[1],
    title = as.character(title)[1],
    description = as.character(description %||% "")[1]
  )
  if (!is.null(reviewer_ids) && length(reviewer_ids) > 0) {
    body$reviewerIds <- as.list(as.integer(reviewer_ids))
  }
  if (!is.null(assignee_ids) && length(assignee_ids) > 0) {
    body$assigneeIds <- as.list(as.integer(assignee_ids))
  }

  od_request(method = "POST", endpoint = "/pulls", body = body, conn = conn)
}

#' Add a comment to a pull request
#'
#' Posts to `POST /pull-request-comments` with `requestId`, `content` and
#' `userId`. Without an author OneDev answers HTTP 500 (verified live, as for
#' issue comments), so the current user is sent by default.
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param content {character} Comment body (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param user {character|numeric} Optional author: login name or numeric user
#'   id, sent as `userId`. Default: `NULL`, which uses the current user. If the
#'   current user cannot be determined, no `userId` is sent. A `user` that is
#'   given but cannot be resolved is an error.
#' @return {list} Parsed API response.
#' @endpoint POST /pull-request-comments
#' @family pull requests
#' @examples
#' \dontrun{
#' od_add_pull_request_comment(1, "LGTM")
#' }
#' @export
od_add_pull_request_comment <- function(pull_request_number, content, conn = NULL, user = NULL) {
  conn <- .od_conn(conn)
  request_id <- as.integer(od_resolve_pull_request_id(pull_request_number, conn = conn))
  body <- list(
    requestId = request_id,
    content = as.character(content)[1]
  )
  user_id <- .od_comment_user_id(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (!is.null(user_id) && nzchar(as.character(user_id)[1])) {
    body$userId <- as.integer(user_id)
  }
  od_request(
    method = "POST",
    endpoint = "/pull-request-comments",
    body = body,
    conn = conn
  )
}

#' `currentProject` and `reference` of a pull request for `/~api/tod/*`
#'
#' The server resolves the reference itself; it is only checked for its form.
#' @noRd
.od_pr_tod_query <- function(pull_request_number, conn) {
  if (length(pull_request_number) != 1L || is.na(pull_request_number)) {
    stop("`pull_request_number` must be a single pull request reference.", call. = FALSE)
  }
  .od_ref(pull_request_number, "pull request")
  list(
    currentProject = .od_current_project(conn),
    reference = .od_strip_hash(pull_request_number)
  )
}

#' Id of the pull request update that a review applies to
#'
#' With `update_id = NULL` the `latestUpdateId` of the pull request. A given
#' `update_id` must be an update of that pull request, so that a review never
#' lands on another one.
#' @noRd
.od_pr_update_id <- function(pull_request_number, update_id, conn) {
  if (is.null(update_id)) {
    # changes_data = TRUE keeps the answer out of the response cache: a cached
    # latestUpdateId would review an outdated revision.
    pr <- .od_tod(
      "get-pull-request",
      query = .od_pr_tod_query(pull_request_number, conn),
      conn = conn,
      changes_data = TRUE
    )
    id <- if (is.list(pr)) .od_id_string(pr$latestUpdateId) else NULL
    if (is.null(id)) {
      stop(
        "OneDev did not report a latestUpdateId for pull request ",
        .od_strip_hash(pull_request_number), "; nothing was sent.",
        call. = FALSE
      )
    }
    return(id)
  }

  id <- .od_id_string(update_id)
  if (is.null(id)) {
    stop("`update_id` must be a positive whole number.", call. = FALSE)
  }
  updates <- od_request("GET", .od_ref_path(pull_request_number, "pull", "/updates", conn = conn), conn = conn)
  known <- vapply(
    .od_normalize_collection(updates),
    function(u) .od_id_string(u$id) %||% "",
    character(1)
  )
  if (!id %in% known) {
    stop(
      "Update ", id, " does not belong to pull request ",
      .od_strip_hash(pull_request_number), "; nothing was sent.",
      call. = FALSE
    )
  }
  id
}

#' Shared body of approve and request-for-changes
#' @noRd
.od_review_pull_request <- function(pull_request_number, action, summary, update_id, conn) {
  body <- if (!is.null(summary)) .od_raw_text(.od_check_text(summary, "summary"))
  conn <- .od_conn(conn)
  id <- .od_pr_update_id(pull_request_number, update_id, conn)
  od_request("POST", paste0("/pulls/", id, "/", action), body = body, conn = conn)
}

#' Approve a pull request
#'
#' OneDev takes a review for one *update* (revision) of a pull request, not for
#' the pull request: the path holds the update id. By default the latest update
#' is looked up. To approve exactly the revision you have read, record the
#' `latestUpdateId` before reading it and pass it as `update_id`; otherwise
#' commits pushed in the meantime are approved too.
#'
#' @param pull_request_number {character|numeric} UI number or reference
#'   (`42`, `"#42"`, `"group/project#42"`, `"PROJ-42"`).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param summary {character} Optional review summary (Markdown). Default: `NULL`.
#' @param update_id {character|numeric} Optional id of the reviewed update. It
#'   must belong to this pull request. Default: `NULL` (the latest update).
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint GET /tod/get-pull-request
#' @endpoint GET /pulls/{requestId}/updates
#' @endpoint POST /pulls/{updateId}/approve
#' @family pull requests
#' @examples
#' \dontrun{
#' od_approve_pull_request(1, summary = "Looks good.")
#' }
#' @export
od_approve_pull_request <- function(pull_request_number, conn = NULL, summary = NULL, update_id = NULL) {
  .od_review_pull_request(pull_request_number, "approve", summary, update_id, conn)
}

#' Request changes on a pull request
#'
#' Like [od_approve_pull_request()], this applies to one update (revision) of
#' the pull request.
#'
#' @inheritParams od_approve_pull_request
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint GET /tod/get-pull-request
#' @endpoint GET /pulls/{requestId}/updates
#' @endpoint POST /pulls/{updateId}/request-for-changes
#' @family pull requests
#' @examples
#' \dontrun{
#' od_request_pull_request_changes(1, summary = "Please add a test.")
#' }
#' @export
od_request_pull_request_changes <- function(pull_request_number, conn = NULL, summary = NULL, update_id = NULL) {
  .od_review_pull_request(pull_request_number, "request-for-changes", summary, update_id, conn)
}

#' Merge a pull request
#'
#' HTTP 406 with a merge-conflicts message means the source branch has diverged
#' from the target: rebase (or merge) the source onto the target and retry.
#' That response is expected server behavior, not a client bug.
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param commit_message {character} Optional merge commit message; the server
#'   validates it (see [od_get_pull_request_commit_requirement()]). Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/merge
#' @family pull requests
#' @examples
#' \dontrun{
#' od_merge_pull_request(1, commit_message = "feat: add glow ring")
#' }
#' @export
od_merge_pull_request <- function(pull_request_number, conn = NULL, commit_message = NULL) {
  body <- if (!is.null(commit_message)) {
    .od_raw_text(.od_check_text(commit_message, "commit_message"))
  }
  conn <- .od_conn(conn)
  path <- .od_ref_path(pull_request_number, "pull", "/merge", conn = conn)
  od_request("POST", path, body = body, conn = conn)
}

#' Discard a pull request
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param comment {character} Optional comment explaining the discard
#'   (Markdown). Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/discard
#' @family pull requests
#' @examples
#' \dontrun{
#' od_discard_pull_request(1, comment = "Superseded.")
#' }
#' @export
od_discard_pull_request <- function(pull_request_number, conn = NULL, comment = NULL) {
  body <- if (!is.null(comment)) .od_raw_text(.od_check_text(comment, "comment"))
  conn <- .od_conn(conn)
  path <- .od_ref_path(pull_request_number, "pull", "/discard", conn = conn)
  od_request("POST", path, body = body, conn = conn)
}

#' Set a pull request title
#'
#' Calls `POST /pulls/{requestId}/title`. The text is sent unchanged, as for
#' [od_issue_set_title()].
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param title {character} New title.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/title
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_title(109, "feat: glow ring for the selected tile")
#' }
#' @export
od_pull_request_set_title <- function(pull_request_number, title, conn = NULL) {
  title <- .od_check_text(title, "title")
  conn <- .od_conn(conn)
  .od_post_value(pull_request_number, "pull", "/title", title, conn = conn)
}

#' Set a pull request description
#'
#' Calls `POST /pulls/{requestId}/description` with the text unchanged.
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param description {character} New description (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/description
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_description(109, "Updated body")
#' }
#' @export
od_pull_request_set_description <- function(pull_request_number, description, conn = NULL) {
  description <- .od_check_text(description, "description", allow_empty = TRUE)
  conn <- .od_conn(conn)
  .od_post_value(pull_request_number, "pull", "/description", description, conn = conn)
}

#' Get the issues a pull request fixes
#'
#' Calls `GET /pulls/{requestId}/fixed-issue-ids`: the ids of the issues that
#' the pull request fixes (for example through `fixes #12` in a commit message).
#' The result holds internal issue ids, not UI numbers; use
#' `od_get_issue(id, use_internal_id = TRUE)` for details.
#'
#' @param pull_request_number {character|numeric} UI pull request number (`42` or `"#42"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble with the column `id`. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `pull_request_number` as the internal REST id. Default: `FALSE`.
#' @return {tibble|list} A tibble with the column `id` (default), or a list of ids when `as_tibble = FALSE`.
#' @endpoint GET /pulls/{requestId}/fixed-issue-ids
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_issues(42)
#' }
#' @export
od_get_pull_request_issues <- function(
  pull_request_number,
  as_tibble = NULL,
  conn = NULL,
  use_internal_id = FALSE
) {
  conn <- .od_conn(conn)
  pr_id <- .od_resolve_entity_id(
    pull_request_number,
    od_resolve_pull_request_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  payload <- od_request(
    "GET",
    paste0("/pulls/", pr_id, "/fixed-issue-ids"),
    conn = conn
  )
  ids <- as.list(as.integer(unlist(payload, use.names = FALSE)))
  if (!.od_as_tibble_default(as_tibble)) {
    return(ids)
  }
  tibble::tibble(id = as.integer(unlist(ids, use.names = FALSE)))
}

#' Add or remove an assignee or reviewer
#' @noRd
.od_pull_request_member <- function(pull_request_number, role, method, user, conn) {
  # NA would otherwise be looked up as the login "NA".
  checked <- .od_check_text(user, "user")
  user <- if (is.numeric(user)) .od_strip_hash(user) else checked
  conn <- .od_conn(conn)
  user_id <- .od_id_string(od_resolve_user_id(user, conn = conn))
  if (is.null(user_id)) {
    stop("Could not resolve OneDev user id for '", user, "'.", call. = FALSE)
  }
  path <- .od_ref_path(pull_request_number, "pull", paste0("/", role, "/", user_id), conn = conn)
  od_request(method, path, conn = conn)
}

#' Add or remove pull request assignees and reviewers
#'
#' Each call changes one user and leaves the others alone. `tod pr edit
#' --assignee` replaces the whole set of assignees; to do that, add the new
#' ones and remove the old ones.
#'
#' @param pull_request_number {character|numeric} UI number (`42` or `"#42"`).
#' @param user {character|numeric} Login name or numeric user id. A text of
#'   digits is taken as an id.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/assignees/{userId}
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_add_assignee(42, "alice")
#' od_pull_request_remove_assignee(42, "alice")
#' od_pull_request_add_reviewer(42, "bob")
#' od_pull_request_remove_reviewer(42, "bob")
#' }
#' @export
od_pull_request_add_assignee <- function(pull_request_number, user, conn = NULL) {
  .od_pull_request_member(pull_request_number, "assignees", "POST", user, conn)
}

#' @rdname od_pull_request_add_assignee
#' @endpoint DELETE /pulls/{requestId}/assignees/{userId}
#' @export
od_pull_request_remove_assignee <- function(pull_request_number, user, conn = NULL) {
  .od_pull_request_member(pull_request_number, "assignees", "DELETE", user, conn)
}

#' @rdname od_pull_request_add_assignee
#' @endpoint POST /pulls/{requestId}/reviewers/{userId}
#' @export
od_pull_request_add_reviewer <- function(pull_request_number, user, conn = NULL) {
  .od_pull_request_member(pull_request_number, "reviewers", "POST", user, conn)
}

#' @rdname od_pull_request_add_assignee
#' @endpoint DELETE /pulls/{requestId}/reviewers/{userId}
#' @export
od_pull_request_remove_reviewer <- function(pull_request_number, user, conn = NULL) {
  .od_pull_request_member(pull_request_number, "reviewers", "DELETE", user, conn)
}

#' Get the builds of a pull request
#'
#' Calls `GET /~api/tod/get-pull-request-builds`, as `tod pr get-builds` does.
#' The REST endpoint `current-builds` is limited to the current builds.
#'
#' @param pull_request_number {character|numeric} UI number or reference
#'   (`42`, `"#42"`, `"group/project#42"`, `"PROJ-42"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {tibble|list} A tibble of builds (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /tod/get-pull-request-builds
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_builds(42)
#' }
#' @export
od_get_pull_request_builds <- function(pull_request_number, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  payload <- .od_tod(
    "get-pull-request-builds",
    query = .od_pr_tod_query(pull_request_number, conn),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' A plain-text tod reply as one string, `""` if empty
#' @noRd
.od_text_reply <- function(x) {
  paste(as.character(unlist(x)), collapse = "\n")
}

#' Requirement texts that depend on the branches of a future pull request
#' @noRd
.od_new_pr_requirement <- function(operation, source_branch, target_branch,
                                   source_project, target_project, conn) {
  optional <- function(x, name) if (is.null(x)) "" else .od_check_text(x, name)
  source_branch <- .od_check_text(source_branch, "source_branch")
  target_branch <- optional(target_branch, "target_branch")
  source_project <- optional(source_project, "source_project")
  target_project <- optional(target_project, "target_project")
  conn <- .od_conn(conn)
  # .od_tod() drops the empty values, so the server applies its defaults.
  .od_text_reply(.od_tod(
    operation,
    query = list(
      sourceProject = source_project,
      targetProject = target_project,
      currentProject = .od_current_project(conn),
      sourceBranch = source_branch,
      targetBranch = target_branch
    ),
    conn = conn
  ))
}

#' Get the requirements for pull request texts
#'
#' What the server expects of the title and description, or of the merge commit
#' message, of a pull request from `source_branch` to `target_branch`.
#'
#' @param source_branch {character} Source branch.
#' @param target_branch {character} Optional target branch; the server uses the
#'   default branch of the target project. Default: `NULL`.
#' @param source_project {character} Optional source project path; defaults to
#'   the connection project. Default: `NULL`.
#' @param target_project {character} Optional target project path; the server
#'   chooses the forked-from project or the source project. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {character} The requirement text, `""` if there is none.
#' @endpoint GET /tod/get-pull-request-title-and-description-requirement
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_description_requirement("feature", "main")
#' od_get_pull_request_commit_requirement("feature", "main")
#' }
#' @export
od_get_pull_request_description_requirement <- function(
  source_branch,
  target_branch = NULL,
  source_project = NULL,
  target_project = NULL,
  conn = NULL
) {
  .od_new_pr_requirement(
    "get-pull-request-title-and-description-requirement",
    source_branch, target_branch, source_project, target_project, conn
  )
}

#' @rdname od_get_pull_request_description_requirement
#' @endpoint GET /tod/get-pull-request-commit-message-requirement
#' @export
od_get_pull_request_commit_requirement <- function(
  source_branch,
  target_branch = NULL,
  source_project = NULL,
  target_project = NULL,
  conn = NULL
) {
  .od_new_pr_requirement(
    "get-pull-request-commit-message-requirement",
    source_branch, target_branch, source_project, target_project, conn
  )
}

#' Get the commit message requirement of a branch
#'
#' @param branch {character} Branch name.
#' @param project {character} Optional project path; defaults to the connection
#'   project. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {character} The requirement text, `""` if there is none.
#' @endpoint GET /tod/get-commit-message-requirement
#' @family repository
#' @examples
#' \dontrun{
#' od_get_commit_message_requirement("main")
#' }
#' @export
od_get_commit_message_requirement <- function(branch, project = NULL, conn = NULL) {
  branch <- .od_check_text(branch, "branch")
  if (!is.null(project)) {
    project <- .od_check_text(project, "project")
  }
  conn <- .od_conn(conn)
  .od_text_reply(.od_tod(
    "get-commit-message-requirement",
    query = list(project = project %||% .od_current_project(conn), branch = branch),
    conn = conn
  ))
}
