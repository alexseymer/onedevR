.onedevr_env <- new.env(parent = emptyenv())

#' Resolve the active OneDev connection
#'
#' Preference order: explicit `conn`, package default from
#' [od_set_connection()], then environment via [od_get_config()].
#'
#' @param conn Optional connection list.
#' @param validate Passed to [od_get_config()] when falling back to env.
#' @return A connection list.
#' @noRd
.od_conn <- function(conn = NULL, validate = TRUE) {
  conn %||% .onedevr_env$connection %||% od_get_config(validate = validate)
}

#' Infer auth mode from connection fields
#' @noRd
.od_infer_auth <- function(auth = NULL, username = "", token = "", password = "") {
  auth <- .od_coerce_string(auth)
  if (nzchar(auth)) {
    auth <- tolower(auth)
    if (!auth %in% c("bearer", "basic")) {
      stop("`auth` must be \"bearer\" or \"basic\".", call. = FALSE)
    }
    return(auth)
  }
  if (nzchar(username)) "basic" else "bearer"
}

#' Validate connection credentials for the chosen auth mode
#' @noRd
.od_validate_auth <- function(conn, context = "connection") {
  auth <- tolower(conn$auth %||% "bearer")
  if (identical(auth, "basic")) {
    if (!nzchar(conn$username %||% "")) {
      stop(paste0(context, ": Basic Auth requires `username`."), call. = FALSE)
    }
    if (!nzchar(conn$password %||% "") && !nzchar(conn$token %||% "")) {
      stop(
        paste0(context, ": Basic Auth requires `password` (or `token` as password)."),
        call. = FALSE
      )
    }
  } else if (!nzchar(conn$token %||% "")) {
    stop(paste0(context, ": Bearer auth requires `token`."), call. = FALSE)
  }
  invisible()
}

#' Ensure a custom CA file path exists when set
#' @noRd
.od_validate_ca_file <- function(ca_file, context = "connection") {
  ca_file <- .od_coerce_string(ca_file)
  if (!nzchar(ca_file)) {
    return(invisible(""))
  }
  if (!file.exists(ca_file)) {
    stop(
      context, ": CA certificate file not found: ", ca_file,
      " (ca_file / ONEDEV_TRUST_CERTS_FILE).",
      call. = FALSE
    )
  }
  if (isTRUE(file.info(ca_file)$isdir)) {
    stop(
      context, ": CA certificate path is a directory, not a file: ", ca_file,
      call. = FALSE
    )
  }
  invisible(ca_file)
}

#' Build an explicit OneDev connection
#'
#' Prefer this over environment variables for scripts and multi-host workflows.
#' Pass the result as `conn =` to high-level helpers, or register it as the
#' package default with [od_set_connection()].
#'
#' Authentication is **Bearer** by default (`token`). For **Basic Auth**, set
#' `username` (and `password`, or reuse `token` as the password) - `auth` is
#' inferred as `"basic"` when `username` is non-empty, or set `auth = "basic"`
#' explicitly.
#'
#' @param host {character} OneDev base URL (e.g. `"https://git.example.test"`).
#' @param token {character} API access token (Bearer), or Basic Auth password when
#'   `auth = "basic"` and `password` is unset. Default: `NULL`.
#' @param username {character} Optional username for Basic Auth. Default: `NULL`.
#' @param password {character} Optional Basic Auth password (defaults to `token` when unset). Default: `NULL`.
#' @param auth {character} `"bearer"` or `"basic"`. Default: `"basic"` when `username` is
#'   set, otherwise `"bearer"`. Default: `NULL`.
#' @param project_path {character} Project path (e.g. `"group/my-project"`). Default: `NULL`.
#' @param project_id {character|numeric} Optional numeric project id (skips path resolution when set). Default: `NULL`.
#' @param repo_url {character} Optional git remote URL; used to derive `project_path` when
#'   that is unset. Default: `NULL`.
#' @param default_issue_state {character} Optional default for [od_query_issues()] when no
#'   query/state is given. Default: `NULL`.
#' @param insecure_ssl {logical} If `TRUE`, skip TLS certificate verification.
#'   Prefer `ca_file` when possible. Default: `FALSE`.
#' @param validate {logical} If `TRUE` (default), error when host/credentials are missing. Default: `TRUE`.
#' @param ca_file {character} Path to a PEM file of extra CA certificates (tod
#'   `trust-certs-file` / `ONEDEV_TRUST_CERTS_FILE`). Prefer this over
#'   `insecure_ssl`. As in `tod`, the certificates are trusted in addition to the
#'   system ones. Default: `NULL`.
#'
#' @return {list} A named list with connection fields, classed as `od_connection`.
#'
#' @examples
#' \dontrun{
#' conn <- od_connection(
#'   host = "https://git.example.test",
#'   token = Sys.getenv("ONEDEV_API_TOKEN"),
#'   project_path = "group/my-project",
#'   ca_file = "/path/to/trust-certs.pem"
#' )
#' od_get_issue(145, conn = conn)
#'
#' basic <- od_connection(
#'   host = "https://git.example.test",
#'   username = "alice",
#'   password = "secret",
#'   project_path = "group/my-project"
#' )
#' }
#' @family connection
#' @export
od_connection <- function(
  host,
  token = NULL,
  username = NULL,
  password = NULL,
  auth = NULL,
  project_path = NULL,
  project_id = NULL,
  repo_url = NULL,
  default_issue_state = NULL,
  insecure_ssl = FALSE,
  validate = TRUE,
  ca_file = NULL
) {
  host <- .od_normalize_host(.od_coerce_string(host))
  token <- .od_coerce_string(token)
  username <- .od_coerce_string(username)
  password <- .od_coerce_string(password)
  repo_url <- .od_coerce_string(repo_url)
  project_path <- .od_first_non_empty(
    project_path,
    .od_derive_project_path(repo_url)
  )
  project_id <- if (is.null(project_id) || !nzchar(as.character(project_id)[1])) {
    ""
  } else {
    .od_strip_hash(project_id)
  }
  default_issue_state <- .od_coerce_string(default_issue_state)
  ca_file <- .od_coerce_string(ca_file)
  auth_mode <- .od_infer_auth(auth, username, token, password)

  conn <- list(
    host = host,
    api_base_url = if (nzchar(host)) paste0(host, "/~api") else "",
    token = token,
    username = username,
    password = password,
    auth = auth_mode,
    repo_url = repo_url,
    project_id = project_id,
    project_path = project_path,
    default_issue_state = default_issue_state,
    ca_file = ca_file,
    insecure_ssl = isTRUE(insecure_ssl)
  )
  class(conn) <- c("od_connection", "list")

  if (isTRUE(validate)) {
    if (!nzchar(conn$host)) {
      stop("`host` is missing or empty.", call. = FALSE)
    }
    .od_validate_auth(conn, context = "`od_connection()`")
    .od_validate_ca_file(conn$ca_file, context = "`od_connection()`")
  }

  conn
}

#' Summarise a connection without exposing secrets
#'
#' Lists the connection fields; `token` and `password` are shown as `<set>` or
#' `<unset>` so that printing or logging a connection never reveals them.
#'
#' @param x {od_connection} Connection object.
#' @return {character} One line per field.
#' @noRd
.od_connection_summary <- function(x) {
  secret <- function(v) if (nzchar(as.character(v %||% "")[1])) "<set>" else "<unset>"
  c(
    "<od_connection>",
    paste0("  host:          ", x$host %||% ""),
    paste0("  auth:          ", x$auth %||% "bearer"),
    paste0("  username:      ", x$username %||% ""),
    paste0("  token:         ", secret(x$token)),
    paste0("  password:      ", secret(x$password)),
    paste0("  project_path:  ", x$project_path %||% ""),
    paste0("  project_id:    ", x$project_id %||% ""),
    paste0("  ca_file:       ", x$ca_file %||% ""),
    paste0("  insecure_ssl:  ", isTRUE(x$insecure_ssl))
  )
}

#' @rdname od_connection
#' @param x,object {od_connection} Connection object to print. `print()` and
#'   `str()` show the connection with `token` and `password` masked; use
#'   `unclass()` to access the raw fields.
#' @param ... Ignored.
#' @export
print.od_connection <- function(x, ...) {
  writeLines(.od_connection_summary(x))
  invisible(x)
}

#' @rdname od_connection
#' @export
str.od_connection <- function(object, ...) {
  writeLines(.od_connection_summary(object))
  invisible(NULL)
}

#' Set or clear the package-default OneDev connection
#'
#' After calling this, high-level `od_*` helpers that omit `conn` use the
#' registered connection instead of reading `ONEDEV_*` environment variables.
#' Pass `NULL` to clear the default.
#'
#' @param conn {list} An [od_connection()] (or compatible list), or `NULL` to unset.
#' @return {list} `conn`, invisibly.
#' @family connection
#' @examples
#' \dontrun{
#' od_set_connection(od_connection(host = "https://git.example.test", token = "t", project_path = "p"))
#' }
#' @export
od_set_connection <- function(conn) {
  if (!is.null(conn) && !is.list(conn)) {
    stop("`conn` must be a connection list or NULL.", call. = FALSE)
  }
  .onedevr_env$connection <- conn
  invisible(conn)
}

#' Get the package-default OneDev connection
#'
#' @return {list} The connection registered with [od_set_connection()], or `NULL`.
#' @family connection
#' @examples
#' \dontrun{
#' od_get_connection()
#' }
#' @export
od_get_connection <- function() {
  .onedevr_env$connection
}

#' The system CA bundle with `ca_file` appended
#'
#' curl and git replace their CA bundle with the file they are given, while
#' `tod` adds the file to the system bundle. To behave like `tod`, both are
#' written to one file (once per session and file version). Without a known
#' system bundle, `ca_file` is used alone.
#' @noRd
.od_ca_bundle <- function(ca_file) {
  ca_file <- normalizePath(ca_file, mustWork = TRUE)
  key <- paste(ca_file, file.info(ca_file)$mtime)
  cached <- .onedevr_env$ca_bundles[[key]]
  if (!is.null(cached) && file.exists(cached)) {
    return(cached)
  }
  candidates <- c(
    Sys.getenv(c("CURL_CA_BUNDLE", "SSL_CERT_FILE")),
    "/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt",
    "/etc/ssl/cert.pem", "/usr/local/etc/openssl/cert.pem",
    "/opt/homebrew/etc/openssl@3/cert.pem"
  )
  system <- Filter(function(f) nzchar(f) && file.exists(f) && !dir.exists(f), candidates)
  if (!length(system)) {
    return(ca_file)
  }
  bundle <- tempfile("onedevr-ca-", fileext = ".pem")
  writeLines(c(readLines(system[[1]], warn = FALSE), readLines(ca_file, warn = FALSE)), bundle)
  if (is.null(.onedevr_env$ca_bundles)) {
    .onedevr_env$ca_bundles <- list()
  }
  .onedevr_env$ca_bundles[[key]] <- bundle
  bundle
}
