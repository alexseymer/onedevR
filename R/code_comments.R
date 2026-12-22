#' A positive whole number as text, or `NULL`
#'
#' Used for ids that become part of a path or a request body.
#' @noRd
.od_id_string <- function(x) {
  if (length(x) != 1L || is.na(x)) {
    return(NULL)
  }
  text <- if (is.numeric(x)) {
    format(x, scientific = FALSE, trim = TRUE, digits = 15)
  } else {
    trimws(as.character(x))
  }
  if (grepl("^[1-9][0-9]*$", text)) text
}

#' @noRd
.od_code_comment_id <- function(comment_id) {
  id <- .od_id_string(comment_id)
  if (is.null(id)) {
    stop("`comment_id` must be a positive whole number.", call. = FALSE)
  }
  id
}

#' @noRd
.od_line_number <- function(x, name) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 1 ||
        x != round(x) || x > .Machine$integer.max) {
    stop("`", name, "` must be a line number (1 or higher).", call. = FALSE)
  }
  format(as.integer(x))
}

#' Get the code comments of a pull request
#'
#' Calls `GET /~api/tod/get-pull-request-code-comments`. Each comment is
#' anchored to lines of a file and comes with `id`, `filePath`, `startLine`,
#' `endLine` (1-based on the pull request head), `user`, `date`, `content`,
#' `resolved` and `replies`.
#'
#' @param pull_request_number {character|numeric} UI number or reference
#'   (`42`, `"#42"`, `"group/project#42"`, `"PROJ-42"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list. Default: `NULL`.
#' @return {tibble|list} A tibble of code comments (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /tod/get-pull-request-code-comments
#' @family code comments
#' @examples
#' \dontrun{
#' od_get_pull_request_code_comments(42)
#' }
#' @export
od_get_pull_request_code_comments <- function(pull_request_number, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  payload <- .od_tod(
    "get-pull-request-code-comments",
    query = .od_pr_tod_query(pull_request_number, conn),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Add a code comment to a pull request
#'
#' Calls `POST /~api/tod/add-pull-request-code-comment`; the server works out
#' the commits the comment is anchored to. The line range must be visible on
#' the right side of the pull request patch (added lines, or unchanged lines
#' inside the context).
#'
#' With `attachments`, `content` may be `""`.
#'
#' @inheritParams od_get_pull_request_code_comments
#' @param content {character} Comment text (Markdown).
#' @param file {character} Path of the file in the repository.
#' @param from_line {numeric} First line, 1-based.
#' @param to_line {numeric} Last line. Default: `from_line`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list|character} Parsed server reply (may be `NULL`).
#' @endpoint POST /tod/add-pull-request-code-comment
#' @family code comments
#' @examples
#' \dontrun{
#' od_add_pull_request_code_comment(42, "Name this constant.", "R/utils.R", 12)
#' }
#' @export
od_add_pull_request_code_comment <- function(
  pull_request_number,
  content,
  file,
  from_line,
  to_line = from_line,
  conn = NULL,
  attachments = NULL
) {
  files <- .od_attachment_files(attachments)
  content <- .od_check_text(content, "content", allow_empty = length(files) > 0L)
  file <- .od_check_text(file, "file")
  from <- .od_line_number(from_line, "from_line")
  to <- .od_line_number(to_line, "to_line")
  if (as.integer(to) < as.integer(from)) {
    stop("`to_line` must not be before `from_line`.", call. = FALSE)
  }
  conn <- .od_conn(conn)
  query <- c(
    .od_pr_tod_query(pull_request_number, conn),
    list(filePath = file, fromLineNumber = from, toLineNumber = to)
  )
  if (length(files)) {
    return(.od_markdown_post(
      "add-pull-request-code-comment", query = query,
      content_or_data = content, attachments = files, conn = conn
    ))
  }
  .od_tod(
    "add-pull-request-code-comment",
    query = query,
    body = content,
    method = "POST",
    conn = conn
  )
}

#' Reply to a code comment
#'
#' With `attachments` the request goes to `/~api/tod/add-code-comment-reply`,
#' `content` may be `""`, and the reply may have another shape.
#'
#' @param comment_id {numeric|character} Code comment id, the `id` of
#'   [od_get_pull_request_code_comments()].
#' @param content {character} Reply text (Markdown).
#' @param conn {list} Connection list. Default: `NULL`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response (the id of the reply).
#' @endpoint POST /code-comment-replies
#' @endpoint POST /tod/add-code-comment-reply
#' @family code comments
#' @examples
#' \dontrun{
#' od_reply_code_comment(7, "Done.")
#' }
#' @export
od_reply_code_comment <- function(comment_id, content, conn = NULL, attachments = NULL) {
  files <- .od_attachment_files(attachments)
  id <- .od_code_comment_id(comment_id)
  content <- .od_check_text(content, "content", allow_empty = length(files) > 0L)
  conn <- .od_conn(conn)
  if (length(files)) {
    return(.od_markdown_post(
      "add-code-comment-reply", query = list(commentId = id),
      content_or_data = content, attachments = files, conn = conn
    ))
  }
  od_request(
    "POST",
    "/code-comment-replies",
    body = list(commentId = as.numeric(id), content = content),
    conn = conn
  )
}

#' @noRd
.od_set_code_comment_state <- function(comment_id, action, note, conn, attachments = NULL) {
  files <- .od_attachment_files(attachments)
  id <- .od_code_comment_id(comment_id)
  body <- if (!is.null(note)) {
    .od_raw_text(.od_check_text(note, "note", allow_empty = length(files) > 0L))
  }
  conn <- .od_conn(conn)
  if (length(files)) {
    return(.od_markdown_post(
      paste0(action, "-code-comment"), query = list(commentId = id),
      content_or_data = note, attachments = files, conn = conn
    ))
  }
  od_request("POST", paste0("/code-comments/", id, "/", action), body = body, conn = conn)
}

#' Set a code comment as resolved or unresolved
#'
#' With `attachments` the request goes to the `/~api/tod/*` operation of the
#' same name.
#'
#' @inheritParams od_reply_code_comment
#' @param resolved {logical} `TRUE` (default) marks the comment resolved,
#'   `FALSE` reopens it.
#' @param note {character} Optional note explaining the change (Markdown).
#'   Default: `NULL`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response (may be `NULL`).
#' @endpoint POST /code-comments/{commentId}/resolve
#' @endpoint POST /code-comments/{commentId}/unresolve
#' @endpoint POST /tod/resolve-code-comment
#' @endpoint POST /tod/unresolve-code-comment
#' @family code comments
#' @examples
#' \dontrun{
#' od_set_code_comment_resolved(7, note = "Fixed in the last commit.")
#' od_set_code_comment_resolved(7, resolved = FALSE)
#' }
#' @export
od_set_code_comment_resolved <- function(comment_id, resolved = TRUE, note = NULL,
                                         conn = NULL, attachments = NULL) {
  if (!is.logical(resolved) || length(resolved) != 1L || is.na(resolved)) {
    stop("`resolved` must be TRUE or FALSE.", call. = FALSE)
  }
  .od_set_code_comment_state(
    comment_id, if (resolved) "resolve" else "unresolve", note, conn, attachments
  )
}

#' Deprecated code comment functions
#'
#' `od_resolve_code_comment()` and `od_unresolve_code_comment()` are deprecated
#' since onedevr 0.11.0 and will be removed in 0.13.0. Use
#' [od_set_code_comment_resolved()] (`resolved = TRUE` / `FALSE`).
#'
#' @inheritParams od_set_code_comment_resolved
#' @return {list} Parsed API response (may be `NULL`).
#' @name od_resolve_code_comment
#' @family code comments
#' @export
od_resolve_code_comment <- function(comment_id, note = NULL, conn = NULL, attachments = NULL) {
  .od_deprecated("od_resolve_code_comment", "od_set_code_comment_resolved")
  od_set_code_comment_resolved(comment_id, TRUE, note = note, conn = conn, attachments = attachments)
}

#' @rdname od_resolve_code_comment
#' @export
od_unresolve_code_comment <- function(comment_id, note = NULL, conn = NULL, attachments = NULL) {
  .od_deprecated("od_unresolve_code_comment", "od_set_code_comment_resolved")
  od_set_code_comment_resolved(comment_id, FALSE, note = note, conn = conn, attachments = attachments)
}
