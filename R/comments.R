#' Edit an issue comment
#'
#' Replaces the text of a comment. The comment id is the `id` of an element of
#' [od_get_issue_comments()], not the issue number.
#'
#' @param comment_id {character|numeric} Comment id.
#' @param content {character} New comment text (Markdown), sent unchanged.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /issue-comments/{commentId}
#' @family issues
#' @examples
#' \dontrun{
#' id <- od_get_issue_comments(145)$id[1]
#' od_edit_issue_comment(id, "Corrected text")
#' }
#' @export
od_edit_issue_comment <- function(comment_id, content, conn = NULL) {
  .od_edit_comment("/issue-comments/", comment_id, content, conn = conn)
}

#' Edit a pull request comment
#'
#' Replaces the text of a comment. The comment id is the `id` of an element of
#' [od_get_pull_request_comments()], not the pull request number.
#'
#' @inheritParams od_edit_issue_comment
#' @return {list} Parsed API response (`NULL` for an empty reply).
#' @endpoint POST /pull-request-comments/{commentId}
#' @family pull requests
#' @examples
#' \dontrun{
#' id <- od_get_pull_request_comments(1)$id[1]
#' od_edit_pull_request_comment(id, "Corrected text")
#' }
#' @export
od_edit_pull_request_comment <- function(comment_id, content, conn = NULL) {
  .od_edit_comment("/pull-request-comments/", comment_id, content, conn = conn)
}

# `root` is the comment collection, with slashes.
.od_edit_comment <- function(root, comment_id, content, conn = NULL) {
  id <- if (length(comment_id) == 1L && !is.na(comment_id)) .od_strip_hash(comment_id) else ""
  if (!grepl("^[0-9]+$", id)) {
    stop("`comment_id` must be a single comment id.", call. = FALSE)
  }
  content <- .od_check_text(content, "content")
  conn <- .od_conn(conn)
  od_request("POST", paste0(root, id), body = .od_raw_text(content), conn = conn)
}
