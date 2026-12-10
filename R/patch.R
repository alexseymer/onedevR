#' Download a commit-range patch from `/~downloads/.../patch`
#'
#' Shared by [od_get_pull_request_patch()] and
#' [od_get_build_changes_since_success()].
#'
#' @param project_id Project id in the downloads path.
#' @param old Old commit hash (`old-commit` query parameter).
#' @param new New commit hash (`new-commit` query parameter).
#' @param for_code_review If non-`NULL`, set the `for-code-review` query flag.
#' @param conn Connection list.
#' @return Patch text as a character scalar.
#' @noRd
.od_patch <- function(project_id, old, new, for_code_review = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  project_id <- .od_coerce_string(project_id)
  old <- .od_coerce_string(old)
  new <- .od_coerce_string(new)
  .od_require(project_id, "project_id")
  .od_require(old, "old")
  .od_require(new, "new")

  host <- sub("/+$", "", .od_coerce_string(conn$host %||% ""))
  if (!nzchar(host)) {
    stop("No host in connection (set ONEDEV_HOST or pass `conn$host`).", call. = FALSE)
  }

  endpoint <- paste0(host, "/~downloads/projects/", project_id, "/patch")
  query <- list(`old-commit` = old, `new-commit` = new)
  if (!is.null(for_code_review)) {
    query[["for-code-review"]] <- if (isTRUE(for_code_review)) "true" else "false"
  }

  raw <- .od_request_raw(
    method = "GET",
    endpoint = endpoint,
    query = query,
    conn = conn,
    accept = "*/*"
  )
  txt <- rawToChar(raw)
  Encoding(txt) <- "UTF-8"
  txt
}

#' Get the patch for a pull request
#'
#' Fetches patch commit info via `GET /~api/tod/get-pull-request-patch-info`,
#' then downloads `/~downloads/projects/{projectId}/patch` (`tod pr get-patch`).
#'
#' @param pull_request_number {character|numeric} Pull request reference (`1`,
#'   `"#1"`, or `"project#1"`).
#' @param for_code_review {logical} If `TRUE`, request only changes relevant for
#'   code review (`--for-code-review`). Default: `FALSE`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {character} Unified diff text.
#' @endpoint GET /tod/get-pull-request-patch-info
#' @family pull requests
#' @examples
#' \dontrun{
#' od_get_pull_request_patch(1)
#' od_get_pull_request_patch(1, for_code_review = TRUE)
#' }
#' @export
od_get_pull_request_patch <- function(
  pull_request_number,
  for_code_review = FALSE,
  conn = NULL
) {
  conn <- .od_conn(conn)
  reference <- .od_tod_reference(pull_request_number, "pull_request_number")

  info <- .od_tod(
    "get-pull-request-patch-info",
    query = list(
      currentProject = .od_current_project(conn),
      reference = reference
    ),
    conn = conn
  )
  if (!is.list(info)) {
    stop("Unexpected pull request patch info response.", call. = FALSE)
  }

  project_id <- .od_coerce_string(info$projectId %||% "")
  old_commit <- .od_coerce_string(info$oldCommitHash %||% "")
  new_commit <- .od_coerce_string(info$newCommitHash %||% "")
  .od_require(project_id, "projectId")
  .od_require(old_commit, "oldCommitHash")
  .od_require(new_commit, "newCommitHash")

  .od_patch(
    project_id,
    old_commit,
    new_commit,
    for_code_review = isTRUE(for_code_review),
    conn = conn
  )
}

#' Get file changes since the previous successful similar build
#'
#' Looks up the previous successful similar build, then downloads the patch
#' between that commit and this build (`tod build get-changes-since-success`).
#'
#' @param build_number {character|numeric} Build reference (`100`, `"#100"`, or
#'   `"project#100"`).
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {character} Unified diff text.
#' @endpoint GET /tod/get-previous-successful-similar-build
#' @family builds
#' @examples
#' \dontrun{
#' od_get_build_changes_since_success(100)
#' }
#' @export
od_get_build_changes_since_success <- function(build_number, conn = NULL) {
  conn <- .od_conn(conn)
  reference <- .od_tod_reference(build_number, "build_number")
  current_project <- .od_current_project(conn)

  build <- .od_tod(
    "get-build",
    query = list(currentProject = current_project, reference = reference),
    conn = conn
  )
  if (!is.list(build)) {
    stop("Unexpected build response.", call. = FALSE)
  }

  previous <- .od_tod(
    "get-previous-successful-similar-build",
    query = list(currentProject = current_project, reference = reference),
    conn = conn
  )
  if (is.null(previous) || (is.list(previous) && !length(previous))) {
    stop(
      "No previous successful similar build for reference '", reference, "'.",
      call. = FALSE
    )
  }
  if (!is.list(previous)) {
    stop("Unexpected previous-build response.", call. = FALSE)
  }

  old_commit <- .od_coerce_string(previous$commitHash %||% "")
  new_commit <- .od_coerce_string(build$commitHash %||% "")
  project_id <- .od_coerce_string(build$projectId %||% "")
  if (!nzchar(old_commit)) {
    stop(
      "No previous successful similar build for reference '", reference, "'.",
      call. = FALSE
    )
  }
  .od_require(new_commit, "commitHash")
  .od_require(project_id, "projectId")

  .od_patch(project_id, old_commit, new_commit, conn = conn)
}
