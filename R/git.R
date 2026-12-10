# Operations on a local Git checkout (tod: utils.go). Git runs through
# system2(); no API function ever reads a checkout implicitly.

#' Replace secrets and URL credentials in text meant for a message
#' @noRd
.od_git_scrub <- function(x, secrets = character()) {
  for (secret in secrets[nzchar(secrets)]) {
    x <- gsub(secret, "***", x, fixed = TRUE)
  }
  # Up to the last "@" before the path: a password may contain one
  gsub("(://)[^/[:space:]']+@", "\\1***@", x)
}

#' Run git in a directory
#'
#' Environment variables are set on the R process and restored afterwards, not
#' passed to `system2(env =)`: that argument puts them on the command line of a
#' shell, where other users could read a token.
#'
#' @param args Arguments, unquoted.
#' @param dir Directory to run in.
#' @param env Named list of environment variables; `NA` unsets one.
#' @param stdin File to feed to git, or `""`.
#' @param check Stop if git exits with a non-zero status.
#' @param secrets Strings to remove from error messages.
#' @return List with `status` (integer), `out` and `err` (single strings,
#'   trailing newlines removed).
#' @noRd
.od_git <- function(args, dir, env = list(), stdin = "", check = TRUE,
                    secrets = character()) {
  if (!nzchar(Sys.which("git"))) {
    stop("The `git` executable was not found on the PATH.", call. = FALSE)
  }
  # Variables that would point git at another repository than `dir`
  defaults <- list(
    LC_ALL = "C", GIT_DIR = NA, GIT_WORK_TREE = NA, GIT_INDEX_FILE = NA,
    GIT_COMMON_DIR = NA, GIT_OBJECT_DIRECTORY = NA
  )
  env <- utils::modifyList(defaults, env)
  old <- Sys.getenv(names(env), unset = NA, names = TRUE)
  apply_env <- function(values) {
    unset <- vapply(values, is.na, logical(1))
    Sys.unsetenv(names(values)[unset])
    if (any(!unset)) {
      do.call(Sys.setenv, as.list(values)[!unset])
    }
  }
  out_file <- tempfile("od-git-out-")
  err_file <- tempfile("od-git-err-")
  on.exit({
    apply_env(old)
    unlink(c(out_file, err_file))
  }, add = TRUE)
  apply_env(env)

  status <- suppressWarnings(system2(
    "git", shQuote(c("-C", dir, args)),
    stdout = out_file, stderr = err_file, stdin = stdin
  ))
  read <- function(file) {
    size <- file.size(file)
    if (is.na(size) || size == 0) {
      return("")
    }
    text <- readChar(file, size, useBytes = TRUE)
    Encoding(text) <- "UTF-8"
    sub("[\r\n]+$", "", text)
  }
  result <- list(status = as.integer(status), out = read(out_file), err = read(err_file))
  if (isTRUE(check) && result$status != 0L) {
    stop(
      .od_git_scrub(
        paste0(
          "git ", paste(args, collapse = " "), " failed (status ", result$status, "): ",
          if (nzchar(result$err)) result$err else result$out
        ),
        secrets
      ),
      call. = FALSE
    )
  }
  result
}

#' Check that `dir` is a directory inside a Git repository
#' @noRd
.od_git_check_repo <- function(dir) {
  if (length(dir) != 1L || is.na(dir) || !dir.exists(dir)) {
    stop("`dir` must be an existing directory.", call. = FALSE)
  }
  probe <- .od_git(c("rev-parse", "--git-dir"), dir, check = FALSE)
  if (probe$status != 0L) {
    if (grepl("not a git repository", probe$err, fixed = TRUE)) {
      stop("'", dir, "' is not inside a Git repository.", call. = FALSE)
    }
    stop("git rev-parse failed in '", dir, "': ", .od_git_scrub(probe$err), call. = FALSE)
  }
  invisible(dir)
}

#' Name of the checked-out branch, `""` for a detached HEAD
#' @noRd
.od_git_branch <- function(dir) {
  .od_git_check_repo(dir)
  head <- .od_git(c("symbolic-ref", "--quiet", "HEAD"), dir, check = FALSE)
  if (head$status != 0L) {
    return("")
  }
  sub("^refs/heads/", "", head$out)
}

#' Split an HTTP(S) or SSH URL; `NULL` for anything else
#' @noRd
.od_git_url_parts <- function(url) {
  m <- regmatches(url, regexec("^(https?://|ssh://)([^/]*)(/.*)?$", url))[[1]]
  if (length(m) != 4L) {
    return(NULL)
  }
  host <- sub("^.*@", "", m[[3]])
  if (!nzchar(host)) {
    return(NULL)
  }
  list(scheme = m[[2]], authority = m[[3]], host = host, path = m[[4]])
}

#' Project path in a clone URL
#' @noRd
.od_git_url_project <- function(url, remote) {
  parts <- .od_git_url_parts(url)
  if (is.null(parts)) {
    stop(
      "The URL of git remote '", remote, "' is not an http://, https:// or ssh:// URL.",
      call. = FALSE
    )
  }
  path <- sub("/+$", "", sub("^/+", "", parts$path))
  path <- sub("\\.git$", "", path)
  if (!nzchar(path)) {
    stop("The URL of git remote '", remote, "' contains no project path.", call. = FALSE)
  }
  path
}

#' Does the URL point at one of the server's addresses?
#' @noRd
.od_git_url_matches <- function(url, roots) {
  parts <- .od_git_url_parts(url)
  if (is.null(parts)) {
    return(FALSE)
  }
  any(vapply(roots, function(root) {
    other <- .od_git_url_parts(.od_coerce_string(root))
    !is.null(other) && identical(parts$scheme, other$scheme) &&
      identical(tolower(parts$host), tolower(other$host))
  }, logical(1)))
}

#' Remote and project of a checkout, as tod infers them
#'
#' A single remote is taken as is; among several, the first one that points at
#' the OneDev server wins.
#'
#' @param dir Directory inside the checkout.
#' @param conn Connection list.
#' @param require_match Also check a single remote against the server.
#' @return List with `remote`, `url` and `project`.
#' @noRd
.od_git_infer <- function(dir, conn, require_match = FALSE) {
  .od_git_check_repo(dir)
  remotes <- strsplit(.od_git("remote", dir)$out, "[\r\n]+")[[1]]
  remotes <- remotes[nzchar(remotes)]
  if (!length(remotes)) {
    stop("No git remotes found in '", dir, "'.", call. = FALSE)
  }
  url_of <- function(remote) {
    got <- .od_git(c("remote", "get-url", "--", remote), dir, check = FALSE)
    if (got$status != 0L) "" else trimws(sub("[\r\n].*$", "", got$out))
  }
  server_roots <- function() {
    roots <- .od_tod("get-clone-roots", conn = conn)
    list(roots$http, roots$ssh, conn$host)
  }

  found <- NULL
  if (length(remotes) == 1L) {
    url <- url_of(remotes)
    if (!nzchar(url)) {
      stop("Git remote '", remotes, "' has no URL.", call. = FALSE)
    }
    if (require_match && !.od_git_url_matches(url, server_roots())) {
      stop(
        "Git remote '", remotes, "' does not point to the configured OneDev server.",
        call. = FALSE
      )
    }
    found <- list(remote = remotes, url = url)
  } else {
    roots <- server_roots()
    for (remote in remotes) {
      url <- url_of(remote)
      if (nzchar(url) && .od_git_url_matches(url, roots)) {
        found <- list(remote = remote, url = url)
        break
      }
    }
    if (is.null(found)) {
      stop("No git remote of '", dir, "' points to a OneDev project.", call. = FALSE)
    }
  }
  found$project <- .od_git_url_project(found$url, found$remote)
  found
}

#' Get the OneDev project of a local Git checkout
#'
#' Works like `tod project current`: with one git remote, its URL names the
#' project; with several, the first remote that points at the server (HTTP or
#' SSH clone root, or the connection host) is used. Remote URLs must be
#' `http://`, `https://` or `ssh://` URLs. Other `od_*` functions never infer
#' the project from a checkout by themselves.
#'
#' **Experimental:** not verified against a live server.
#'
#' @param dir {character} Directory inside the checkout. Default: `"."`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {character} Project path, e.g. `"group/project"`.
#' @endpoint GET /tod/get-clone-roots
#' @family git
#' @examples
#' \dontrun{
#' od_connection(
#'   host = "https://git.example.test",
#'   token = Sys.getenv("ONEDEV_API_TOKEN"),
#'   project_path = od_get_current_project(".")
#' )
#' }
#' @export
od_get_current_project <- function(dir = ".", conn = NULL) {
  .od_git_infer(dir, .od_conn(conn))$project
}

#' Get the git remote that points at the OneDev project
#'
#' The remote that [od_get_current_project()] takes the project from, as
#' `tod remote` prints it.
#'
#' **Experimental:** not verified against a live server.
#'
#' @inheritParams od_get_current_project
#' @return {character} Remote name, e.g. `"origin"`.
#' @endpoint GET /tod/get-clone-roots
#' @family git
#' @examples
#' \dontrun{
#' od_get_git_remote(".")
#' }
#' @export
od_get_git_remote <- function(dir = ".", conn = NULL) {
  .od_git_infer(dir, .od_conn(conn))$remote
}

#' Get the branch of a local Git checkout
#'
#' The branch that `tod` uses by default for pull requests. No other `od_*`
#' function reads the branch from a checkout implicitly, so pass the result on.
#' A detached HEAD is an error. No server call is made.
#'
#' @param dir {character} Directory inside the checkout. Default: `"."`.
#' @param conn {list} Not used, as no server call is made. Default: `NULL`.
#' @return {character} Branch name, e.g. `"main"`.
#' @family git
#' @examples
#' \dontrun{
#' od_create_pull_request("My change", od_get_current_branch())
#' }
#' @export
od_get_current_branch <- function(dir = ".", conn = NULL) {
  branch <- .od_git_branch(dir)
  if (!nzchar(branch)) {
    stop("Could not detect the current branch (detached HEAD).", call. = FALSE)
  }
  branch
}

#' Get the issue number of the current branch
#'
#' Reads the number from a branch named
#' `[<prefix>/]issue-<number>[-<suffix>]`, as `tod issue current-reference`
#' does. No server call is made.
#'
#' @param dir {character} Directory inside the checkout. Default: `"."`.
#' @param conn {list} Not used, as the branch name is enough. Default: `NULL`.
#' @return {integer} UI issue number.
#' @family git
#' @examples
#' \dontrun{
#' od_get_issue(od_get_current_issue_number("."))
#' }
#' @export
od_get_current_issue_number <- function(dir = ".", conn = NULL) {
  branch <- .od_git_branch(dir)
  if (!nzchar(branch)) {
    stop("Could not detect the current branch (detached HEAD).", call. = FALSE)
  }
  m <- regmatches(
    branch, regexec("(?:^|/)issue-([0-9]+)(?:-[^/]*)?$", branch, perl = TRUE)
  )[[1]]
  if (length(m) != 2L) {
    stop(
      "Could not infer an issue number from the current branch '", branch, "'.",
      call. = FALSE
    )
  }
  as.integer(m[[2]])
}

#' Get the pull request number of the current branch
#'
#' The number of the one open pull request that targets the project of the
#' checkout (see [od_get_current_project()]) and has the current branch as
#' source branch, as `tod pr current-reference` finds it. No match and several
#' matches are errors.
#'
#' **Experimental:** not verified against a live server.
#'
#' @inheritParams od_get_current_project
#' @return {integer} UI pull request number.
#' @endpoint GET /tod/get-clone-roots
#' @endpoint GET /pulls
#' @family git
#' @examples
#' \dontrun{
#' od_get_current_pull_request_number(".")
#' }
#' @export
od_get_current_pull_request_number <- function(dir = ".", conn = NULL) {
  branch <- .od_git_branch(dir)
  if (!nzchar(branch)) {
    stop("Could not detect the current branch (detached HEAD).", call. = FALSE)
  }
  conn <- .od_conn(conn)
  project <- .od_git_infer(dir, conn)$project
  query <- paste0(
    '"Target Project" is ', .od_quote_query_value(project),
    ' and open and "Source Branch" is ', .od_quote_query_value(branch)
  )
  found <- .od_normalize_collection(
    od_query_pull_requests(
      query = query, count = 2L, as_tibble = FALSE, conn = conn, all_projects = TRUE
    )
  )
  if (length(found) != 1L || is.null(found[[1]]$number)) {
    stop(
      "Expected exactly one open pull request with source branch '", branch,
      "' in project '", project, "', found ",
      if (length(found) > 1L) "several" else length(found), ".",
      call. = FALSE
    )
  }
  as.integer(found[[1]]$number)
}
