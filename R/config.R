#' Path of the config file of `tod`
#'
#' `$XDG_CONFIG_HOME/tod/config` if it exists, else `~/.config/tod/config`, as
#' `tod` looks it up. The home directory is the one `tod` uses (`HOME`,
#' `USERPROFILE` on Windows), which is not what R's `~` means on Windows.
#'
#' @return {character} Path of the existing file, or `""`.
#' @noRd
.od_tod_config_path <- function() {
  home <- Sys.getenv(if (.Platform$OS.type == "windows") "USERPROFILE" else "HOME")
  xdg <- Sys.getenv("XDG_CONFIG_HOME")
  candidates <- c(
    if (nzchar(xdg)) file.path(xdg, "tod", "config"),
    if (nzchar(home)) file.path(home, ".config", "tod", "config")
  )
  found <- candidates[file.exists(candidates) & !dir.exists(candidates)]
  if (length(found)) found[[1]] else ""
}

#' Read the config file of `tod`
#'
#' The `key = value` lines before the first section header, read as the INI
#' library of `tod` does for the settings used here: `#` and `;` start a
#' comment, and quotes around a value are removed. The file is never written.
#'
#' @param path {character} File to read; `""` for none.
#' @return {list} Named list of the settings (empty if there is no file).
#' @noRd
.od_read_tod_config <- function(path) {
  settings <- list()
  if (!nzchar(path)) {
    return(settings)
  }
  lines <- tryCatch(
    suppressWarnings(readLines(path, warn = FALSE, encoding = "UTF-8")),
    error = function(e) {
      warning("Could not read the tod config file '", path, "'.", call. = FALSE)
      character()
    }
  )
  section <- ""
  for (line in trimws(sub("^\ufeff", "", lines))) {
    if (grepl("^\\[.*\\]", line)) {
      section <- sub("^\\[(.*)\\].*$", "\\1", line)
    } else if (section %in% c("", "DEFAULT") && grepl("^[^#;=:][^=:]*[=:]", line)) {
      key <- trimws(sub("[=:].*$", "", line))
      value <- trimws(sub("^[^=:]*[=:]", "", line))
      quoted <- regmatches(value, regexec("^([\"'`])(.*)\\1", value))[[1]]
      settings[[key]] <- if (length(quoted)) {
        quoted[[3]]
      } else {
        trimws(sub("[#;].*$", "", value))
      }
    }
  }
  settings
}

#' The host and credentials of one configuration source
#'
#' The first source that names a server wins, and the credentials come from that
#' source only: a token is never sent to a host from another source.
#'
#' @return {list} `source` (`"onedevr"`, `"tod_env"` or `"tod_file"`), `host`,
#'   `token`, `username`, `password`, `auth` (as configured) and the `ca_file`
#'   and `path` of the tod config file.
#' @noRd
.od_config_credentials <- function() {
  own <- list(
    source = "onedevr",
    host = .od_trim_env("ONEDEV_HOST"),
    token = .od_first_non_empty(
      .od_trim_env("ONEDEV_API_TOKEN"),
      .od_trim_env("ONEDEV_TOKEN"),
      .od_trim_env("ONEDEV_ISSUE_REPORTER_API_KEY")
    ),
    username = .od_trim_env("ONEDEV_USERNAME"),
    password = .od_trim_env("ONEDEV_PASSWORD"),
    auth = .od_trim_env("ONEDEV_AUTH"),
    ca_file = "",
    path = ""
  )
  if (nzchar(own$host)) {
    return(own)
  }
  # A username given for od_whoami() stays; it must not switch to Basic Auth
  username <- if (identical(tolower(own$auth), "bearer")) own$username else ""
  other <- function(source, host, token, ca_file = "", path = "") {
    list(
      source = source, host = host, token = token, username = username,
      password = "", auth = "bearer", ca_file = ca_file, path = path
    )
  }
  host <- .od_trim_env("ONEDEV_SERVER_URL")
  if (nzchar(host)) {
    return(other("tod_env", host, .od_trim_env("ONEDEV_ACCESS_TOKEN")))
  }
  path <- .od_tod_config_path()
  file <- .od_read_tod_config(path)
  if (nzchar(file[["server-url"]] %||% "")) {
    return(other(
      "tod_file", file[["server-url"]], file[["access-token"]] %||% "",
      ca_file = file[["trust-certs-file"]] %||% "", path = path
    ))
  }
  own
}

#' Read OneDev connection settings from the environment
#'
#' Reads `ONEDEV_*` variables (see `.Renviron.example` / `.env.example`) and, as
#' a fallback, the settings of the `tod` CLI, and returns a connection list used
#' by high-level `od_*` helpers. Prefer an explicit [od_connection()]
#' (optionally registered with [od_set_connection()]) for scripts; this is the
#' fallback when no connection is passed or registered.
#'
#' Auth: Bearer via `ONEDEV_API_TOKEN` (or aliases). Basic Auth when
#' `ONEDEV_USERNAME` is set (password from `ONEDEV_PASSWORD`, or the token as
#' password). Override with `ONEDEV_AUTH=bearer|basic`.
#'
#' @section Server and credentials:
#' The first of these that names a server is used, and the credentials are taken
#' from the same one only, so that a token is never sent to a server it was not
#' configured for:
#'
#' 1. `ONEDEV_HOST`, with `ONEDEV_API_TOKEN` (or `ONEDEV_TOKEN`,
#'    `ONEDEV_ISSUE_REPORTER_API_KEY`) or `ONEDEV_USERNAME` / `ONEDEV_PASSWORD`.
#' 2. `ONEDEV_SERVER_URL`, with `ONEDEV_ACCESS_TOKEN` (the names `tod` uses).
#' 3. The `tod` config file, `$XDG_CONFIG_HOME/tod/config` or
#'    `~/.config/tod/config`, with `server-url` and `access-token`. It is only
#'    read, never written.
#'
#' Unlike `tod`, which lets a variable override a single setting of its file,
#' this never mixes them: for example, `ONEDEV_ACCESS_TOKEN` without
#' `ONEDEV_SERVER_URL` is not used. With the second and third, authentication is
#' always Bearer.
#'
#' `ONEDEV_TRUST_CERTS_FILE` applies to all three; without it, the third also
#' takes `trust-certs-file` from the file. The other `ONEDEV_*` settings
#' (project, issue state, TLS verification) apply to all three.
#'
#' @param validate {logical} If `TRUE` (default), error when host or credentials are missing. Default: `TRUE`.
#'
#' @return {list} A named list with fields `host`, `api_base_url`, `token`, `username`,
#'   `password`, `auth`, `repo_url`, `project_id`, `project_path`,
#'   `default_issue_state`, `ca_file`, and `insecure_ssl`.
#'
#' @examples
#' \dontrun{
#' Sys.setenv(
#'   ONEDEV_HOST = "https://git.example.test",
#'   ONEDEV_API_TOKEN = "token",
#'   ONEDEV_PROJECT_PATH = "group/my-project"
#' )
#' od_get_config()
#' }
#' @family connection
#' @export
od_get_config <- function(validate = TRUE) {
  found <- .od_config_credentials()
  host <- found$host
  token <- found$token
  username <- found$username
  password <- found$password
  auth <- found$auth
  repo_url <- .od_trim_env("ONEDEV_REPO_URL")
  project_path <- .od_first_non_empty(
    .od_trim_env("ONEDEV_PROJECT_PATH"),
    .od_derive_project_path(repo_url)
  )
  project_id <- .od_trim_env("ONEDEV_PROJECT_ID")
  issue_state <- .od_trim_env("ONEDEV_ISSUE_STATE")
  ca_file <- .od_first_non_empty(.od_trim_env("ONEDEV_TRUST_CERTS_FILE"), found$ca_file)
  insecure_ssl <- .od_parse_flag(.od_trim_env("ONEDEV_CURL_INSECURE"))

  host <- .od_normalize_host(host)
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
    default_issue_state = issue_state,
    ca_file = ca_file,
    insecure_ssl = insecure_ssl
  )
  # print() and str() of this class mask the token and password
  class(conn) <- c("od_connection", "list")

  if (isTRUE(validate)) {
    if (!nzchar(conn$host)) {
      stop(
        "ONEDEV_HOST is missing or empty, and neither ONEDEV_SERVER_URL nor a",
        " tod config file with `server-url` names a server.",
        call. = FALSE
      )
    }
    tryCatch(
      .od_validate_auth(conn, context = "od_get_config()"),
      error = function(e) {
        if (identical(found$source, "tod_env")) {
          stop(
            "No OneDev token found: ONEDEV_SERVER_URL needs ONEDEV_ACCESS_TOKEN.",
            " A token configured elsewhere is not sent to that server.",
            call. = FALSE
          )
        }
        if (identical(found$source, "tod_file")) {
          stop(
            "No OneDev token found: `access-token` is missing in ", found$path,
            ". A token configured elsewhere is not sent to its server.",
            call. = FALSE
          )
        }
        if (identical(auth_mode, "bearer")) {
          stop(
            "No OneDev token found. Expected: ONEDEV_API_TOKEN, ONEDEV_TOKEN, or ONEDEV_ISSUE_REPORTER_API_KEY (or set ONEDEV_USERNAME for Basic Auth).",
            call. = FALSE
          )
        }
        stop(conditionMessage(e), call. = FALSE)
      }
    )
    .od_validate_ca_file(conn$ca_file, context = "od_get_config()")
  }

  conn
}
