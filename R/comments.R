#' Edit an issue comment
#'
#' Replaces the text of a comment. The comment id is the `id` of an element of
#' [od_get_issue_comments()], not the issue number.
#'
#' With `attachments` the request goes to `/~api/tod/edit-issue-comment`, and
#' `content` may be `""`.
#'
#' @param comment_id {character|numeric} Comment id.
#' @param content {character} New comment text (Markdown), sent unchanged.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param attachments {character} Paths of local files to upload. Place a file with
#'   `[label](attachment:path)` or `![alt](attachment:path)`, using the path
#'   exactly as given here; files that are not referenced are appended. Default:
#'   `NULL`.
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /issue-comments/{commentId}
#' @endpoint POST /tod/edit-issue-comment
#' @family issues
#' @examples
#' \dontrun{
#' id <- od_get_issue_comments(145)$id[1]
#' od_edit_issue_comment(id, "Corrected text")
#' }
#' @export
od_edit_issue_comment <- function(comment_id, content, conn = NULL, attachments = NULL) {
  .od_edit_comment(
    "/issue-comments/", comment_id, content, conn = conn,
    operation = "edit-issue-comment", attachments = attachments
  )
}

#' Edit a pull request comment
#'
#' Replaces the text of a comment. The comment id is the `id` of an element of
#' [od_get_pull_request_comments()], not the pull request number.
#'
#' With `attachments` the request goes to `/~api/tod/edit-pull-request-comment`, and
#' `content` may be `""`.
#'
#' @inheritParams od_edit_issue_comment
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /pull-request-comments/{commentId}
#' @endpoint POST /tod/edit-pull-request-comment
#' @family pull requests
#' @examples
#' \dontrun{
#' id <- od_get_pull_request_comments(1)$id[1]
#' od_edit_pull_request_comment(id, "Corrected text")
#' }
#' @export
od_edit_pull_request_comment <- function(comment_id, content, conn = NULL, attachments = NULL) {
  .od_edit_comment(
    "/pull-request-comments/", comment_id, content, conn = conn,
    operation = "edit-pull-request-comment", attachments = attachments
  )
}

# `root` is the comment collection, with slashes; `operation` is the tod
# operation used with attachments.
.od_edit_comment <- function(root, comment_id, content, conn = NULL,
                             operation, attachments = NULL) {
  files <- .od_attachment_files(attachments)
  id <- if (length(comment_id) == 1L && !is.na(comment_id)) .od_strip_hash(comment_id) else ""
  if (!grepl("^[0-9]+$", id)) {
    stop("`comment_id` must be a single comment id.", call. = FALSE)
  }
  content <- .od_check_text(content, "content", allow_empty = length(files) > 0L)
  conn <- .od_conn(conn)
  if (length(files)) {
    return(.od_markdown_post(
      operation, query = list(commentId = id), content_or_data = content,
      attachments = files, conn = conn
    ))
  }
  od_request("POST", paste0(root, id), body = .od_raw_text(content), conn = conn)
}
