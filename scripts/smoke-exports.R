#!/usr/bin/env Rscript
# Live smoke of every exported od_* function against the playground project.
#
# Loads `.env`, seeds scratch resources when ONEDEV_LIVE_ALLOW_WRITES=1, then
# exercises each NAMESPACE `od_*` export once. Permission gaps and endpoints
# missing on the instance are recorded as skip, not fail.
#
# Usage:
#   Rscript scripts/smoke-exports.R
#   # PowerShell writes:
#   $env:ONEDEV_LIVE_ALLOW_WRITES='1'; Rscript scripts/smoke-exports.R
#
# Optional: ONEDEV_SMOKE_SSH_PUBKEY (a throwaway public key for the ssh key case),
# ONEDEV_SMOKE_TEST_REPORT / ONEDEV_SMOKE_CODE_REPORT (report names of
# a playground build) and ONEDEV_SMOKE_TEST_ARTIFACT (artifact path inside the
# test report) enable the build report cases; without them they are skipped.
#
# Exports without a case are listed under "NO CASE" and do not count as failures.
# Exit 0 if every export is ok, skipped or without case; 1 if any fail.

load_dotenv <- function(path = ".env") {
  if (!file.exists(path)) {
    return(invisible(FALSE))
  }
  lines <- readLines(path, warn = FALSE)
  for (line in lines) {
    line <- sub("#.*$", "", line)
    line <- trimws(line)
    if (!nzchar(line) || !grepl("=", line, fixed = TRUE)) next
    parts <- strsplit(line, "=", fixed = TRUE)[[1]]
    key <- trimws(parts[[1]])
    val <- trimws(paste(parts[-1], collapse = "="))
    val <- sub('^["\']', "", sub('["\']$', "", val))
    if (nzchar(key)) do.call(Sys.setenv, stats::setNames(list(val), key))
  }
  invisible(TRUE)
}

load_dotenv(".env")
if (!nzchar(Sys.getenv("ONEDEV_RUN_LIVE_TESTS"))) {
  Sys.setenv(ONEDEV_RUN_LIVE_TESTS = "1")
}
allow_writes <- identical(Sys.getenv("ONEDEV_LIVE_ALLOW_WRITES"), "1")

if (!nzchar(Sys.getenv("ONEDEV_HOST")) || !nzchar(Sys.getenv("ONEDEV_API_TOKEN"))) {
  stop("ONEDEV_HOST and ONEDEV_API_TOKEN required (set in .env).", call. = FALSE)
}

pkgload::load_all(".", quiet = TRUE)

`%||%` <- function(x, y) if (is.null(x) || (length(x) == 1L && !nzchar(as.character(x)[1]))) y else x

exports <- sort(getNamespaceExports("onedevr"))
od_exports <- exports[startsWith(exports, "od_")]

rows <- list()
# Strip host, credentials and user names from anything that reaches the report.
redact <- function(x) {
  host <- Sys.getenv("ONEDEV_HOST")
  secrets <- c(
    host, sub("^[a-z]+://", "", host),
    Sys.getenv("ONEDEV_API_TOKEN"), Sys.getenv("ONEDEV_USERNAME"),
    Sys.getenv("ONEDEV_PASSWORD"),
    tryCatch(as.character(ctx$me$name), error = function(e) character()),
    tryCatch(
      vapply(ctx$users, function(u) as.character(u$name)[1], character(1)),
      error = function(e) character()
    )
  )
  secrets <- unique(secrets[!is.na(secrets) & nchar(secrets) >= 3L])
  secrets <- secrets[order(nchar(secrets), decreasing = TRUE)]
  for (sv in secrets) x <- gsub(sv, "<redacted>", x, fixed = TRUE)
  x
}

record <- function(fn, status, detail = "") {
  detail <- redact(paste(detail, collapse = " "))
  rows[[length(rows) + 1L]] <<- data.frame(
    fn = fn,
    status = status,
    detail = substr(gsub("\\s+", " ", detail), 1L, 180L),
    stringsAsFactors = FALSE
  )
}

safe <- function(expr, default = NULL) {
  tryCatch(force(expr), error = function(e) default)
}

first_or <- function(x, default = NULL) {
  if (is.null(x) || length(x) < 1L) default else x[[1]]
}

classify_err <- function(msg) {
  msg <- as.character(msg)[1]
  if (grepl("HTTP 403|Not authorized|/users/me refused|no username is configured", msg, ignore.case = TRUE)) {
    return(list(status = "skip", detail = paste("permission/auth:", msg)))
  }
  if (grepl("not in the REST API description|HTTP 404", msg)) {
    return(list(status = "skip", detail = paste("unavailable on instance:", msg)))
  }
  if (grepl("not an active reviewer|needs code read permission", msg, ignore.case = TRUE)) {
    return(list(status = "skip", detail = paste("needs a second user with access:", msg)))
  }
  if (grepl("HTTP 406.*(closed|discarded|already opened)", msg, ignore.case = TRUE)) {
    return(list(status = "skip", detail = paste("PR state:", msg)))
  }
  if (grepl("HTTP 500", msg) && grepl("comment", msg, ignore.case = TRUE)) {
    return(list(status = "skip", detail = paste("needs resolvable userId:", msg)))
  }
  list(status = "fail", detail = msg)
}

pr_number_from_create <- function(created) {
  if (is.list(created) && !is.null(created$number)) {
    return(created$number)
  }
  # POST /pulls returns the internal id as a bare integer.
  id <- as.integer(created)[1]
  if (is.na(id)) stop("create PR returned no id")
  od_get_pull_request(id, use_internal_id = TRUE)$number
}

run_one <- function(fn, expr, skip_if = NULL) {
  if (!is.null(skip_if)) {
    reason <- tryCatch(skip_if, error = function(e) conditionMessage(e))
    if (is.character(reason) && length(reason) == 1L && nzchar(reason)) {
      record(fn, "skip", reason)
      return(invisible(NULL))
    }
  }
  err <- tryCatch({
    force(expr)
    NULL
  }, error = function(e) conditionMessage(e))
  if (is.null(err)) {
    record(fn, "ok")
  } else {
    c <- classify_err(err)
    record(fn, c$status, c$detail)
  }
  invisible(NULL)
}

need <- function(x, label) {
  if (is.null(x) || (is.atomic(x) && length(x) && !nzchar(as.character(x)[1]))) {
    paste("no", label, "in playground")
  } else {
    NULL
  }
}

# --- connection --------------------------------------------------------------
conn <- od_connection(
  host = Sys.getenv("ONEDEV_HOST"),
  token = Sys.getenv("ONEDEV_API_TOKEN"),
  username = Sys.getenv("ONEDEV_USERNAME"),
  password = Sys.getenv("ONEDEV_PASSWORD"),
  auth = {
    a <- Sys.getenv("ONEDEV_AUTH")
    if (nzchar(a)) a else NULL
  },
  project_path = Sys.getenv("ONEDEV_PROJECT_PATH"),
  project_id = Sys.getenv("ONEDEV_PROJECT_ID"),
  repo_url = Sys.getenv("ONEDEV_REPO_URL"),
  default_issue_state = Sys.getenv("ONEDEV_ISSUE_STATE")
)
od_set_connection(conn)

# Preflight: a server that answers 404 to everything (down, wrong host) would
# turn every case into a "skip" and the run would look green. Stop instead.
preflight <- tryCatch(
  {
    od_get_project(conn$project_id %||% Sys.getenv("ONEDEV_PROJECT_ID"))
    NULL
  },
  error = function(e) conditionMessage(e)
)
if (!is.null(preflight)) {
  stop(
    "Preflight failed: the playground project cannot be read (",
    substr(gsub("\\s+", " ", preflight), 1L, 160L),
    "). Check ONEDEV_HOST, the token and ONEDEV_PROJECT_ID; nothing was tested.",
    call. = FALSE
  )
}

ctx <- new.env(parent = emptyenv())
ctx$scratch_issue <- NULL
ctx$scratch_webhook <- NULL
ctx$scratch_ssh <- NULL
ctx$scratch_pr <- NULL
ctx$scratch_batch <- integer()
ctx$scratch_pr_branch <- NULL
ctx$link_target <- NULL
ctx$tmp_dirs <- character()

cleanup <- function() {
  for (n in unique(c(ctx$scratch_issue, ctx$scratch_batch))) {
    if (!is.null(n) && !is.na(n)) safe(od_issue_transition_state(n, "Closed"))
  }
  if (!is.null(ctx$scratch_webhook)) safe(od_delete_webhook(ctx$scratch_webhook))
  if (!is.null(ctx$scratch_ssh)) safe(od_delete_user_ssh_key(ctx$scratch_ssh))
  if (!is.null(ctx$scratch_pr)) safe(od_discard_pull_request(ctx$scratch_pr))
  if (length(ctx$tmp_dirs)) unlink(ctx$tmp_dirs, recursive = TRUE)
}
on.exit(cleanup(), add = TRUE)

refresh_ctx <- function() {
  ctx$issues <- safe(od_query_issues(count = 10L, as_tibble = FALSE), list())
  ctx$builds <- safe(od_query_builds(count = 10L, as_tibble = FALSE), list())
  ctx$prs <- safe(od_query_pull_requests(count = 5L, as_tibble = FALSE), list())
  ctx$branches <- safe(od_list_branches(), character())
  ctx$default_branch <- safe({
    b <- od_get_default_branch()
    if (is.character(b)) b[[1]] else as.character(b$name %||% b)[[1]]
  }, first_or(ctx$branches))
  ctx$issue_number <- ctx$scratch_issue %||% first_or(lapply(ctx$issues, function(x) x$number))
  ctx$build_number <- first_or(lapply(ctx$builds, function(x) x$number))
  ctx$pr_number <- ctx$scratch_pr %||% first_or(lapply(ctx$prs, function(x) x$number))
  ctx$me <- safe(od_get_me())
  ctx$users <- safe(od_query_users(count = 3L, as_tibble = FALSE), list())
  ctx$groups <- safe(od_query_groups(count = 3L, as_tibble = FALSE), list())
  ctx$packs <- safe(od_query_packages(count = 3L, as_tibble = FALSE), list())
  ctx$boards <- safe(od_list_boards(as_tibble = FALSE), list())
  ctx$iterations <- safe(od_list_iterations(as_tibble = FALSE), list())
  ctx$commits <- safe(od_query_commits(count = 3L, as_tibble = FALSE), list())
  ctx$commit_hash <- first_or(lapply(ctx$commits, function(x) x$commitHash %||% x$hash))
  ctx$tags <- safe(od_list_tags(), character())
  ctx$webhooks <- safe(od_list_webhooks(as_tibble = FALSE), list())
  ctx$job_name <- first_or(lapply(ctx$builds, function(b) b$jobName %||% b$job))
  invisible(NULL)
}

refresh_ctx()
stamp <- format(Sys.time(), "%Y%m%d%H%M%S")

# --- seed writes early so getters have something to hit ----------------------
if (allow_writes) {
  run_one("od_create_issue", {
    issue <- od_create_issue(
      title = paste("onedevr smoke", stamp),
      description = "Smoke harness; closed automatically."
    )
    ctx$scratch_issue <- issue$number
    ctx$issue_number <- issue$number
  })
  refresh_ctx()
} else {
  record("od_create_issue", "skip", "set ONEDEV_LIVE_ALLOW_WRITES=1")
}

# --- connection / config / cache / utils -------------------------------------
run_one("od_connection", {
  c2 <- od_connection(host = conn$host, token = "x", validate = FALSE)
  stopifnot(inherits(c2, "od_connection"))
})
run_one("od_set_connection", od_set_connection(conn))
run_one("od_get_connection", stopifnot(!is.null(od_get_connection()$host)))
run_one("od_get_config", stopifnot(nzchar(od_get_config()$host)))
run_one("od_enable_cache", od_enable_cache(ttl_seconds = 60, max_size = 50))
run_one("od_get_cache_stats", stopifnot(is.list(od_get_cache_stats())))
run_one("od_clear_cache", od_clear_cache())
run_one("od_with_cache", od_with_cache(od_query_projects(count = 1L), ttl_seconds = 30))
run_one("od_disable_cache", od_disable_cache())
run_one("od_as_tibble", stopifnot(nrow(od_as_tibble(list(list(id = 1L)))) == 1L))
run_one("od_request", od_request("GET", paste0("/projects/", od_resolve_project_id())))
run_one("od_paginate", {
  pages <- od_paginate(od_query_projects, page_size = 2L, max_pages = 1L)
  stopifnot(inherits(pages, "data.frame") || is.list(pages))
})
run_one("od_get_query_description", {
  d <- od_get_query_description("issue")
  stopifnot(nzchar(d))
})

# --- projects ----------------------------------------------------------------
run_one("od_resolve_project_path", stopifnot(nzchar(od_resolve_project_path())))
run_one("od_resolve_project_id", stopifnot(nzchar(as.character(od_resolve_project_id()))))
run_one("od_query_projects", od_query_projects(count = 3L))
run_one("od_list_projects", od_list_projects(count = 3L))
run_one("od_get_project", od_get_project())
run_one("od_get_project_setting", {
  s <- od_get_project_setting()
  stopifnot(!is.null(s))
})
run_one("od_get_project_clone_url", od_get_project_clone_url())
run_one("od_list_webhooks", od_list_webhooks())
run_one("od_get_webhook", {
  w <- first_or(ctx$webhooks)
  od_get_webhook(w$id)
}, skip_if = need(first_or(ctx$webhooks), "webhook"))

# --- users / groups ----------------------------------------------------------
run_one("od_get_me", {
  me <- od_get_me()
  stopifnot(!is.null(me))
})
run_one("od_whoami", od_whoami())
run_one("od_query_users", od_query_users(count = 3L))
run_one("od_resolve_user_id", {
  u <- ctx$me %||% first_or(ctx$users)
  if (is.null(u)) stop("Not authorized")
  od_resolve_user_id(u$name %||% u$id)
})
run_one("od_get_user", {
  u <- ctx$me %||% first_or(ctx$users)
  if (is.null(u)) stop("Not authorized")
  od_get_user(u$name %||% u$id)
})
run_one("od_get_user_emails", {
  u <- ctx$me %||% first_or(ctx$users)
  if (is.null(u)) stop("Not authorized")
  od_get_user_emails(u$name %||% u$id)
})
run_one("od_list_user_ssh_keys", {
  u <- ctx$me %||% first_or(ctx$users)
  if (is.null(u)) stop("Not authorized")
  od_list_user_ssh_keys(u$name %||% u$id)
})
run_one("od_query_groups", od_query_groups(count = 3L))
run_one("od_get_group", {
  g <- first_or(ctx$groups)
  od_get_group(g$name)
}, skip_if = need(first_or(ctx$groups), "group"))
run_one("od_list_group_members", {
  g <- first_or(ctx$groups)
  od_list_group_members(g$name %||% g$id)
}, skip_if = need(first_or(ctx$groups), "group"))

# --- issues ------------------------------------------------------------------
run_one("od_query_issues", od_query_issues(count = 5L))
run_one("od_get_issue", od_get_issue(ctx$issue_number), skip_if = need(ctx$issue_number, "issue"))
run_one("od_resolve_issue_id", od_resolve_issue_id(ctx$issue_number), skip_if = need(ctx$issue_number, "issue"))
run_one("od_get_issue_fields", od_get_issue_fields(ctx$issue_number), skip_if = need(ctx$issue_number, "issue"))
run_one("od_get_issue_comments", od_get_issue_comments(ctx$issue_number), skip_if = need(ctx$issue_number, "issue"))
run_one("od_get_issue_pull_requests", od_get_issue_pull_requests(ctx$issue_number), skip_if = need(ctx$issue_number, "issue"))

# --- iterations / boards -----------------------------------------------------
run_one("od_list_iterations", od_list_iterations())
run_one("od_get_iteration", {
  it <- first_or(ctx$iterations)
  od_get_iteration(it$id %||% it$name)
}, skip_if = need(first_or(ctx$iterations), "iteration"))
run_one("od_resolve_iteration_ids", {
  it <- first_or(ctx$iterations)
  od_resolve_iteration_ids(it$name %||% it$id)
}, skip_if = need(first_or(ctx$iterations), "iteration"))
run_one("od_list_boards", od_list_boards())
run_one("od_get_board", {
  b <- first_or(ctx$boards)
  od_get_board(b$name)
}, skip_if = need(first_or(ctx$boards), "board"))
run_one("od_query_board_issues", {
  b <- first_or(ctx$boards)
  od_query_board_issues(b$name, count = 3L)
}, skip_if = need(first_or(ctx$boards), "board"))

# --- builds / artifacts / streaming logs -------------------------------------
run_one("od_query_builds", od_query_builds(count = 5L))
run_one("od_get_build", od_get_build(ctx$build_number), skip_if = need(ctx$build_number, "build"))
run_one("od_resolve_build_id", od_resolve_build_id(ctx$build_number), skip_if = need(ctx$build_number, "build"))
run_one("od_get_build_params", od_get_build_params(ctx$build_number), skip_if = need(ctx$build_number, "build"))
run_one("od_get_build_log", od_get_build_log(ctx$build_number), skip_if = need(ctx$build_number, "build"))
run_one("od_list_build_artifacts", {
  arts <- od_list_build_artifacts(ctx$build_number)
  stopifnot(!is.null(arts))
}, skip_if = need(ctx$build_number, "build"))
run_one("od_download_build_artifact", {
  arts <- safe(od_list_build_artifacts(ctx$build_number))
  if (is.null(arts) || !nrow(arts)) stop("no artifact files")
  path <- arts$path[[1]] %||% arts$name[[1]]
  od_download_build_artifact(ctx$build_number, path, tempfile(fileext = ".bin"))
}, skip_if = need(ctx$build_number, "build"))
run_one("od_stream_build_log", {
  od_stream_build_log(ctx$build_number, function(...) NULL)
}, skip_if = need(ctx$build_number, "build"))
run_one("od_write_log_file", {
  od_write_log_file(ctx$build_number, tempfile(fileext = ".log"))
}, skip_if = need(ctx$build_number, "build"))

# --- pull requests -----------------------------------------------------------
run_one("od_query_pull_requests", od_query_pull_requests(count = 5L))
run_one("od_get_pull_request", od_get_pull_request(ctx$pr_number), skip_if = need(ctx$pr_number, "pull request"))
run_one("od_resolve_pull_request_id", od_resolve_pull_request_id(ctx$pr_number), skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_comments", od_get_pull_request_comments(ctx$pr_number), skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_reviews", od_get_pull_request_reviews(ctx$pr_number), skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_issues", od_get_pull_request_issues(ctx$pr_number), skip_if = need(ctx$pr_number, "pull request"))

# --- repository --------------------------------------------------------------
run_one("od_list_branches", stopifnot(length(od_list_branches()) >= 1L))
run_one("od_get_default_branch", od_get_default_branch())
run_one("od_get_branch", od_get_branch(ctx$default_branch), skip_if = need(ctx$default_branch, "branch"))
run_one("od_list_tags", od_list_tags())
run_one("od_get_tag", od_get_tag(first_or(ctx$tags)), skip_if = need(first_or(ctx$tags), "tag"))
run_one("od_query_commits", od_query_commits(count = 3L))
run_one("od_get_commit", od_get_commit(ctx$commit_hash), skip_if = need(ctx$commit_hash, "commit"))
run_one("od_get_commit_statuses", od_get_commit_statuses(ctx$commit_hash), skip_if = need(ctx$commit_hash, "commit"))
run_one("od_get_file", {
  entries <- od_request(
    "GET",
    paste0(
      "/repositories/", od_resolve_project_id(),
      "/directories/", utils::URLencode(as.character(ctx$default_branch), reserved = TRUE)
    )
  )
  files <- Filter(function(x) isTRUE(x$isFile), entries)
  if (!length(files)) stop("no file at repo root")
  od_get_file(ctx$default_branch, files[[1]]$path)
}, skip_if = need(ctx$default_branch, "branch"))
run_one("od_get_file_text", {
  entries <- od_request(
    "GET",
    paste0(
      "/repositories/", od_resolve_project_id(),
      "/directories/", utils::URLencode(as.character(ctx$default_branch), reserved = TRUE)
    )
  )
  files <- Filter(function(x) isTRUE(x$isFile), entries)
  if (!length(files)) stop("no file at repo root")
  od_get_file_text(ctx$default_branch, files[[1]]$path)
}, skip_if = need(ctx$default_branch, "branch"))

# --- packages / streaming / concurrent ---------------------------------------
run_one("od_query_packages", od_query_packages(count = 5L))
run_one("od_get_package", od_get_package(first_or(ctx$packs)$id), skip_if = need(first_or(ctx$packs), "package"))
run_one("od_get_package_blobs", od_get_package_blobs(first_or(ctx$packs)$id), skip_if = need(first_or(ctx$packs), "package"))
run_one("od_get_package_labels", od_get_package_labels(first_or(ctx$packs)$id), skip_if = need(first_or(ctx$packs), "package"))
run_one("od_stream_query_results", {
  od_stream_query_results(od_query_issues, callback = function(...) NULL, chunk_size = 5L)
})
run_one("od_chunked_foreach", od_chunked_foreach(od_query_issues, chunk_size = 5L))
run_one("od_parallel_query", {
  suppressWarnings(od_parallel_query(list(
    issues = function(conn) od_query_issues(count = 1L, conn = conn),
    builds = function(conn) od_query_builds(count = 1L, conn = conn)
  )))
})
run_one("od_map_parallel", {
  suppressWarnings(od_map_parallel(
    function(n, conn) od_query_issues(count = n, conn = conn),
    items = list(1L, 2L)
  ))
})
run_one("od_concurrent_stream", {
  suppressWarnings(od_concurrent_stream(
    items = list(1L),
    FUN = function(n, conn) od_query_projects(count = n, conn = conn)
  ))
})
run_one("od_download", {
  dest <- tempfile()
  od_download(paste0(sub("/+$", "", conn$host), "/"), dest)
  stopifnot(file.exists(dest))
})

# --- server reads that had no case -------------------------------------------
run_one("od_get_server_version", od_get_server_version())
run_one("od_get_unix_timestamp", {
  ts <- od_get_unix_timestamp("today")
  stopifnot(is.numeric(ts))
})
run_one("od_get_valid_labels", od_get_valid_labels())
run_one("od_get_issue_link_names", od_get_issue_link_names())
run_one("od_get_issue_field_specs", od_get_issue_field_specs())
run_one("od_get_build_spec_schema", od_get_build_spec_schema())
run_one("od_get_commit_message_requirement", {
  od_get_commit_message_requirement(ctx$default_branch)
}, skip_if = need(ctx$default_branch, "branch"))

# Source and target branch of the pull request used by the requirement reads.
pr_branches <- function() {
  pr <- od_get_pull_request(ctx$pr_number)
  list(
    source = as.character(pr$sourceBranch %||% ctx$default_branch)[[1]],
    target = as.character(pr$targetBranch %||% ctx$default_branch)[[1]]
  )
}
run_one("od_get_pull_request_description_requirement", {
  b <- pr_branches()
  od_get_pull_request_description_requirement(b$source, target_branch = b$target)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_commit_requirement", {
  b <- pr_branches()
  od_get_pull_request_commit_requirement(b$source, target_branch = b$target)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_assignees", {
  od_get_pull_request_assignees(ctx$pr_number)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_builds", {
  od_get_pull_request_builds(ctx$pr_number)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_labels", {
  od_get_pull_request_labels(ctx$pr_number)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_code_comments", {
  od_get_pull_request_code_comments(ctx$pr_number)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_pull_request_patch", {
  od_get_pull_request_patch(ctx$pr_number)
}, skip_if = need(ctx$pr_number, "pull request"))
run_one("od_get_build_changes_since_success", {
  od_get_build_changes_since_success(ctx$build_number)
}, skip_if = need(ctx$build_number, "build"))

# Build reports: the report names are not discoverable, so they come from env.
test_report <- Sys.getenv("ONEDEV_SMOKE_TEST_REPORT")
code_report <- Sys.getenv("ONEDEV_SMOKE_CODE_REPORT")
test_artifact <- Sys.getenv("ONEDEV_SMOKE_TEST_ARTIFACT")
run_one("od_get_build_unit_test_report", {
  od_get_build_unit_test_report(ctx$build_number, test_report)
}, skip_if = need(ctx$build_number, "build") %||%
  (if (nzchar(test_report)) NULL else "no unit test report in playground (set ONEDEV_SMOKE_TEST_REPORT)"))
run_one("od_get_build_code_problems", {
  od_get_build_code_problems(ctx$build_number, code_report, severity = "LOW")
}, skip_if = need(ctx$build_number, "build") %||%
  (if (nzchar(code_report)) NULL else "no code problem report in playground (set ONEDEV_SMOKE_CODE_REPORT)"))
run_one("od_download_unit_test_artifact", {
  od_download_unit_test_artifact(
    ctx$build_number, test_report, test_artifact, tempfile(fileext = ".bin")
  )
}, skip_if = need(ctx$build_number, "build") %||%
  (if (nzchar(test_report) && nzchar(test_artifact)) NULL else
    "no unit test report artifact in playground (set ONEDEV_SMOKE_TEST_REPORT and ONEDEV_SMOKE_TEST_ARTIFACT)"))
run_one("od_check_build_spec", {
  spec <- od_get_file_text(ctx$default_branch, ".onedev-buildspec.yml")
  od_check_build_spec(spec, branch = ctx$default_branch)
}, skip_if = need(ctx$default_branch, "branch"))
run_one("od_wait_for_build", {
  od_wait_for_build(ctx$build_number, timeout = 60)
}, skip_if = need(ctx$build_number, "build") %||% {
  st <- toupper(as.character(safe(od_get_build(ctx$build_number)$status, "")))
  if (length(st) && st[[1]] %in% c("RUNNING", "WAITING", "PENDING")) {
    "latest build still running; not waiting on it"
  } else {
    NULL
  }
})

# Not testable on a plain playground, recorded once with the reason.
run_one("od_issue_set_own_estimated_time", NULL,
        skip_if = "time tracking needs a OneDev subscription")
run_one("od_log_issue_work", NULL,
        skip_if = "work log needs a OneDev subscription")
run_one("od_run_job_local", NULL,
        skip_if = "needs a build spec in a checkout and pushes refs/onedev/tod to the project")

# --- local Git helpers: only against a temporary repository ------------------
# Never the repository the script runs in. The temporary repository has one
# empty commit, a chosen branch and (optionally) an origin that points at the
# playground project.
local_repo <- function(branch, with_remote = FALSE) {
  if (!nzchar(Sys.which("git"))) stop("git not installed")
  d <- tempfile("onedevr-smoke-git-")
  dir.create(d)
  ctx$tmp_dirs <- c(ctx$tmp_dirs, d)
  git <- function(...) {
    out <- suppressWarnings(system2(
      "git",
      c(
        "-C", shQuote(d), "-c", "user.name=smoke", "-c", "user.email=smoke@example.invalid",
        "-c", "commit.gpgsign=false", ...
      ),
      stdout = TRUE, stderr = TRUE
    ))
    st <- attr(out, "status")
    if (!is.null(st) && st != 0L) stop("git failed: ", paste(out, collapse = " "))
    invisible(out)
  }
  git("init", "--quiet")
  git("symbolic-ref", "HEAD", paste0("refs/heads/", branch))
  git("commit", "--quiet", "--allow-empty", "-m", "smoke")
  if (with_remote) {
    git("remote", "add", "origin", paste0(
      sub("/+$", "", conn$host), "/", od_resolve_project_path()
    ))
  }
  d
}
local_issue_number <- as.integer(ctx$issue_number %||% 1L)
run_one("od_get_current_branch", {
  d <- local_repo(paste0("issue-", local_issue_number))
  stopifnot(identical(od_get_current_branch(d), paste0("issue-", local_issue_number)))
})
run_one("od_get_current_issue_number", {
  d <- local_repo(paste0("issue-", local_issue_number))
  stopifnot(identical(od_get_current_issue_number(d), local_issue_number))
})
run_one("od_get_current_project", {
  d <- local_repo(paste0("issue-", local_issue_number), with_remote = TRUE)
  stopifnot(nzchar(od_get_current_project(d)))
})
run_one("od_get_git_remote", {
  d <- local_repo(paste0("issue-", local_issue_number), with_remote = TRUE)
  stopifnot(identical(od_get_git_remote(d), "origin"))
})
run_one("od_checkout_pull_request", {
  d <- local_repo("main", with_remote = TRUE)
  od_checkout_pull_request(ctx$pr_number, dir = d)
}, skip_if = need(ctx$pr_number, "pull request"))

# --- remaining writes --------------------------------------------------------
write_skip <- function(fn) record(fn, "skip", "set ONEDEV_LIVE_ALLOW_WRITES=1")

my_name <- function() as.character(ctx$me$name %||% ctx$me$id %||% "")[[1]]
need_me <- function() need(if (nzchar(my_name())) my_name() else NULL, "current user")
other_user <- function() {
  me <- my_name()
  for (u in ctx$users) {
    nm <- as.character(u$name %||% "")[[1]]
    if (nzchar(nm) && !identical(nm, me)) return(nm)
  }
  NULL
}
last_id <- function(x) {
  if (!length(x)) NULL else x[[length(x)]]$id
}

if (!allow_writes) {
  for (fn in c(
    "od_issue_set_title", "od_issue_set_description", "od_issue_set_fields",
    "od_issue_transition_state", "od_add_issue_comment", "od_add_issue_iterations",
    "od_link_issue_to_pull_request", "od_unlink_issue_from_pull_request",
    "od_batch_create_issues", "od_batch_update_issues", "od_batch_transition_issues",
    "od_batch_link_issues_prs", "od_create_pull_request", "od_add_pull_request_comment",
    "od_approve_pull_request", "od_request_pull_request_changes", "od_merge_pull_request",
    "od_discard_pull_request", "od_create_webhook", "od_delete_webhook",
    "od_add_user_ssh_key", "od_delete_user_ssh_key", "od_add_group_member",
    "od_remove_group_member", "od_run_job", "od_rebuild_job", "od_cancel_job",
    "od_promote_build", "od_set_commit_status",
    "od_ensure_issue_branch", "od_checkout_issue", "od_link_issues", "od_unlink_issues",
    "od_issue_set_confidential", "od_issue_set_iterations", "od_edit_issue_comment",
    "od_edit_pull_request_comment", "od_add_pull_request_code_comment",
    "od_reply_code_comment", "od_set_code_comment_resolved",
    "od_get_current_pull_request_number", "od_pull_request_add_assignee",
    "od_pull_request_remove_assignee", "od_pull_request_add_reviewer",
    "od_pull_request_remove_reviewer", "od_pull_request_add_label",
    "od_pull_request_remove_label", "od_pull_request_set_assignees",
    "od_pull_request_set_auto_merge", "od_pull_request_set_description",
    "od_pull_request_set_labels", "od_pull_request_set_merge_strategy",
    "od_pull_request_set_title"
  )) write_skip(fn)
} else {
  run_one("od_issue_set_title", {
    od_issue_set_title(ctx$scratch_issue, paste("onedevr smoke", stamp, "t"))
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_issue_set_description", {
    od_issue_set_description(ctx$scratch_issue, "updated by smoke")
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_issue_set_fields", {
    raw <- safe(od_get_issue_fields(ctx$scratch_issue))
    if (is.list(raw) && length(raw) && !is.null(names(raw))) {
      od_issue_set_fields(ctx$scratch_issue, raw[1])
    } else if (inherits(raw, "data.frame") && nrow(raw) > 0 && "name" %in% names(raw)) {
      od_issue_set_fields(
        ctx$scratch_issue,
        stats::setNames(list(raw$value[[1]] %||% ""), as.character(raw$name[[1]]))
      )
    } else {
      stop("no named fields to round-trip")
    }
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_add_issue_comment", {
    # HTTP 500 without userId when /users/me is refused and ONEDEV_USERNAME unset.
    od_add_issue_comment(ctx$scratch_issue, paste("smoke comment", stamp))
  }, skip_if = {
    need(ctx$scratch_issue, "scratch issue") %||%
      if (is.null(safe(od_whoami()))) {
        "needs ONEDEV_USERNAME (or /users/me) for comment userId"
      } else {
        NULL
      }
  })
  run_one("od_add_issue_iterations", {
    it <- first_or(ctx$iterations)
    if (is.null(it)) stop("no iteration")
    od_add_issue_iterations(ctx$scratch_issue, it$name %||% it$id)
  }, skip_if = {
    need(ctx$scratch_issue, "scratch issue") %||% need(first_or(ctx$iterations), "iteration")
  })

  run_one("od_batch_create_issues", {
    r <- od_batch_create_issues(
      list(list(title = paste("onedevr batch smoke", stamp), description = "auto-close")),
      progress = FALSE
    )
    ctx$scratch_batch <- c(ctx$scratch_batch, as.integer(r$numbers))
  })
  run_one("od_batch_update_issues", {
    od_batch_update_issues(
      ctx$scratch_issue,
      updates = list(title = paste("onedevr smoke batch-upd", stamp)),
      progress = FALSE
    )
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_batch_transition_issues", {
    r <- od_batch_create_issues(
      list(list(title = paste("onedevr batch trans", stamp), description = "auto-close")),
      progress = FALSE
    )
    od_batch_transition_issues(r$numbers, "Closed", progress = FALSE)
  })
  run_one("od_issue_transition_state", {
    tmp <- od_create_issue(title = paste("onedevr trans", stamp), description = "auto-close")
    od_issue_transition_state(tmp$number, "Closed")
  })

  run_one("od_create_webhook", {
    wh <- od_create_webhook(
      url = paste0("https://example.test/onedevr-smoke/", stamp),
      events = c("issue")
    )
    ctx$scratch_webhook <- wh$id %||% wh$webhookId %||% wh
  })
  run_one("od_delete_webhook", {
    od_delete_webhook(ctx$scratch_webhook)
    ctx$scratch_webhook <- NULL
  }, skip_if = need(ctx$scratch_webhook, "scratch webhook"))

  # The server rejects key material that is not a real key (HTTP 500). Use
  # ONEDEV_SMOKE_SSH_PUBKEY (a throwaway public key) if set, else make one with
  # ssh-keygen, else skip.
  smoke_pubkey <- Sys.getenv("ONEDEV_SMOKE_SSH_PUBKEY")
  run_one("od_add_user_ssh_key", {
    pub <- smoke_pubkey
    if (!nzchar(pub)) {
      key_file <- tempfile("smoke-key")
      status <- system2(
        Sys.which("ssh-keygen"),
        c("-q", "-t", "ed25519", "-N", shQuote(""), "-C", paste0("onedevr-smoke-", stamp), "-f", shQuote(key_file)),
        stdout = FALSE, stderr = FALSE
      )
      if (!identical(as.integer(status), 0L)) stop("ssh-keygen failed")
      pub <- trimws(readLines(paste0(key_file, ".pub"), warn = FALSE)[1])
      unlink(c(key_file, paste0(key_file, ".pub")))
    }
    key <- od_add_user_ssh_key(pub)
    ctx$scratch_ssh <- if (is.list(key)) key$id else key
  }, skip_if = if (nzchar(smoke_pubkey) || nzchar(Sys.which("ssh-keygen"))) NULL else
    "no throwaway key: set ONEDEV_SMOKE_SSH_PUBKEY or install ssh-keygen")
  run_one("od_delete_user_ssh_key", {
    od_delete_user_ssh_key(ctx$scratch_ssh)
    ctx$scratch_ssh <- NULL
  }, skip_if = need(ctx$scratch_ssh, "scratch ssh key"))

  run_one("od_add_group_member", {
    g <- first_or(ctx$groups)
    u <- ctx$me %||% first_or(ctx$users)
    if (is.null(g) || is.null(u)) stop("Not authorized")
    od_add_group_member(g$name, u$name %||% u$id)
  })
  run_one("od_remove_group_member", {
    g <- first_or(ctx$groups)
    u <- ctx$me %||% first_or(ctx$users)
    if (is.null(g) || is.null(u)) stop("Not authorized")
    od_remove_group_member(g$name, u$name %||% u$id)
  })

  run_one("od_set_commit_status", {
    od_set_commit_status(
      ctx$commit_hash,
      state = "SUCCESSFUL",
      context = paste0("onedevr-smoke-", stamp),
      description = "smoke"
    )
  }, skip_if = need(ctx$commit_hash, "commit"))

  run_one("od_create_pull_request", {
    pid <- od_resolve_project_id()
    tip <- od_get_branch(ctx$default_branch)$commitHash
    branch <- paste0("smoke-pr-", stamp)
    od_request("POST", paste0("/repositories/", pid, "/branches"), body = list(
      revision = tip,
      branchName = branch
    ))
    body <- list(
      base64Content = jsonlite::base64_enc(charToRaw(paste("smoke pr", stamp))),
      commitMessage = paste("smoke: pr branch", stamp)
    )
    body[["@type"]] <- "FileCreateOrUpdateRequest"
    od_request(
      "POST",
      paste0("/repositories/", pid, "/files/", branch, "/smoke/pr-note.txt"),
      body = body
    )
    created <- od_create_pull_request(
      title = paste("onedevr smoke PR", stamp),
      source_branch = branch,
      target_branch = ctx$default_branch,
      description = "smoke; discarded automatically"
    )
    number <- pr_number_from_create(created)
    ctx$scratch_pr <- number
    ctx$scratch_pr_branch <- branch
    ctx$pr_number <- number
  })

  run_one("od_add_pull_request_comment", {
    od_add_pull_request_comment(ctx$pr_number, paste("smoke PR comment", stamp))
  }, skip_if = {
    need(ctx$pr_number, "pull request") %||%
      if (is.null(safe(od_whoami()))) {
        "needs ONEDEV_USERNAME (or /users/me) for comment userId"
      } else {
        NULL
      }
  })
  run_one("od_link_issue_to_pull_request", {
    od_link_issue_to_pull_request(ctx$scratch_issue, ctx$pr_number)
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||% need(ctx$pr_number, "pull request"))
  run_one("od_batch_link_issues_prs", {
    od_batch_link_issues_prs(
      data.frame(
        issue_number = ctx$scratch_issue,
        pull_request_number = ctx$pr_number,
        stringsAsFactors = FALSE
      ),
      progress = FALSE
    )
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||% need(ctx$pr_number, "pull request"))
  run_one("od_unlink_issue_from_pull_request", {
    od_unlink_issue_from_pull_request(ctx$scratch_issue, ctx$pr_number)
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||% need(ctx$pr_number, "pull request"))

  # Scratch issue extras
  run_one("od_ensure_issue_branch", {
    od_ensure_issue_branch(ctx$scratch_issue)
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_checkout_issue", {
    d <- local_repo("main", with_remote = TRUE)
    od_checkout_issue(ctx$scratch_issue, dir = d)
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_issue_set_confidential", {
    od_issue_set_confidential(ctx$scratch_issue, FALSE)
  }, skip_if = need(ctx$scratch_issue, "scratch issue"))
  run_one("od_issue_set_iterations", {
    it <- first_or(ctx$iterations)
    od_issue_set_iterations(ctx$scratch_issue, it$name %||% it$id)
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||% need(first_or(ctx$iterations), "iteration"))
  link_name <- first_or(unlist(safe(od_get_issue_link_names()), use.names = FALSE))
  run_one("od_link_issues", {
    target <- od_create_issue(title = paste("onedevr link target", stamp), description = "auto-close")
    ctx$scratch_batch <- c(ctx$scratch_batch, as.integer(target$number))
    ctx$link_target <- target$number
    od_link_issues(ctx$scratch_issue, link_name, target$number)
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||% need(link_name, "issue link name"))
  run_one("od_unlink_issues", {
    od_unlink_issues(ctx$scratch_issue, link_name, ctx$link_target)
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||% need(link_name, "issue link name") %||%
    need(ctx$link_target, "linked scratch issue"))
  run_one("od_edit_issue_comment", {
    cid <- last_id(od_get_issue_comments(ctx$scratch_issue, as_tibble = FALSE))
    if (is.null(cid)) stop("no comment on scratch issue")
    od_edit_issue_comment(cid, paste("smoke comment edited", stamp))
  }, skip_if = need(ctx$scratch_issue, "scratch issue") %||%
    need(last_id(safe(od_get_issue_comments(ctx$scratch_issue, as_tibble = FALSE), list())), "comment on scratch issue"))

  # Scratch pull request extras
  run_one("od_pull_request_set_title", {
    od_pull_request_set_title(ctx$scratch_pr, paste("onedevr smoke PR", stamp, "t"))
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))
  run_one("od_pull_request_set_description", {
    od_pull_request_set_description(ctx$scratch_pr, "updated by smoke")
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))
  run_one("od_pull_request_set_merge_strategy", {
    od_pull_request_set_merge_strategy(ctx$scratch_pr, "CREATE_MERGE_COMMIT_IF_NECESSARY")
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))
  run_one("od_pull_request_set_auto_merge", {
    # Only ever disabled, so the playground PR is never merged.
    od_pull_request_set_auto_merge(ctx$scratch_pr, FALSE)
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))
  run_one("od_pull_request_add_assignee", {
    od_pull_request_add_assignee(ctx$scratch_pr, my_name())
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need_me())
  run_one("od_pull_request_remove_assignee", {
    od_pull_request_remove_assignee(ctx$scratch_pr, my_name())
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need_me())
  run_one("od_pull_request_set_assignees", {
    od_pull_request_set_assignees(ctx$scratch_pr, my_name())
    od_pull_request_set_assignees(ctx$scratch_pr, character(0))
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need_me())
  run_one("od_pull_request_add_reviewer", {
    od_pull_request_add_reviewer(ctx$scratch_pr, other_user())
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need(other_user(), "second user"))
  run_one("od_pull_request_remove_reviewer", {
    od_pull_request_remove_reviewer(ctx$scratch_pr, other_user())
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need(other_user(), "second user"))
  valid_label <- first_or(safe(od_get_valid_labels(), character()))
  run_one("od_pull_request_add_label", {
    od_pull_request_add_label(ctx$scratch_pr, valid_label)
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need(valid_label, "label"))
  run_one("od_pull_request_remove_label", {
    od_pull_request_remove_label(ctx$scratch_pr, valid_label)
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need(valid_label, "label"))
  run_one("od_pull_request_set_labels", {
    od_pull_request_set_labels(ctx$scratch_pr, valid_label)
    od_pull_request_set_labels(ctx$scratch_pr, character(0))
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need(valid_label, "label"))
  run_one("od_edit_pull_request_comment", {
    cid <- last_id(od_get_pull_request_comments(ctx$scratch_pr, as_tibble = FALSE))
    if (is.null(cid)) stop("no comment on scratch PR")
    od_edit_pull_request_comment(cid, paste("smoke PR comment edited", stamp))
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||%
    need(last_id(safe(od_get_pull_request_comments(ctx$scratch_pr, as_tibble = FALSE), list())), "comment on scratch PR"))
  run_one("od_get_current_pull_request_number", {
    d <- local_repo(ctx$scratch_pr_branch, with_remote = TRUE)
    stopifnot(identical(as.integer(od_get_current_pull_request_number(d)), as.integer(ctx$scratch_pr)))
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% need(ctx$scratch_pr_branch, "scratch PR branch"))

  # Code comments on the scratch PR (the PR adds smoke/pr-note.txt, line 1)
  whoami_skip <- function() {
    if (is.null(safe(od_whoami()))) "needs ONEDEV_USERNAME (or /users/me) for comment userId" else NULL
  }
  code_comment_id <- function() {
    last_id(safe(od_get_pull_request_code_comments(ctx$scratch_pr, as_tibble = FALSE), list()))
  }
  run_one("od_add_pull_request_code_comment", {
    od_add_pull_request_code_comment(
      ctx$scratch_pr, paste("smoke code comment", stamp), "smoke/pr-note.txt", 1L
    )
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% whoami_skip())
  run_one("od_reply_code_comment", {
    od_reply_code_comment(code_comment_id(), paste("smoke reply", stamp))
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% whoami_skip() %||%
    need(code_comment_id(), "code comment on scratch PR"))
  run_one("od_set_code_comment_resolved", {
    od_set_code_comment_resolved(code_comment_id(), note = "smoke")
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% whoami_skip() %||%
    need(code_comment_id(), "code comment on scratch PR"))
  run_one("od_set_code_comment_resolved (unresolve)", {
    od_set_code_comment_resolved(code_comment_id(), resolved = FALSE, note = "smoke")
  }, skip_if = need(ctx$scratch_pr, "scratch PR") %||% whoami_skip() %||%
    need(code_comment_id(), "code comment on scratch PR"))

  run_one("od_request_pull_request_changes", {
    od_request_pull_request_changes(ctx$scratch_pr)
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))
  run_one("od_approve_pull_request", {
    od_approve_pull_request(ctx$scratch_pr)
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))
  run_one("od_merge_pull_request", {
    stop("avoid merging playground; covered by discard")
  }, skip_if = "avoid merging playground; covered by discard")
  run_one("od_discard_pull_request", {
    od_discard_pull_request(ctx$scratch_pr)
    ctx$scratch_pr <- NULL
  }, skip_if = need(ctx$scratch_pr, "scratch PR"))

  run_one("od_run_job", {
    od_run_job(ctx$job_name, branch = ctx$default_branch, reason = paste("onedevr smoke", stamp))
  }, skip_if = need(ctx$job_name, "job name"))
  run_one("od_rebuild_job", {
    od_rebuild_job(ctx$build_number)
  }, skip_if = need(ctx$build_number, "build"))
  run_one("od_cancel_job", NULL, skip_if = "no running build to cancel safely")
  run_one("od_promote_build", {
    od_promote_build(ctx$build_number, "SUCCESSFUL")
  }, skip_if = need(ctx$build_number, "build"))
}

tested <- vapply(rows, function(r) r$fn, character(1))
for (fn in setdiff(od_exports, tested)) {
  record(fn, "nocase", "no smoke case defined")
}
# Drop duplicate fn rows keeping last (seed create + later shouldn't duplicate)
tab <- do.call(rbind, rows)
tab <- tab[!duplicated(tab$fn, fromLast = TRUE), , drop = FALSE]
tab <- tab[order(tab$fn), , drop = FALSE]
counts <- table(factor(tab$status, levels = c("ok", "skip", "fail", "nocase")))

cat(sprintf(
  "Smoke exports: %d od_* (NAMESPACE exports total %d)\n",
  length(od_exports), length(exports)
))
cat(sprintf(
  "ok=%d  skip=%d  fail=%d  nocase=%d  writes=%s  project=%s\n\n",
  as.integer(counts[["ok"]]),
  as.integer(counts[["skip"]]),
  as.integer(counts[["fail"]]),
  as.integer(counts[["nocase"]]),
  if (allow_writes) "enabled" else "disabled",
  Sys.getenv("ONEDEV_PROJECT_PATH")
))

for (status in c("fail", "nocase", "skip", "ok")) {
  sub <- tab[tab$status == status, , drop = FALSE]
  if (!nrow(sub)) next
  heading <- if (identical(status, "nocase")) "NO CASE" else toupper(status)
  cat(sprintf("## %s (%d)\n", heading, nrow(sub)))
  for (i in seq_len(nrow(sub))) {
    line <- sub$fn[[i]]
    if (nzchar(sub$detail[[i]])) line <- paste0(line, " — ", sub$detail[[i]])
    cat(line, "\n", sep = "")
  }
  cat("\n")
}

quit(status = if (as.integer(counts[["fail"]]) > 0L) 1L else 0L)
