# Attachments for Markdown content, as `tod` sends them with `--attach`
# (tod `attachments.go`, baseline v4.6.1). Only `/~api/tod/*` accepts them.

# Uploads need more time than the 30 seconds of an ordinary request.
.od_upload_timeout <- 300

#' Validate attachment paths
#'
#' Callers that send other requests first (to resolve a reference, say) call
#' this before them, so that a bad path fails before anything reaches OneDev.
#'
#' @param attachments `NULL` or a character vector of paths to local files.
#' @return The unique paths, exactly as given, in their original order.
#' @noRd
.od_attachment_files <- function(attachments) {
  if (is.null(attachments)) {
    return(character())
  }
  if (!is.character(attachments) || anyNA(attachments) || !all(nzchar(attachments))) {
    stop("`attachments` must be a character vector of file paths.", call. = FALSE)
  }
  files <- unique(unname(attachments))
  for (path in files) {
    if (!file.exists(path)) {
      stop("Cannot open attachment, no such file: ", path, call. = FALSE)
    }
    if (dir.exists(path)) {
      stop("Attachment must be a regular file, not a directory: ", path, call. = FALSE)
    }
    if (!.od_is_regular_file(path)) {
      stop("Attachment must be a regular file: ", path, call. = FALSE)
    }
    if (file.access(path, mode = 4L) != 0L) {
      stop("Cannot open attachment, no read permission: ", path, call. = FALSE)
    }
  }
  files
}

#' Is `path`, following links, a regular file?
#'
#' Base R does not report the file type, and reading a pipe or device could
#' block or never end. Windows has no such files in its file system.
#' @noRd
.od_is_regular_file <- function(path) {
  .Platform$OS.type != "unix" ||
    system2("test", c("-f", shQuote(path.expand(path)))) == 0L
}

#' Filename of an attachment part: the query-escaped path, as given
#'
#' The server matches it against the `attachment:path` links in the Markdown
#' and stores only the basename. Same result as Go's `url.QueryEscape()`, which
#' `tod` uses: UTF-8 bytes are percent-encoded and a space becomes `+`.
#' @noRd
.od_attachment_name <- function(path) {
  gsub("%20", "+", curl::curl_escape(enc2utf8(path)), fixed = TRUE)
}

#' JSON payload of the `data` field
#'
#' A string is the Markdown `content`; empty or `NULL` content gives `{}`. A
#' named list is sent as it is, without its `NULL` entries.
#' @noRd
.od_markdown_data <- function(content_or_data) {
  empty <- structure(list(), names = character())
  if (is.null(content_or_data)) {
    return(empty)
  }
  if (is.character(content_or_data)) {
    if (length(content_or_data) != 1L || is.na(content_or_data)) {
      stop("Markdown content must be a single string.", call. = FALSE)
    }
    return(if (nzchar(content_or_data)) list(content = content_or_data) else empty)
  }
  if (!is.list(content_or_data)) {
    stop("The payload must be a string or a named list.", call. = FALSE)
  }
  data <- content_or_data[!vapply(content_or_data, is.null, logical(1))]
  if (!length(data)) {
    return(empty)
  }
  if (is.null(names(data)) || !all(nzchar(names(data)))) {
    stop("The payload must be a string or a named list.", call. = FALSE)
  }
  data
}

#' POST Markdown, with or without attachments, to a tod operation
#'
#' With attachments the request is `multipart/form-data`: a `data` field with
#' the JSON payload, then one `attachment` part per unique file. Files that no
#' `attachment:path` link refers to are appended by the server. Without
#' attachments it is the plain request of `tod`: `text/plain` for a string,
#' JSON for a list, sent through `.od_tod()`.
#'
#' @param operation Name below `/~api/tod/`.
#' @param query Named list of query parameters; `NULL`, `NA` and `""` are dropped.
#' @param content_or_data Markdown string (comments, notes, review summaries),
#'   named list (create and edit operations) or `NULL`.
#' @param attachments `NULL` or a character vector of paths to local files.
#' @param conn Connection list.
#' @return Parsed response; plain-text replies stay character.
#' @noRd
.od_markdown_post <- function(operation, query = list(), content_or_data = NULL,
                              attachments = NULL, conn = NULL) {
  files <- .od_attachment_files(attachments)
  data <- .od_markdown_data(content_or_data)
  conn <- .od_conn(conn)

  if (!length(files)) {
    body <- if (is.list(content_or_data)) data else content_or_data %||% ""
    return(.od_tod(operation, query = query, body = body, method = "POST", conn = conn))
  }

  url <- .od_resolve_api_url(paste0("/tod/", operation), conn)
  req <- .od_prepare_request("POST", url, conn)
  req <- httr2::req_timeout(req, .od_upload_timeout)

  keep <- vapply(query, function(v) length(v) == 1L && !is.na(v) && nzchar(v), logical(1))
  if (any(keep)) {
    req <- rlang::exec(httr2::req_url_query, req, !!!query[keep])
  }

  parts <- lapply(files, function(path) {
    curl::form_file(
      path.expand(path),
      type = "application/octet-stream",
      name = .od_attachment_name(path)
    )
  })
  names(parts) <- rep("attachment", length(parts))
  # All parts in one call: a later req_body_multipart() call would replace the
  # earlier parts of the same name.
  req <- rlang::exec(
    httr2::req_body_multipart,
    req,
    data = curl::form_data(.od_encode_body(data)),
    !!!parts
  )

  response <- httr2::req_perform(req)
  payload <- .od_parse_response_body(response)
  if (httr2::resp_status(response) >= 400L) {
    tryCatch(
      .od_http_error(response, payload, method = "POST"),
      od_http_error = function(e) {
        if (identical(as.integer(e$status), 404L)) {
          e$message <- paste0(
            conditionMessage(e),
            " (hint: your OneDev server may be too old for this operation,",
            " see od_get_server_version())"
          )
        }
        stop(e)
      }
    )
  }
  payload
}

#' `currentProject` and `reference` of an issue or pull request, as the tod
#' operations with attachments take them
#'
#' `currentProject` is only looked up for a reference that names no project.
#' @noRd
.od_tod_item_query <- function(x, label, conn) {
  if (length(x) != 1L || is.na(x)) {
    stop("The ", label, " reference must be a single value.", call. = FALSE)
  }
  ref <- .od_ref(x, label)
  c(
    if (is.null(ref$path) && is.null(ref$key)) {
      list(currentProject = .od_current_project(conn))
    },
    list(reference = .od_strip_hash(x))
  )
}

#' A comment on an issue or pull request, with attachments
#' @noRd
.od_comment_with_attachments <- function(operation, x, label, content, user, files, conn) {
  content <- .od_check_text(content, "content", allow_empty = TRUE)
  if (!is.null(user)) {
    stop("`user` cannot be used together with `attachments`.", call. = FALSE)
  }
  conn <- .od_conn(conn)
  .od_markdown_post(
    operation,
    query = .od_tod_item_query(x, label, conn),
    content_or_data = content,
    attachments = files,
    conn = conn
  )
}
