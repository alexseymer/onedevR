#' Query OneDev pull requests
#'
#' Limited to the connection project unless `project` or `all_projects` says
#' otherwise, as `tod` lists the current project.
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
#' @param project {character|numeric} Project path or id. Default: `NULL`, the
#'   connection project; with no project in the connection, the whole instance.
#' @param all_projects {logical} `TRUE` lists the whole instance that the token
#'   may see; issue numbers are then not unique. Default: `FALSE`.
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
  project = NULL,
  all_projects = FALSE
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
  project_clause <- .od_list_scope(project, all_projects, "Target Project", conn)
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
#' Labels are added after the pull request is created, one request each. If that
#' fails, a warning names the pull request and the labels; do not create it
#' again, add them with [od_pull_request_add_label()].
#'
#' With `attachments` the pull request is created, labels included, through
#' `/~api/tod/create-pull-request`. That takes project paths and login names, so
#' numeric project and user ids are looked up first. If such a call fails, check
#' on the server before retrying.
#'
#' @param title {character} PR title.
#' @param source_branch {character} Source branch name.
#' @param target_branch {character} Target branch. Default: `NULL`, the default
#'   branch of the target project, as in `tod`.
#' @param description {character} Optional Markdown description. Default: `""`.
#' @param source_project {character} Optional source project path/id; defaults to the
#'   connection project. Default: `NULL`.
#' @param target_project {character} Optional target project path/id. Default:
#'   `NULL`, as in `tod`: the project `source_project` was forked from, or
#'   `source_project` itself if it is no fork. If that cannot be determined,
#'   nothing is created. A pull request from a fork is numbered in its target,
#'   so refer to it as `"parent/project#42"` from a fork connection.
#' @param reviewer_ids {character|numeric} Reviewers: login names or user ids.
#'   Default: `NULL`.
#' @param assignee_ids {character|numeric} Assignees: login names or user ids.
#'   Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param labels {character} Optional label names (see [od_get_valid_labels()]).
#'   Default: `NULL`.
#' @param merge_strategy {character} Optional: `"CREATE_MERGE_COMMIT"`,
#'   `"CREATE_MERGE_COMMIT_IF_NECESSARY"`, `"SQUASH_SOURCE_BRANCH_COMMITS"` or
#'   `"REBASE_SOURCE_BRANCH_COMMITS"`. Default: `NULL`, the project's default.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} The created pull request (`$number` is the UI number). If it
#'   was created but fetching it failed, a warning is raised and the result is
#'   `list(id = <internal id>)` without `number`; do not retry the creation.
#'   `NULL` if the server returns an empty body. With `attachments`, a reply
#'   that is neither an object nor an id is returned as `list(reply = ...)`.
#' @endpoint GET /label-specs
#' @endpoint POST /pulls
#' @endpoint POST /pull-request-labels
#' @endpoint GET /pulls/{pullRequestId}
#' @endpoint GET /projects/{projectId}
#' @endpoint GET /users/{userId}
#' @endpoint POST /tod/create-pull-request
#' @family pull requests
#' @examples
#' \dontrun{
#' od_create_pull_request("Title", source_branch = "feature", target_branch = "main")
#' }
#' @export
od_create_pull_request <- function(
  title,
  source_branch,
  target_branch = NULL,
  description = "",
  source_project = NULL,
  target_project = NULL,
  reviewer_ids = NULL,
  assignee_ids = NULL,
  conn = NULL,
  labels = NULL,
  merge_strategy = NULL,
  attachments = NULL
) {
  files <- .od_attachment_files(attachments)
  labels <- .od_check_labels(labels)
  if (!is.null(merge_strategy)) {
    merge_strategy <- .od_check_merge_strategy(merge_strategy)
  }
  if (!is.null(target_project)) {
    # "" would otherwise mean the connection project
    target_project <- .od_check_text(target_project, "target_project")
  }
  conn <- .od_conn(conn)
  source_branch <- .od_check_text(source_branch, "source_branch")
  if (is.null(target_project)) {
    target_project <- .od_default_target_project(source_project, conn)
  }
  if (is.null(target_branch)) {
    # as tod: the default branch of the target project
    target_branch <- od_get_default_branch(project = target_project, conn = conn)
    if (is.null(target_branch)) {
      stop("The target project has no default branch; give `target_branch`.", call. = FALSE)
    }
  }
  target_branch <- .od_check_text(target_branch, "target_branch")
  if (length(files)) {
    return(.od_create_pr_with_attachments(
      title, source_branch, target_branch, description, source_project,
      target_project, reviewer_ids, assignee_ids, labels, merge_strategy,
      files, conn
    ))
  }
  # Before creating anything, so that an unknown label creates no pull request.
  spec_ids <- .od_label_spec_ids(labels, conn)
  source_project_id <- as.integer(
    od_resolve_project_id(project = source_project, conn = conn)
  )
  target_project_id <- as.integer(
    od_resolve_project_id(project = target_project, conn = conn)
  )

  body <- list(
    targetProjectId = target_project_id,
    sourceProjectId = source_project_id,
    targetBranch = as.character(target_branch)[1],
    sourceBranch = as.character(source_branch)[1],
    title = as.character(title)[1],
    description = as.character(description %||% "")[1]
  )
  if (length(reviewer_ids) > 0) {
    body$reviewerIds <- as.list(.od_user_ids(reviewer_ids, conn))
  }
  if (length(assignee_ids) > 0) {
    body$assigneeIds <- as.list(.od_user_ids(assignee_ids, conn))
  }

  body$mergeStrategy <- merge_strategy

  created <- od_request(method = "POST", endpoint = "/pulls", body = body, conn = conn)
  if (length(spec_ids)) {
    .od_label_new_pull_request(created, spec_ids, conn)
  }
  .od_created_pull_request(created, conn)
}

#' Id of the project a pull request from `source_project` targets by default
#'
#' As `tod`: the project the source was forked from, else the source itself.
#' A reply that is not clearly that project is an error, as guessing would
#' create the pull request in the wrong place.
#' @noRd
.od_default_target_project <- function(source_project, conn) {
  source_id <- od_resolve_project_id(project = source_project, conn = conn)
  project <- od_request("GET", paste0("/projects/", source_id), conn = conn)
  parent_id <- NULL
  known <- is.list(project) && identical(.od_id_string(project$id), .od_id_string(source_id))
  if (known) {
    if (is.null(project$forkedFromId)) {
      return(source_id)
    }
    parent_id <- .od_id_string(project$forkedFromId)
  }
  if (is.null(parent_id)) {
    stop(
      "Could not determine whether OneDev project ", source_id,
      " is a fork; give `target_project`.",
      call. = FALSE
    )
  }
  parent_id
}

#' @noRd
.od_check_merge_strategy <- function(x) {
  strategies <- c(
    "CREATE_MERGE_COMMIT", "CREATE_MERGE_COMMIT_IF_NECESSARY",
    "SQUASH_SOURCE_BRANCH_COMMITS", "REBASE_SOURCE_BRANCH_COMMITS"
  )
  if (!is.character(x) || length(x) != 1L || !x %in% strategies) {
    stop(
      "`merge_strategy` must be one of ", paste0('"', strategies, '"', collapse = ", "), ".",
      call. = FALSE
    )
  }
  x
}

#' Unique label names, `character()` for none
#' @noRd
.od_check_labels <- function(labels) {
  if (!length(labels)) {
    return(character())
  }
  if (!is.character(labels) || anyNA(labels) || !all(nzchar(trimws(labels)))) {
    stop("`labels` must be a character vector of label names.", call. = FALSE)
  }
  unique(unname(labels))
}

#' All label specs of the server
#' @noRd
.od_label_specs <- function(conn) {
  .od_normalize_collection(
    .od_get_list("/label-specs", count = 10000L, conn = conn, request = od_request)
  )
}

#' Label spec ids for label names, named by the label name
#'
#' Names match exactly. An unknown name is an error.
#' @noRd
.od_label_spec_ids <- function(labels, conn) {
  if (!length(labels)) {
    return(character())
  }
  specs <- .od_label_specs(conn)
  known <- vapply(specs, function(s) .od_coerce_string(s$name, trim = FALSE), character(1))
  ids <- vapply(labels, function(label) {
    hit <- which(known == label)
    id <- if (length(hit) == 1L) .od_id_string(specs[[hit]]$id)
    if (is.null(id)) {
      stop(
        "Unknown label '", label, "'. Labels of this server: ",
        if (length(known)) paste0("'", known, "'", collapse = ", ") else "none", ".",
        call. = FALSE
      )
    }
    id
  }, character(1))
  ids
}

#' `POST /pull-request-labels`
#' @noRd
.od_post_pull_request_label <- function(request_id, spec_id, conn) {
  od_request(
    "POST",
    "/pull-request-labels",
    body = list(requestId = as.numeric(request_id), specId = as.numeric(spec_id)),
    conn = conn
  )
}

#' Label a pull request that was just created
#'
#' Never fails: the pull request exists, so an error would invite a retry that
#' creates a duplicate.
#' @noRd
.od_label_new_pull_request <- function(created, spec_ids, conn) {
  id <- .od_id_string(if (is.list(created)) created$id else created)
  if (is.null(id)) {
    warning(
      "The pull request was created, but OneDev returned no id for it, so these",
      " labels were not added: ", paste(names(spec_ids), collapse = ", "),
      ". Do not retry the creation.",
      call. = FALSE
    )
    return(invisible())
  }
  failed <- character()
  for (label in names(spec_ids)) {
    reason <- tryCatch(
      {
        .od_post_pull_request_label(id, spec_ids[[label]], conn)
        NULL
      },
      error = conditionMessage
    )
    if (!is.null(reason)) {
      failed <- c(failed, paste0("'", label, "' (", reason, ")"))
    }
  }
  if (length(failed)) {
    number <- tryCatch(
      .od_id_string(od_request("GET", paste0("/pulls/", id), conn = conn)$number),
      error = function(e) NULL
    )
    warning(
      "Pull request ", if (is.null(number)) paste0("with internal id ", id) else paste0("#", number),
      " was created, but these labels could not be added: ",
      paste(failed, collapse = "; "), ". Do not retry the creation.",
      call. = FALSE
    )
  }
  invisible()
}

#' The pull request behind the reply of a create request
#'
#' `POST /pulls` answers with the internal id, which looks like a number but is
#' not the UI number: passed on to another function it would name another pull
#' request. Fetch the pull request instead. Never fails, as it exists by now.
#'
#' @param created Reply of the create request; anything but a single whole
#'   number is returned unchanged.
#' @param conn Connection list.
#' @param title If given, the title the fetched pull request must have; for a
#'   reply that is not documented to be the internal id.
#' @noRd
.od_created_pull_request <- function(created, conn, title = NULL) {
  id <- if (is.atomic(created)) .od_id_string(created)
  if (is.null(id)) {
    return(created)
  }
  tryCatch(
    {
      pr <- od_get_pull_request(id, conn = conn, use_internal_id = TRUE)
      if (!is.null(title) &&
            !identical(trimws(.od_coerce_string(pr$title)), trimws(title))) {
        stop("the pull request with that id has another title", call. = FALSE)
      }
      pr
    },
    error = function(e) {
      warning(
        "Pull request created with internal id ", id, ", but fetching it failed: ",
        conditionMessage(e), ". Do not retry the creation.",
        call. = FALSE
      )
      list(id = as.integer(id))
    }
  )
}

#' Path of a project given as path or numeric id, `NULL` for the connection project
#' @noRd
.od_project_path_of <- function(project, conn) {
  project <- .od_coerce_string(project)
  if (!nzchar(project)) {
    return(.od_current_project(conn))
  }
  if (!grepl("^[0-9]+$", project)) {
    return(project)
  }
  path <- .od_coerce_string(od_request("GET", paste0("/projects/", project), conn = conn)$path)
  if (!nzchar(path)) {
    stop("Could not determine the path of OneDev project ", project, ".", call. = FALSE)
  }
  path
}

#' Login name of a numeric user id
#' @noRd
# Login names and ids, as tod takes names
.od_user_ids <- function(users, conn) {
  vapply(as.list(users), function(u) {
    .od_check_scalar(u, "user")
    as.integer(od_resolve_user_id(if (is.numeric(u)) .od_strip_hash(u) else u, conn = conn))
  }, integer(1))
}

.od_user_login <- function(user_id, conn) {
  if (is.character(user_id) && !grepl("^[0-9]+$", user_id)) {
    return(.od_check_text(user_id, "user"))
  }
  id <- .od_id_string(user_id)
  if (is.null(id)) {
    stop("User ids must be positive whole numbers.", call. = FALSE)
  }
  login <- .od_coerce_string(od_get_user(id, conn = conn, use_internal_id = TRUE)$name)
  if (!nzchar(login)) {
    stop("Could not determine the login name of OneDev user ", id, ".", call. = FALSE)
  }
  login
}

#' Create a pull request with attachments through `/~api/tod/create-pull-request`
#' @noRd
.od_create_pr_with_attachments <- function(title, source_branch, target_branch, description,
                                           source_project, target_project, reviewer_ids,
                                           assignee_ids, labels, merge_strategy, files, conn) {
  logins <- function(ids) {
    if (length(ids)) as.list(unname(vapply(ids, .od_user_login, character(1), conn = conn)))
  }
  source_path <- .od_project_path_of(source_project, conn)
  target_path <- .od_project_path_of(target_project, conn)
  description <- as.character(description %||% "")[1]
  data <- list(
    title = as.character(title)[1],
    sourceBranch = as.character(source_branch)[1],
    targetBranch = as.character(target_branch)[1],
    description = if (nzchar(description)) description,
    mergeStrategy = merge_strategy,
    assignees = logins(assignee_ids),
    reviewers = logins(reviewer_ids),
    labels = if (length(labels)) as.list(labels)
  )
  created <- .od_markdown_post(
    "create-pull-request",
    query = list(
      sourceProject = source_path,
      targetProject = target_path,
      currentProject = source_path
    ),
    content_or_data = data,
    attachments = files,
    conn = conn
  )
  pr <- .od_created_pull_request(created, conn, title = data$title)
  # A caller reading `$number` must not fail after the pull request was created.
  if (is.null(pr) || is.list(pr)) pr else list(reply = pr)
}

#' Add a comment to a pull request
#'
#' Posts to `POST /pull-request-comments` with `requestId`, `content` and
#' `userId`. Without an author OneDev answers HTTP 500 (verified live, as for
#' issue comments), so the current user is sent by default. If the current
#' user cannot be determined, the comment is posted through
#' `/~api/tod/add-pull-request-comment`, where the server takes the author
#' from the token.
#'
#' With `attachments` the request goes to `/~api/tod/*` instead of the REST
#' API: `user` is then an error, `content` may be `""`, and the reply may have
#' another shape.
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param content {character} Comment body (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param user {character|numeric} Optional author: login name or numeric user
#'   id, sent as `userId`. Default: `NULL`, which uses the current user. If the
#'   current user cannot be determined, the tod operation is used (see
#'   Details). A `user` that is given but cannot be resolved is an error.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /pull-request-comments
#' @endpoint POST /tod/add-pull-request-comment
#' @family pull requests
#' @examples
#' \dontrun{
#' od_add_pull_request_comment(1, "LGTM")
#' }
#' @export
od_add_pull_request_comment <- function(pull_request_number, content, conn = NULL, user = NULL,
                                        attachments = NULL) {
  files <- .od_attachment_files(attachments)
  content <- .od_check_text(content, "content", allow_empty = TRUE)
  if (length(files)) {
    return(.od_comment_with_attachments(
      "add-pull-request-comment", pull_request_number, "pull request",
      content, user, files, conn
    ))
  }
  conn <- .od_conn(conn)
  # Without userId the REST call fails with HTTP 500; tod takes the author
  # from the token.
  user_id <- .od_comment_user_id(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (is.null(user_id) || !nzchar(as.character(user_id)[1])) {
    return(.od_comment_with_attachments(
      "add-pull-request-comment", pull_request_number, "pull request",
      content, NULL, character(), conn
    ))
  }
  request_id <- as.integer(od_resolve_pull_request_id(pull_request_number, conn = conn))
  body <- list(
    requestId = request_id,
    content = content,
    userId = as.integer(user_id)
  )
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
.od_review_pull_request <- function(pull_request_number, action, operation, summary,
                                    update_id, attachments, conn) {
  files <- .od_attachment_files(attachments)
  body <- if (!is.null(summary)) {
    .od_raw_text(.od_check_text(summary, "summary", allow_empty = length(files) > 0L))
  }
  conn <- .od_conn(conn)
  id <- .od_pr_update_id(pull_request_number, update_id, conn)
  if (length(files)) {
    return(.od_markdown_post(
      operation, query = list(updateId = id), content_or_data = summary,
      attachments = files, conn = conn
    ))
  }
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
#' With `attachments` the review goes to `/~api/tod/approve-pull-request`
#' (for the same update id), and `summary` may be `""`.
#'
#' @param pull_request_number {character|numeric} UI number or reference
#'   (`42`, `"#42"`, `"group/project#42"`, `"PROJ-42"`).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param summary {character} Optional review summary (Markdown). Default: `NULL`.
#' @param update_id {character|numeric} Optional id of the reviewed update. It
#'   must belong to this pull request. Default: `NULL` (the latest update).
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint GET /tod/get-pull-request
#' @endpoint GET /pulls/{requestId}/updates
#' @endpoint POST /pulls/{updateId}/approve
#' @endpoint POST /tod/approve-pull-request
#' @family pull requests
#' @examples
#' \dontrun{
#' od_approve_pull_request(1, summary = "Looks good.")
#' }
#' @export
od_approve_pull_request <- function(pull_request_number, conn = NULL, summary = NULL, update_id = NULL,
                                    attachments = NULL) {
  .od_review_pull_request(
    pull_request_number, "approve", "approve-pull-request",
    summary, update_id, attachments, conn
  )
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
#' @endpoint POST /tod/request-changes-on-pull-request
#' @family pull requests
#' @examples
#' \dontrun{
#' od_request_pull_request_changes(1, summary = "Please add a test.")
#' }
#' @export
od_request_pull_request_changes <- function(pull_request_number, conn = NULL, summary = NULL, update_id = NULL,
                                            attachments = NULL) {
  .od_review_pull_request(
    pull_request_number, "request-for-changes", "request-changes-on-pull-request",
    summary, update_id, attachments, conn
  )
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
#' With `attachments` the request goes to `/~api/tod/edit-pull-request`, whose
#' reply may have another shape. Leave `description` out (`NULL`) to keep the
#' text and have the files appended to it, as `tod pr edit --attach` does. `""`
#' empties the description.
#'
#' @param pull_request_number {character|numeric} UI number.
#' @param description {character} New description (Markdown). It replaces the old
#'   one. `NULL` (only with `attachments`) sends no description. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/description
#' @endpoint POST /tod/edit-pull-request
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_description(109, "Updated body")
#' # Keep the description and append a file
#' od_pull_request_set_description(109, attachments = "build.log")
#' }
#' @export
od_pull_request_set_description <- function(pull_request_number, description = NULL, conn = NULL,
                                            attachments = NULL) {
  files <- .od_attachment_files(attachments)
  if (!is.null(description) || !length(files)) {
    description <- .od_check_text(description, "description", allow_empty = TRUE)
  }
  conn <- .od_conn(conn)
  if (length(files)) {
    return(.od_markdown_post(
      "edit-pull-request",
      query = .od_tod_item_query(pull_request_number, "pull request", conn),
      content_or_data = list(description = description),
      attachments = files,
      conn = conn
    ))
  }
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

#' Add or remove a pull request label
#'
#' Labels are defined server-wide; see [od_get_valid_labels()]. Names must match
#' exactly. Removing a label the pull request does not have is an error.
#'
#' @param pull_request_number {character|numeric} UI number or reference
#'   (`42`, `"#42"`, `"group/project#42"`, `"PROJ-42"`).
#' @param label {character} Label name.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint GET /label-specs
#' @endpoint POST /pull-request-labels
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_add_label(42, "bug")
#' od_pull_request_remove_label(42, "bug")
#' }
#' @export
od_pull_request_add_label <- function(pull_request_number, label, conn = NULL) {
  label <- .od_check_text(label, "label")
  conn <- .od_conn(conn)
  spec_id <- .od_label_spec_ids(label, conn)[[1]]
  request_id <- od_resolve_pull_request_id(pull_request_number, conn = conn)
  .od_post_pull_request_label(request_id, spec_id, conn)
}

#' @rdname od_pull_request_add_label
#' @endpoint GET /pulls/{requestId}/labels
#' @endpoint DELETE /pull-request-labels/{pullRequestLabelId}
#' @export
od_pull_request_remove_label <- function(pull_request_number, label, conn = NULL) {
  label <- .od_check_text(label, "label")
  conn <- .od_conn(conn)
  spec_id <- .od_label_spec_ids(label, conn)[[1]]
  path <- .od_ref_path(pull_request_number, "pull", "/labels", conn = conn)
  assigned <- .od_normalize_collection(od_request("GET", path, conn = conn))
  hit <- Filter(
    function(x) identical(.od_id_string(x$specId %||% x$spec$id), spec_id),
    assigned
  )
  id <- if (length(hit) == 1L) .od_id_string(hit[[1]]$id)
  if (is.null(id)) {
    stop(
      "Pull request ", .od_strip_hash(pull_request_number), " does not have the label '",
      label, "'; nothing was removed.",
      call. = FALSE
    )
  }
  od_request("DELETE", paste0("/pull-request-labels/", id), conn = conn)
}

#' Set the merge strategy of a pull request
#'
#' Calls `POST /pulls/{requestId}/merge-strategy`.
#'
#' @inheritParams od_pull_request_add_label
#' @param merge_strategy {character} `"CREATE_MERGE_COMMIT"`,
#'   `"CREATE_MERGE_COMMIT_IF_NECESSARY"`, `"SQUASH_SOURCE_BRANCH_COMMITS"` or
#'   `"REBASE_SOURCE_BRANCH_COMMITS"`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/merge-strategy
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_merge_strategy(42, "SQUASH_SOURCE_BRANCH_COMMITS")
#' }
#' @export
od_pull_request_set_merge_strategy <- function(pull_request_number, merge_strategy, conn = NULL) {
  merge_strategy <- .od_check_merge_strategy(merge_strategy)
  conn <- .od_conn(conn)
  path <- .od_ref_path(pull_request_number, "pull", "/merge-strategy", conn = conn)
  # The body is an enum, so a JSON string (unlike title and description).
  od_request("POST", path, body = merge_strategy, conn = conn)
}

#' Enable or disable auto-merge of a pull request
#'
#' Calls `POST /pulls/{requestId}/auto-merge`. With auto-merge on, OneDev merges
#' the pull request as soon as its requirements are met.
#'
#' @inheritParams od_pull_request_add_label
#' @param enabled {logical} `TRUE` or `FALSE`.
#' @param commit_message {character} Optional commit message for the automatic
#'   merge (see [od_get_pull_request_commit_requirement()]). Default: `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /pulls/{requestId}/auto-merge
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_auto_merge(42, TRUE, commit_message = "feat: glow ring")
#' od_pull_request_set_auto_merge(42, FALSE)
#' }
#' @export
od_pull_request_set_auto_merge <- function(pull_request_number, enabled, commit_message = NULL,
                                           conn = NULL) {
  enabled <- .od_check_flag(enabled, "enabled")
  if (!is.null(commit_message)) {
    commit_message <- .od_check_text(commit_message, "commit_message")
  }
  conn <- .od_conn(conn)
  body <- list(enabled = enabled)
  body$commitMessage <- commit_message
  path <- .od_ref_path(pull_request_number, "pull", "/auto-merge", conn = conn)
  od_request("POST", path, body = body, conn = conn)
}

#' `GET /pulls/{requestId}/assignments`
#' @param base REST path of the pull request.
#' @noRd
.od_pull_request_assignments <- function(base, conn) {
  .od_normalize_collection(od_request("GET", paste0(base, "/assignments"), conn = conn))
}

#' @noRd
.od_assignment_user_ids <- function(assignments) {
  vapply(assignments, function(a) {
    id <- .od_id_string(a$userId)
    if (is.null(id)) {
      stop("OneDev returned a pull request assignment without a user id.", call. = FALSE)
    }
    as.integer(id)
  }, integer(1))
}

#' Login names of user ids, `NA` with one warning where the lookup fails
#' @noRd
.od_login_names <- function(user_ids, conn) {
  failed <- character()
  names <- vapply(user_ids, function(id) {
    tryCatch(
      .od_user_login(id, conn),
      error = function(e) {
        failed <<- c(failed, paste0(id, " (", conditionMessage(e), ")"))
        NA_character_
      }
    )
  }, character(1))
  if (length(failed)) {
    warning(
      "Could not look up the login name of OneDev user ",
      paste(failed, collapse = "; "), ".",
      call. = FALSE
    )
  }
  unname(names)
}

#' Get the assignees of a pull request
#'
#' Calls `GET /pulls/{requestId}/assignments`, then `GET /users/{userId}` for
#' the login names. If the server does not let you read a user, `name` is `NA`
#' and a warning is raised.
#'
#' @param pull_request_number {character|numeric} UI number or reference
#'   (`42`, `"#42"`, `"group/project#42"`, `"PROJ-42"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {tibble|list} A tibble with the columns `userId` and `name` (login
#'   name), or with `as_tibble = FALSE` the assignments as returned by the
#'   server, each with `name` added.
#' @endpoint GET /pulls/{requestId}/assignments
#' @endpoint GET /users/{userId}
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_assignees(42)
#' }
#' @export
od_get_pull_request_assignees <- function(pull_request_number, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  base <- .od_ref_path(pull_request_number, "pull", "", conn = conn)
  assignments <- .od_pull_request_assignments(base, conn)
  ids <- .od_assignment_user_ids(assignments)
  names <- .od_login_names(ids, conn)
  if (!.od_as_tibble_default(as_tibble)) {
    return(Map(function(a, name) c(a, list(name = name)), assignments, names))
  }
  tibble::tibble(userId = ids, name = names)
}

#' Get the labels of a pull request
#'
#' Calls `GET /pulls/{requestId}/labels` and `GET /label-specs` for the names.
#'
#' @inheritParams od_get_pull_request_assignees
#' @return {tibble|list} A tibble with the columns `specId` and `name`, or with
#'   `as_tibble = FALSE` the labels as returned by the server, each with `name`
#'   added. `name` is `NA` for a label the server does not list.
#' @endpoint GET /pulls/{requestId}/labels
#' @endpoint GET /label-specs
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_labels(42)
#' }
#' @export
od_get_pull_request_labels <- function(pull_request_number, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  path <- .od_ref_path(pull_request_number, "pull", "/labels", conn = conn)
  assigned <- .od_normalize_collection(od_request("GET", path, conn = conn))
  specs <- if (length(assigned)) .od_label_specs(conn) else list()
  spec_names <- vapply(specs, function(s) .od_coerce_string(s$name, trim = FALSE), character(1))
  names(spec_names) <- vapply(specs, function(s) .od_id_string(s$id) %||% "", character(1))
  ids <- vapply(assigned, function(x) {
    id <- .od_id_string(x$specId %||% x$spec$id)
    if (is.null(id)) {
      stop("OneDev returned a pull request label without a label spec id.", call. = FALSE)
    }
    id
  }, character(1))
  names <- unname(spec_names[ids])
  if (!.od_as_tibble_default(as_tibble)) {
    return(Map(function(x, name) c(x, list(name = name)), assigned, names))
  }
  tibble::tibble(specId = as.integer(ids), name = as.character(names))
}

#' Set the assignees of a pull request
#'
#' Makes `users` the complete list of assignees, as `tod pr edit --assignee`
#' does: missing ones are added first, then the others are removed. Calls
#' `GET /pulls/{requestId}/assignments`, then `POST` and `DELETE
#' /pulls/{requestId}/assignees/{userId}`.
#'
#' @param pull_request_number {character|numeric} UI number or reference.
#' @param users {character|numeric} Login names or user ids; `character(0)`
#'   removes all assignees.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Invisibly, the user ids `added` and `removed`.
#' @endpoint GET /pulls/{requestId}/assignments
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_assignees(42, c("alice", "bob"))
#' }
#' @export
od_pull_request_set_assignees <- function(pull_request_number, users, conn = NULL) {
  if (is.null(users)) {
    stop("`users` is required; use `character(0)` to remove all assignees.", call. = FALSE)
  }
  conn <- .od_conn(conn)
  wanted <- unique(.od_user_ids(users, conn))
  base <- .od_ref_path(pull_request_number, "pull", "", conn = conn)
  current <- .od_assignment_user_ids(.od_pull_request_assignments(base, conn))
  added <- setdiff(wanted, current)
  removed <- setdiff(current, wanted)
  for (id in added) od_request("POST", paste0(base, "/assignees/", id), conn = conn)
  for (id in removed) od_request("DELETE", paste0(base, "/assignees/", id), conn = conn)
  invisible(list(added = added, removed = removed))
}

#' Set the labels of a pull request
#'
#' Makes `labels` the complete set of labels, as `tod pr edit --label` does:
#' labels not named are removed. One call to `POST /tod/edit-pull-request`; the
#' server replaces the set (read from the source of OneDev 17.2.11).
#'
#' @param pull_request_number {character|numeric} UI number or reference.
#' @param labels {character} Label names, see [od_get_valid_labels()];
#'   `character(0)` removes all labels.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {list} Parsed API response.
#' @endpoint POST /tod/edit-pull-request
#' @family pull requests
#' @examples
#' \dontrun{
#' od_pull_request_set_labels(42, c("backend", "urgent"))
#' }
#' @export
od_pull_request_set_labels <- function(pull_request_number, labels, conn = NULL) {
  if (is.null(labels)) {
    stop("`labels` is required; use `character(0)` to remove all labels.", call. = FALSE)
  }
  labels <- .od_check_labels(labels)
  conn <- .od_conn(conn)
  .od_tod(
    "edit-pull-request",
    query = .od_pr_tod_query(pull_request_number, conn),
    body = list(labels = as.list(labels)),
    method = "POST",
    conn = conn
  )
}
