# Checkout of issue branches and pull requests (tod: utils.go,
# checkoutIssue / checkoutPullRequest).

#' @noRd
.od_git_basic <- function(conn) {
  pass <- .od_first_non_empty(conn$password %||% "", conn$token %||% "")
  jsonlite::base64_enc(charToRaw(enc2utf8(paste0(conn$username %||% "", ":", pass))))
}

#' Secrets of a connection that must never show up in output
#' @noRd
.od_git_secrets <- function(conn) {
  secrets <- c(
    as.character(conn$token %||% ""),
    as.character(conn$password %||% "")
  )
  if (identical(tolower(conn$auth %||% "bearer"), "basic")) {
    secrets <- c(secrets, .od_git_basic(conn))
  }
  secrets[nzchar(secrets)]
}

#' Environment that authenticates git against the OneDev server
#'
#' The credentials go through `GIT_CONFIG_*` (git 2.31 or later), so they are
#' neither on a command line nor stored in a repository, and are scoped to the
#' connection host.
#'
#' @noRd
.od_git_auth_env <- function(conn) {
  host <- sub("/+$", "", .od_coerce_string(conn$host))
  .od_require(host, "conn$host")
  header <- if (identical(tolower(conn$auth %||% "bearer"), "basic")) {
    paste("Authorization: Basic", .od_git_basic(conn))
  } else {
    paste("Authorization: Bearer", conn$token %||% "")
  }
  config <- c(
    list(c(paste0("http.", host, "/.extraHeader"), header)),
    .od_git_ca_config(conn)
  )
  if (isTRUE(conn$insecure_ssl)) {
    .od_warn_insecure_once()
    config <- c(config, list(c(paste0("http.", host, "/.sslVerify"), "false")))
  }

  c(
    .od_git_config_env(config),
    list(GIT_TERMINAL_PROMPT = "0", GIT_TRACE_REDACT = "1")
  )
}

#' Configuration that makes git trust `conn$ca_file` for the connection host
#'
#' As in curl, the file replaces the system bundle. The path is made absolute,
#' as git runs in the directory of the checkout.
#'
#' @noRd
.od_git_ca_config <- function(conn) {
  ca_file <- .od_validate_ca_file(conn$ca_file %||% "", context = "git")
  if (!nzchar(ca_file)) {
    return(list())
  }
  host <- sub("/+$", "", .od_coerce_string(conn$host))
  list(c(paste0("http.", host, "/.sslCAInfo"), normalizePath(ca_file)))
}

#' Git configuration as environment variables
#'
#' @param config List of `c(key, value)` pairs.
#' @noRd
.od_git_config_env <- function(config) {
  # Append to configuration the caller already passes this way
  first <- suppressWarnings(as.integer(Sys.getenv("GIT_CONFIG_COUNT", "0")))
  if (is.na(first)) {
    first <- 0L
  }
  env <- list(GIT_CONFIG_COUNT = as.character(first + length(config)))
  for (i in seq_along(config)) {
    n <- first + i - 1L
    env[[paste0("GIT_CONFIG_KEY_", n)]] <- config[[i]][[1]]
    env[[paste0("GIT_CONFIG_VALUE_", n)]] <- config[[i]][[2]]
  }
  env
}

#' Run a git command that talks to the OneDev server
#' @noRd
.od_git_remote_call <- function(args, dir, conn, check = TRUE) {
  .od_git(
    args, dir, env = .od_git_auth_env(conn), check = check,
    secrets = .od_git_secrets(conn)
  )
}

#' Clone URL of a project on the connection host
#' @noRd
.od_git_project_url <- function(project, conn) {
  paste0(sub("/+$", "", .od_coerce_string(conn$host)), "/", project)
}

#' Refuse to touch a working tree with uncommitted work
#' @noRd
.od_git_require_clean <- function(dir) {
  status <- .od_git(
    c("status", "--porcelain", "--untracked-files=normal", "--ignore-submodules=none"),
    dir
  )$out
  if (nzchar(status)) {
    stop(
      "There are uncommitted changes in '", dir, "'. Commit or stash them first.",
      call. = FALSE
    )
  }
  invisible()
}

#' Check a commit hash received from the server
#' @noRd
.od_git_check_hash <- function(commit) {
  commit <- .od_coerce_string(commit)
  if (!grepl("^[0-9a-f]{40}([0-9a-f]{24})?$", commit)) {
    stop("No valid commit hash to check out.", call. = FALSE)
  }
  commit
}

#' Check a branch name received from the server
#' @noRd
.od_git_check_branch <- function(branch, dir) {
  branch <- .od_coerce_string(branch)
  valid <- nzchar(branch) && !startsWith(branch, "-") &&
    .od_git(c("check-ref-format", paste0("refs/heads/", branch)), dir, check = FALSE)$status == 0L
  if (!valid) {
    stop("The server returned no valid branch name.", call. = FALSE)
  }
  branch
}

#' @noRd
.od_git_has_branch <- function(dir, branch) {
  ref <- paste0("refs/heads/", branch)
  .od_git(c("rev-parse", "--verify", "--quiet", ref), dir, check = FALSE)$status == 0L
}

#' Stop before anything changes if the local branch has diverged
#' @noRd
.od_git_check_fast_forward <- function(dir, branch, commit) {
  if (!.od_git_has_branch(dir, branch)) {
    return(invisible())
  }
  contains <- function(ancestor, descendant) {
    .od_git(
      c("merge-base", "--is-ancestor", ancestor, descendant), dir, check = FALSE
    )$status == 0L
  }
  ref <- paste0("refs/heads/", branch)
  if (!contains(ref, commit) && !contains(commit, ref)) {
    stop(
      "Local branch '", branch, "' has diverged from the server and cannot be ",
      "fast-forwarded. Nothing was changed.",
      call. = FALSE
    )
  }
  invisible()
}

#' Submodules named in `.gitmodules`, with those of retrieved submodules
#'
#' Not `git submodule foreach`, which fails on a gitlink without an entry in
#' `.gitmodules`; `git submodule update` skips such a gitlink.
#'
#' @return List of `list(dir =, name =)`, `dir` being the superproject.
#' @noRd
.od_git_submodule_names <- function(dir) {
  read <- function(...) {
    .od_git(c("config", "--file", ".gitmodules", ...), dir, check = FALSE)$out
  }
  keys <- strsplit(
    read("--name-only", "--get-regexp", "^submodule\\..*\\.path$"), "\r?\n"
  )[[1]]
  found <- list()
  for (key in keys) {
    name <- sub("^submodule\\.(.*)\\.path$", "\\1", key)
    found <- c(found, list(list(dir = dir, name = name)))
    path <- read("--get", key)
    below <- file.path(dir, path)
    parts <- strsplit(path, "/", fixed = TRUE)[[1]]
    if (nzchar(path) && !any(parts %in% c(".", "..")) &&
          file.exists(file.path(below, ".git"))) {
      found <- c(found, .od_git_submodule_names(below))
    }
  }
  found
}

#' Configuration that keeps `git submodule update` from overwriting ignored files
#'
#' Its plain checkout replaces them, and it has no option against that, so the
#' default update mode is replaced by a command. A mode the user configured
#' (`none`, `merge`, `rebase`) is kept.
#'
#' @noRd
.od_git_submodule_env <- function(dir, config = list()) {
  for (submodule in .od_git_submodule_names(dir)) {
    key <- paste0("submodule.", submodule$name, ".update")
    mode <- .od_git(c("config", "--get", key), submodule$dir, check = FALSE)$out
    if (mode %in% c("", "checkout")) {
      config <- c(config, list(c(key, "!git checkout -q --detach --no-overwrite-ignore")))
    }
  }
  if (length(config)) .od_git_config_env(config) else list()
}

#' Move retrieved submodules to the commits of the current checkout
#' @noRd
.od_git_update_submodules <- function(dir, conn) {
  done <- .od_git(
    c("submodule", "update", "--recursive"), dir,
    env = .od_git_submodule_env(dir, .od_git_ca_config(conn)), check = FALSE
  )
  if (done$status != 0L) {
    stop(
      "Retrieved submodules could not be updated (the checkout itself succeeded): ",
      .od_git_scrub(done$err),
      call. = FALSE
    )
  }
  invisible()
}

#' Check out a fetched commit as a local branch that tracks the remote
#'
#' Creates the branch or fast-forwards it. Neither step overwrites ignored
#' files. Submodules are left to `.od_git_update_submodules()`, as git's own
#' recursion (`submodule.recurse`) would overwrite ignored files in them.
#'
#' @param before_submodules Function run once the branch is checked out.
#' @noRd
.od_checkout_fetched <- function(dir, remote, branch, commit, conn,
                                 before_submodules = function() NULL) {
  checkout <- c("checkout", "--no-overwrite-ignore", "--no-recurse-submodules")
  if (.od_git_has_branch(dir, branch)) {
    .od_git(c(checkout, branch, "--"), dir)
    .od_git(c("merge", "--ff-only", "--no-overwrite-ignore", commit), dir)
  } else {
    .od_git(c(checkout, "-b", branch, commit, "--"), dir)
  }
  .od_git(c("update-ref", paste0("refs/remotes/", remote, "/", branch), commit), dir)
  # `git branch --set-upstream-to` fails in single-branch clones
  .od_git(c("config", paste0("branch.", branch, ".remote"), remote), dir)
  .od_git(c("config", paste0("branch.", branch, ".merge"), paste0("refs/heads/", branch)), dir)
  before_submodules()
  .od_git_update_submodules(dir, conn)
}

#' Check out the branch of an issue
#'
#' Works like `tod issue checkout`: creates the issue branch on the server if
#' needed, fetches it from the project of the checkout and creates or
#' fast-forwards the local branch, then updates retrieved submodules.
#'
#' Nothing is done if the working tree has uncommitted or untracked files, or
#' if the local branch has diverged. The access token is handed to git through
#' `GIT_CONFIG_*` environment variables (git 2.31 or later); it is not put on a
#' command line or stored in the repository. git also gets `conn$ca_file`.
#'
#' **Experimental:** not verified against a live server.
#'
#' @param issue_number {character|numeric} Issue reference (`145`, `"#145"` or
#'   `"PROJ-145"`) in the project of the checkout.
#' @param dir {character} Directory inside the checkout. Default: `"."`.
#' @param for_write {logical} Ask the server to check that you may write to the
#'   issue branch. Default: `FALSE`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Invisibly, `project`, `remote`, `branch` and `commit`.
#' @endpoint GET /tod/get-clone-roots
#' @endpoint GET /tod/get-issue
#' @endpoint POST /tod/ensure-issue-branch
#' @family git
#' @examples
#' \dontrun{
#' od_checkout_issue(145)
#' }
#' @export
od_checkout_issue <- function(issue_number, dir = ".", for_write = FALSE, conn = NULL) {
  .od_ref(issue_number, "issue")
  reference <- .od_strip_hash(issue_number)
  conn <- .od_conn(conn)
  found <- .od_git_infer(dir, conn)
  # Before the request that creates the branch on the server
  .od_git_require_clean(dir)

  issue <- .od_tod(
    "get-issue",
    query = list(
      currentProject = found$project, reference = reference,
      forWrite = if (isTRUE(for_write)) "true" else "false"
    ),
    conn = conn
  )
  project <- .od_coerce_string(issue$Project)
  if (!identical(project, found$project)) {
    stop(
      "Issue ", reference, " belongs to project '", project,
      "', but the checkout is of project '", found$project, "'.",
      call. = FALSE
    )
  }
  branch <- .od_tod(
    "ensure-issue-branch",
    query = list(currentProject = found$project, reference = reference),
    method = "POST", conn = conn
  )
  branch <- .od_git_check_branch(branch, dir)

  .od_git_remote_call(
    c(
      "fetch", "--no-recurse-submodules",
      .od_git_project_url(found$project, conn), paste0("refs/heads/", branch)
    ),
    dir, conn
  )
  commit <- .od_git_check_hash(.od_git(c("rev-parse", "FETCH_HEAD"), dir)$out)

  # Again: the working tree may have changed during the fetch
  .od_git_require_clean(dir)
  .od_git_check_fast_forward(dir, branch, commit)
  .od_checkout_fetched(dir, found$remote, branch, commit, conn)
  invisible(list(
    project = found$project, remote = found$remote, branch = branch, commit = commit
  ))
}

#' Push URLs of a remote, empty unless `pushurl` is configured
#' @noRd
.od_git_push_urls <- function(dir, remote) {
  key <- paste0("remote.", remote, ".pushurl")
  if (.od_git(c("config", "--get-all", key), dir, check = FALSE)$status != 0L) {
    return(character())
  }
  urls <- .od_git(c("remote", "get-url", "--push", "--all", "--", remote), dir)$out
  strsplit(urls, "\r?\n")[[1]]
}

#' Refuse to re-point a remote that is not on the OneDev server
#'
#' Rewriting the project path of another host would send later pushes to
#' whoever owns that path there.
#'
#' @noRd
.od_git_check_repointable <- function(dir, remote, url, conn) {
  roots <- .od_tod("get-clone-roots", conn = conn)
  roots <- list(conn$host, roots$http, roots$ssh)
  push <- .od_git_push_urls(dir, remote)
  if (length(push) > 1L) {
    stop(
      "Git remote '", remote, "' has several push URLs, so it cannot be ",
      "re-pointed to the source project of the pull request. Nothing was changed.",
      call. = FALSE
    )
  }
  for (candidate in c(url, push)) {
    if (!.od_git_url_matches(candidate, roots)) {
      stop(
        "Git remote '", remote, "' does not point to the configured OneDev ",
        "server (", .od_git_scrub(candidate, .od_git_secrets(conn)), "), so it ",
        "is not re-pointed to the source project of the pull request. ",
        "Nothing was changed.",
        call. = FALSE
      )
    }
  }
  invisible()
}

#' The URL of the same server for another project
#'
#' Credentials in the old URL are kept, unless they are the access token or
#' password of the connection: those would be on the command line of
#' `git remote set-url`.
#'
#' @noRd
.od_git_other_project_url <- function(url, project, conn) {
  parts <- .od_git_url_parts(url)
  secret <- any(vapply(
    .od_git_secrets(conn), grepl, logical(1), x = parts$authority, fixed = TRUE
  ))
  paste0(
    parts$scheme, if (secret) parts$host else parts$authority, "/", project,
    if (grepl("\\.git/?$", url)) ".git"
  )
}

#' Point a remote, and its `pushurl` if set, at another project
#' @noRd
.od_git_switch_remote <- function(dir, remote, url, project, conn) {
  push <- .od_git_push_urls(dir, remote)
  changed <- FALSE
  set_url <- function(old, option = character()) {
    new <- .od_git_other_project_url(old, project, conn)
    if (!identical(new, old)) {
      .od_git(
        c("remote", "set-url", option, "--", remote, new), dir,
        secrets = .od_git_secrets(conn)
      )
      changed <<- TRUE
    }
  }
  set_url(url)
  if (length(push) == 1L) {
    set_url(push, "--push")
  }
  if (changed) {
    message("Git remote '", remote, "' now points to project '", project, "'.")
  }
  invisible()
}

#' Check out a pull request
#'
#' Works like `tod pr checkout`. Without `for_write`, the head commit is
#' fetched from the target project; the source branch is checked out if the
#' pull request is open and the checkout is of the source project, otherwise
#' HEAD is detached at that commit. With `for_write`, the source branch is
#' checked out, and for a pull request from a fork the git remote is re-pointed
#' to the source project (reported with a message) so that `git push` updates
#' the pull request. A configured `pushurl` is re-pointed too. This is refused,
#' with nothing changed, unless the URLs of the remote point to the OneDev server
#' (connection host or clone roots).
#'
#' Safety and authentication are as for [od_checkout_issue()].
#'
#' **Experimental:** not verified against a live server.
#'
#' @param pull_request_number {character|numeric} Pull request reference (`42`,
#'   `"#42"`, `"group/project#42"` or `"PROJ-42"`).
#' @inheritParams od_checkout_issue
#' @param for_write {logical} Check out the source branch to push to it; the
#'   server checks that you may. Default: `FALSE`.
#' @return {list} Invisibly, `project`, `remote`, `branch` (`NA` if HEAD is
#'   detached) and `commit`.
#' @endpoint GET /tod/get-clone-roots
#' @endpoint GET /tod/get-pull-request
#' @family git
#' @examples
#' \dontrun{
#' od_checkout_pull_request(42)
#' }
#' @export
od_checkout_pull_request <- function(pull_request_number, dir = ".", for_write = FALSE,
                                     conn = NULL) {
  .od_ref(pull_request_number, "pull request")
  reference <- .od_strip_hash(pull_request_number)
  conn <- .od_conn(conn)
  found <- .od_git_infer(dir, conn)
  .od_git_require_clean(dir)

  pr <- .od_tod(
    "get-pull-request",
    query = list(
      currentProject = found$project, reference = reference,
      forWrite = if (isTRUE(for_write)) "true"
    ),
    conn = conn
  )
  source <- .od_coerce_string(pr$sourceProject)
  target <- .od_coerce_string(pr$targetProject)
  project <- found$project
  if (!identical(project, source) && !identical(project, target)) {
    stop(
      "Pull request ", reference, " has source project '", source,
      "' and target project '", target, "', but the checkout is of project '",
      project, "'.",
      call. = FALSE
    )
  }
  open <- startsWith(.od_coerce_string(pr$status), "OPEN")
  use_branch <- isTRUE(for_write) || (open && identical(project, source))
  if (isTRUE(for_write) && !nzchar(source)) {
    stop("Pull request ", reference, " has no source project.", call. = FALSE)
  }
  branch <- if (use_branch) .od_git_check_branch(pr$sourceBranch, dir) else NA_character_
  commit <- .od_git_check_hash(pr$headCommitHash)
  switch_remote <- isTRUE(for_write) && !identical(project, source)
  if (switch_remote) {
    .od_git_check_repointable(dir, found$remote, found$url, conn)
  }

  fetch_from <- if (isTRUE(for_write)) source else target
  .od_git_remote_call(
    c("fetch", "--no-recurse-submodules", .od_git_project_url(fetch_from, conn), commit),
    dir, conn
  )

  .od_git_require_clean(dir)
  if (use_branch) {
    .od_git_check_fast_forward(dir, branch, commit)
    # Only after the checkout, so that a failed one leaves the remote alone
    .od_checkout_fetched(dir, found$remote, branch, commit, conn, function() {
      if (switch_remote) {
        .od_git_switch_remote(dir, found$remote, found$url, source, conn)
      }
    })
    if (switch_remote) {
      project <- source
    }
  } else {
    .od_git(
      c(
        "checkout", "--no-overwrite-ignore", "--no-recurse-submodules",
        "--detach", commit, "--"
      ),
      dir
    )
    .od_git_update_submodules(dir, conn)
  }
  invisible(list(project = project, remote = found$remote, branch = branch, commit = commit))
}
