.od_trim_env <- function(name) {
  trimws(as.character(Sys.getenv(name, unset = ""))[1])
}

.od_first_non_empty <- function(...) {
  vals <- c(...)
  for (v in vals) {
    v <- trimws(as.character(v)[1])
    if (nzchar(v)) {
      return(v)
    }
  }
  ""
}

.od_parse_flag <- function(x) {
  x <- tolower(trimws(as.character(x)[1]))
  x %in% c("1", "true", "yes", "on")
}

#' Normalize a configured host
#'
#' Without a scheme curl would use plain `http` and send the credentials
#' unencrypted.
#' @noRd
.od_normalize_host <- function(host) {
  host <- sub("/+$", "", host)
  if (nzchar(host) && !grepl("://", host, fixed = TRUE)) {
    host <- paste0("https://", host)
  }
  host
}

#' Derive a OneDev project path from a git remote URL
#' @noRd
.od_derive_project_path <- function(repo_url) {
  repo_url <- trimws(as.character(repo_url)[1])
  if (!nzchar(repo_url)) {
    return("")
  }
  path <- sub("^https?://[^/]+/", "", repo_url, perl = TRUE)
  path <- sub("\\.git/?$", "", path, perl = TRUE)
  path <- sub("^/+", "", path, perl = TRUE)
  trimws(path)
}

#' Require a numeric id before it becomes part of a request path
#'
#' curl resolves `..` in a URL, so any other text could reach another endpoint.
#'
#' @param x Id to check.
#' @param name Argument name for the error message.
#' @return `x` as a string of digits.
#' @noRd
.od_check_scalar <- function(x, label) {
  if (!is.atomic(x) || length(x) != 1L || is.na(x)) {
    stop(
      "The ", label, " reference must be a single number or string.",
      call. = FALSE
    )
  }
  invisible(x)
}

.od_check_id <- function(x, name) {
  .od_check_scalar(x, name)
  x <- .od_strip_hash(x)
  if (!grepl("^[0-9]+$", x)) {
    stop("`", name, "` must be a numeric id.", call. = FALSE)
  }
  x
}

#' Refuse `.` and `..` segments in a slash-separated path
#' @noRd
.od_check_segments <- function(x, name) {
  if (any(strsplit(x, "/", fixed = TRUE)[[1]] %in% c(".", ".."))) {
    stop("`", name, "` must not contain `.` or `..` segments.", call. = FALSE)
  }
  x
}

#' Strip a leading `#` from a UI issue/build number
#' @noRd
.od_strip_hash <- function(x) {
  # as.character(100000) is "1e+05"
  if (is.numeric(x)) {
    # 15 digits: the default 7 would round 1234567.5 to another number
    x <- format(x[1], scientific = FALSE, trim = TRUE, digits = 15)
  }
  gsub("^#", "", trimws(as.character(x)[1]), perl = TRUE)
}

#' Normalize a string value with optional trimming and defaults
#'
#' Consolidates the repeated pattern of converting to character, extracting
#' first element, trimming whitespace, and applying defaults. Used to normalize
#' string parameters across onedevr functions.
#'
#' @param x Value to normalize.
#' @param trim If `TRUE` (default), trim whitespace.
#' @param default Default value if x is empty/NULL (default: "").
#' @return Character string, trimmed or with default applied.
#' @noRd
.od_coerce_string <- function(x, trim = TRUE, default = "") {
  x <- as.character(x %||% default)[1]
  if (isTRUE(trim)) trimws(x) else x
}

#' Quote a value for use inside a OneDev query string
#'
#' Wraps `x` in double quotes and escapes backslashes and double quotes with
#' a backslash, so user input cannot close the literal early and change the
#' query.
#'
#' @param x {character} Raw value.
#' @return {character} Quoted, escaped literal, e.g. `"Open"`.
#' @noRd
.od_quote_query_value <- function(x) {
  x <- as.character(x %||% "")[1]
  x <- gsub("\\", "\\\\", x, fixed = TRUE)
  x <- gsub('"', '\\"', x, fixed = TRUE)
  paste0('"', x, '"')
}

#' Combine a user query with extra OneDev list-query clauses
#'
#' Parenthesises the user query body and joins non-empty `clauses` with `and`.
#' An `order by ...` suffix on the user query stays outside the parentheses
#' (and after the joined clauses).
#'
#' @param query {character} Raw user query (may include `order by ...`).
#' @param clauses {character} Extra clauses such as `"State" is "Open"`.
#' @return {character} Combined query string (possibly empty).
#' @noRd
.od_list_query <- function(query, clauses = character()) {
  query <- .od_coerce_string(query)
  if (!length(clauses)) {
    clauses <- character()
  }
  clauses <- vapply(clauses, .od_coerce_string, character(1), USE.NAMES = FALSE)
  clauses <- clauses[nzchar(clauses)]

  order_by <- ""
  body <- query
  if (nzchar(query)) {
    # "order by" inside "..." or ~...~ is search text, not the sort clause
    masked <- query
    quoted <- gregexpr('"(\\\\.|[^"\\\\])*"|~[^~]*~', masked, perl = TRUE)
    regmatches(masked, quoted) <- list(
      strrep("_", nchar(regmatches(masked, quoted)[[1]]))
    )
    m <- regexpr("(?i)\\border\\s+by\\b", masked, perl = TRUE)
    if (m[1] > 0L) {
      order_by <- substr(query, m[1], nchar(query))
      body <- trimws(substr(query, 1L, m[1] - 1L))
    }
  }

  # Parenthesise the user body only when joining extra clauses (otherwise
  # leave a bare query unchanged for backwards compatibility).
  if (nzchar(body) && length(clauses)) {
    parts <- c(paste0("(", body, ")"), clauses)
  } else if (nzchar(body)) {
    parts <- body
  } else {
    parts <- clauses
  }
  combined <- paste(parts, collapse = " and ")

  if (nzchar(order_by)) {
    combined <- if (nzchar(combined)) {
      paste(combined, order_by)
    } else {
      order_by
    }
  }
  combined
}

#' Build a project-scope clause for a list query
#'
#' Issues and builds use `"Project" is "..."`; pull requests use
#' `"Target Project" is "..."` (verified live). A numeric `project` is treated
#' as an id and resolved to a path via `GET /projects/{id}`.
#'
#' @param project {character|numeric} Project path or id, or empty/NULL.
#' @param criterion {character} Field name (`"Project"` or `"Target Project"`).
#' @param conn Connection list (needed when `project` is numeric).
#' @return {character} Clause or `""`.
#' @noRd
.od_project_list_clause <- function(project, criterion = "Project", conn = NULL) {
  if (!is.null(project) && (length(project) != 1L || is.na(project))) {
    stop("`project` must be a single project path or id.", call. = FALSE)
  }
  # as.character(100000) is "1e+05"
  project <- if (is.numeric(project)) {
    .od_strip_hash(project)
  } else {
    .od_coerce_string(project)
  }
  if (!nzchar(project)) {
    return("")
  }
  path <- project
  if (grepl("^[0-9]+$", project)) {
    info <- od_request("GET", paste0("/projects/", project), conn = conn)
    path <- .od_coerce_string(info$path %||% "")
    if (!nzchar(path)) {
      stop(
        "Could not determine the path of OneDev project ", project, ".",
        call. = FALSE
      )
    }
  }
  paste0('"', criterion, '" is ', .od_quote_query_value(path))
}

#' Require a non-empty string parameter
#'
#' Validates that a parameter is non-empty; stops with an error if not.
#' Useful for required string parameters after coercion.
#'
#' @param x Parameter value to check (should already be coerced to string).
#' @param name Parameter name for error message.
#' @return `NULL` invisibly on success (or stops).
#' @noRd
.od_require <- function(x, name) {
  if (isTRUE(is.na(x)) || !nzchar(x)) {
    stop(paste0("`", name, "` is required."), call. = FALSE)
  }
}

#' Check a title or description before it is written to the server
#'
#' Without this, `NULL` or `NA` would be sent as the text "NA".
#'
#' @param x Value to check.
#' @param name Argument name for the error message.
#' @param allow_empty If `TRUE`, `""` is accepted (clears a description).
#' @return `x` as a single string, otherwise unchanged.
#' @noRd
.od_check_text <- function(x, name, allow_empty = FALSE) {
  if (length(x) != 1L || is.na(x) || (!allow_empty && !nzchar(trimws(x)))) {
    stop(
      "`", name, "` must be a single ", if (!allow_empty) "non-empty ", "string.",
      call. = FALSE
    )
  }
  as.character(x)
}

#' Project clause of a list query: the named project, else the connection
#' project, else none
#'
#' Like `tod`, which lists the current project and everything only outside a
#' checkout. `all_projects = TRUE` lists the whole instance.
#' @noRd
.od_list_scope <- function(project, all_projects, criterion, conn) {
  if (!isTRUE(all_projects) && !isFALSE(all_projects)) {
    stop("`all_projects` must be TRUE or FALSE.", call. = FALSE)
  }
  if (isTRUE(all_projects)) {
    if (!is.null(project)) {
      stop("Give either `project` or `all_projects = TRUE`, not both.", call. = FALSE)
    }
    return("")
  }
  if (!is.null(project)) {
    return(.od_project_list_clause(project, criterion = criterion, conn = conn))
  }
  configured <- nzchar(conn$project_id %||% "") ||
    nzchar(conn$project_path %||% "") || nzchar(conn$repo_url %||% "")
  if (!configured) {
    return("")
  }
  paste0('"', criterion, '" is ', .od_quote_query_value(.od_connection_project(conn)$path))
}
