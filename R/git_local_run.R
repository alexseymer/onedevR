# Run a job against local changes (tod: local_snapshot.go, build_commands.go).

# Temporary ref that tod pushes snapshots to
.od_snapshot_ref <- "refs/onedev/tod"

#' Throw-away copy of the index of a repository
#' @noRd
.od_git_index_copy <- function(dir) {
  index <- .od_git(c("rev-parse", "--git-path", "index"), dir)$out
  if (!grepl("^(/|[A-Za-z]:|\\\\)", index)) {
    index <- file.path(dir, index)
  }
  copy <- tempfile("od-git-index-")
  if (file.exists(index)) {
    if (!file.copy(index, copy)) {
      stop("Could not copy the git index.", call. = FALSE)
    }
    # git re-reads files not older than the index; a fresh copy would hide
    # changes made just after the index was written
    Sys.setFileTime(copy, file.mtime(index) - 1)
  } else {
    .od_git(c("read-tree", "HEAD"), dir, env = list(GIT_INDEX_FILE = copy))
  }
  copy
}

#' Directories of the initialized direct submodules
#' @noRd
.od_git_submodules <- function(dir) {
  listed <- .od_git(
    c("submodule", "foreach", "--quiet", "printf '%s\\001' \"$sm_path\""), dir
  )$out
  paths <- strsplit(listed, "\001", fixed = TRUE)[[1]]
  paths[nzchar(paths)]
}

#' Push a snapshot commit to the temporary ref of a project
#' @noRd
.od_git_push_snapshot <- function(dir, project, commit, conn) {
  args <- c(
    "push", "-f", "--no-follow-tags", "--recurse-submodules=no",
    .od_git_project_url(project, conn), paste0(commit, ":", .od_snapshot_ref)
  )
  for (attempt in 1:3) {
    pushed <- .od_git_remote_call(args, dir, conn, check = FALSE)
    if (pushed$status == 0L) {
      return(invisible())
    }
    locked <- grepl("cannot lock ref", pushed$err, ignore.case = TRUE)
    if (!locked || attempt == 3L) {
      stop(
        "Failed to push local changes to project '", project, "': ",
        .od_git_scrub(pushed$err, .od_git_secrets(conn)),
        call. = FALSE
      )
    }
    Sys.sleep(0.1 * 2^(attempt - 1L))
  }
}

#' Commit that represents the local state of a repository
#'
#' Tracked changes and staged files, taken through a temporary index: the
#' working tree, the index and the branch stay as they are. Submodule snapshots
#' are pushed to their own project unless a remote tracking ref has them.
#'
#' @param dir Root of the working tree.
#' @param conn Connection list.
#' @param stage Paths to add to the snapshot even if untracked.
#' @return Commit hash.
#' @noRd
.od_git_snapshot <- function(dir, conn, stage = character()) {
  children <- list()
  for (path in .od_git_submodules(dir)) {
    child_dir <- file.path(dir, path)
    child <- .od_git_snapshot(child_dir, conn)
    children[[path]] <- child
    unreachable <- .od_git(
      c("rev-list", "--max-count=1", child, "--not", "--remotes"), child_dir
    )$out
    if (nzchar(unreachable)) {
      message("Sending local changes in submodule '", path, "' to the server.")
      project <- .od_git_infer(child_dir, conn, require_match = TRUE)$project
      .od_git_push_snapshot(child_dir, project, child, conn)
    }
  }

  index <- .od_git_index_copy(dir)
  on.exit(unlink(index), add = TRUE)
  with_index <- list(GIT_INDEX_FILE = index)
  if (length(stage)) {
    .od_git(c("add", "--", stage), dir, env = with_index)
  }
  commit <- .od_git(c("stash", "create"), dir, env = with_index)$out
  if (!nzchar(commit)) {
    commit <- .od_git(c("rev-parse", "HEAD"), dir)$out
  }
  if (!length(children)) {
    return(commit)
  }

  # `git stash` does not record the state of submodules
  .od_git(c("read-tree", commit), dir, env = with_index)
  for (path in names(children)) {
    .od_git(
      c("update-index", "--add", "--cacheinfo", paste0("160000,", children[[path]], ",", path)),
      dir, env = with_index
    )
  }
  tree <- .od_git("write-tree", dir, env = with_index)$out
  if (identical(tree, .od_git(c("rev-parse", paste0(commit, "^{tree}")), dir)$out)) {
    return(commit)
  }
  head <- .od_git(c("rev-parse", "HEAD"), dir)$out
  lines <- strsplit(.od_git(c("cat-file", "commit", commit), dir)$out, "\n", fixed = TRUE)[[1]]
  headers <- lines[seq_len(match("", lines, nomatch = length(lines) + 1L) - 1L)]
  identity <- c(
    grep("^author ", headers, value = TRUE),
    grep("^committer ", headers, value = TRUE)
  )
  if (length(identity) != 2L) {
    stop("Could not read the identity of the local snapshot commit.", call. = FALSE)
  }
  object <- tempfile("od-git-commit-")
  on.exit(unlink(object), add = TRUE)
  text <- paste0(
    paste(c(paste("tree", tree), paste("parent", head), identity), collapse = "\n"),
    "\n\nSubmitted via onedevr\n"
  )
  writeBin(charToRaw(enc2utf8(text)), object)
  .od_git(c("hash-object", "-t", "commit", "-w", "--stdin"), dir, stdin = object)$out
}

#' Outermost superproject of a working tree
#' @noRd
.od_git_main_root <- function(root) {
  repeat {
    parent <- .od_git(c("rev-parse", "--show-superproject-working-tree"), root)$out
    if (!nzchar(parent)) {
      return(root)
    }
    root <- parent
  }
}

#' Run a job against local changes
#'
#' Works like `tod build run --local`: the local state is committed through a
#' temporary index (the working tree, index and branch stay as they are),
#' pushed to the temporary ref `refs/onedev/tod` of the project of the checkout,
#' and the job is run on that commit. Tracked changes and staged files are
#' included; untracked files are not, except `.onedev-buildspec.yml`, which
#' must exist. Initialized submodules are included, and their changes are
#' pushed to their own projects.
#'
#' If `dir` is not given and the current directory is inside a submodule, the
#' outermost superproject is built. The access token is handed to git as for
#' [od_checkout_issue()].
#'
#' **Experimental:** not verified against a live server.
#'
#' @param job_name {character} Job name from the build spec.
#' @param dir {character} Directory inside the checkout. Default: `"."`.
#' @param params {list} Named list of job parameters (values are character
#'   scalars or vectors). Default: `NULL`.
#' @param reason {character} Reason recorded on the build. Default:
#'   `"Submitted via onedevr"`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} The build as returned by the server, with `id` and `number`.
#' @endpoint GET /tod/get-clone-roots
#' @endpoint POST /tod/run-job
#' @family builds
#' @examples
#' \dontrun{
#' build <- od_run_job_local("CI")
#' od_wait_for_build(build, callback = message)
#' }
#' @export
od_run_job_local <- function(job_name, dir = ".", params = NULL,
                             reason = "Submitted via onedevr", conn = NULL) {
  job_name <- .od_coerce_string(job_name)
  reason <- .od_coerce_string(reason)
  .od_require(job_name, "job_name")
  .od_require(reason, "reason")
  # as.list(): a single value must stay a JSON array
  job_params <- lapply(.od_job_params(params), as.list)
  conn <- .od_conn(conn)
  .od_git_check_repo(dir)
  root <- .od_git(c("rev-parse", "--show-toplevel"), dir)$out
  if (missing(dir)) {
    root <- .od_git_main_root(root)
    dir <- root
  }
  project <- .od_git_infer(dir, conn)$project

  spec <- ".onedev-buildspec.yml"
  if (!file.exists(file.path(root, spec))) {
    stop("Build spec '", spec, "' not found in '", root, "'.", call. = FALSE)
  }
  commit <- .od_git_snapshot(root, conn, stage = spec)
  message("Sending local changes to the server.")
  .od_git_push_snapshot(root, project, commit, conn)

  .od_tod(
    "run-job",
    query = list(currentProject = project),
    body = list(
      commitHash = commit, refName = .od_snapshot_ref, jobName = job_name,
      params = job_params, reason = reason
    ),
    method = "POST", conn = conn
  )
}
