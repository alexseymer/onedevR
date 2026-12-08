#!/usr/bin/env Rscript
# Seed the disposable OneDev playground so smoke-exports has entities to hit:
# buildspec + smoke files, second branch, tag, iteration, board, PR, job run.
#
# Usage:
#   Rscript scripts/seed-playground.R
#
# Requires .env with host/token/project. Never prints secrets.

source("scripts/_load_env.R")
pkgload::load_all(".", quiet = TRUE)

`%||%` <- function(x, y) {
  if (is.null(x) || (length(x) == 1L && !nzchar(as.character(x)[1]))) y else x
}

cfg <- od_get_config()
od_set_connection(od_connection(
  host = cfg$host,
  token = cfg$token,
  project_path = cfg$project_path,
  project_id = cfg$project_id,
  repo_url = cfg$repo_url
))

pid <- od_resolve_project_id()
stamp <- format(Sys.time(), "%Y%m%d%H%M%S")
branch_default <- as.character(od_get_default_branch())[1]
tip <- od_get_branch(branch_default)$commitHash
cat("Seeding project", od_resolve_project_path(), "id=", pid, "tip=", tip, "\n")

ok <- function(label, expr) {
  err <- tryCatch({
    force(expr)
    NULL
  }, error = function(e) conditionMessage(e))
  if (is.null(err)) {
    cat("[ok]  ", label, "\n", sep = "")
    return(invisible(TRUE))
  }
  cat("[fail]", label, "—", err, "\n")
  invisible(FALSE)
}

b64 <- function(text) {
  jsonlite::base64_enc(charToRaw(enc2utf8(paste(text, collapse = "\n"))))
}

edit_file <- function(branch, path, content, message) {
  body <- list(
    base64Content = b64(content),
    commitMessage = message
  )
  body[["@type"]] <- "FileCreateOrUpdateRequest"
  endpoint <- paste0(
    "/repositories/", pid, "/files/",
    utils::URLencode(paste0(branch, "/", path), reserved = TRUE)
  )
  # URLencode of whole branch/path may encode `/`; OneDev wants literal slashes.
  endpoint <- paste0("/repositories/", pid, "/files/", branch, "/", path)
  od_request("POST", endpoint, body = body)
}

# Minimal CI job: checkout, echo artifact, publish. Spec version varies by
# server; if the job fails to parse, smoke still gains the committed files.
buildspec <- paste(
  "version: 39",
  "jobs:",
  "- name: Smoke",
  "  steps:",
  "  - !CheckoutStep",
  "    name: checkout",
  "    cloneCredential: !DefaultCredential {}",
  "    withLfs: false",
  "    withSubmodules: false",
  "    condition: ALL_PREVIOUS_STEPS_WERE_SUCCESSFUL",
  "  - !CommandStep",
  "    name: write-artifact",
  "    runInContainer: true",
  "    image: alpine:3.20",
  "    interpreter: !DefaultInterpreter",
  "      commands: |",
  "        echo onedevr-smoke-ok > smoke-artifact.txt",
  "        cat smoke-artifact.txt",
  "    useTTY: false",
  "    condition: ALL_PREVIOUS_STEPS_WERE_SUCCESSFUL",
  "  - !PublishArtifactStep",
  "    name: publish",
  "    artifacts: smoke-artifact.txt",
  "    condition: ALL_PREVIOUS_STEPS_WERE_SUCCESSFUL",
  "  retryCondition: never",
  "  maxRetries: 0",
  "  retryDelay: 30",
  "  timeout: 3600",
  sep = "\n"
)

smoke_md <- paste(
  "# onedevr playground",
  "",
  "Disposable project for live smoke of exported `od_*` functions.",
  paste0("Seeded at ", stamp, "."),
  sep = "\n"
)

ok("write Readme.md on main", {
  edit_file(branch_default, "Readme.md", smoke_md, paste("seed: refresh readme", stamp))
})
ok("write .onedev-buildspec.yml on main", {
  edit_file(branch_default, ".onedev-buildspec.yml", buildspec, paste("seed: add Smoke job", stamp))
})
ok("write smoke/marker.txt on main", {
  edit_file(branch_default, "smoke/marker.txt", paste("seed", stamp), paste("seed: marker", stamp))
})

# Refresh tip after commits
tip <- od_get_branch(branch_default)$commitHash
pr_branch <- paste0("smoke-pr-", stamp)

ok("create branch smoke-pr-*", {
  od_request("POST", paste0("/repositories/", pid, "/branches"), body = list(
    revision = tip,
    branchName = pr_branch
  ))
})

ok("edit file on PR branch", {
  edit_file(
    pr_branch,
    "smoke/pr-note.txt",
    paste("PR seed", stamp),
    paste("seed: pr branch file", stamp)
  )
})

tag_name <- paste0("v0.0.1-smoke-", stamp)
ok("create tag", {
  od_request("POST", paste0("/repositories/", pid, "/tags"), body = list(
    revision = tip,
    tagName = tag_name,
    tagMessage = "onedevr smoke seed tag"
  ))
})

iter_name <- paste0("Smoke Sprint ", stamp)
ok("create iteration", {
  od_request("POST", "/iterations", body = list(
    projectId = as.integer(pid),
    name = iter_name,
    description = "onedevr smoke seed iteration"
  ))
})

ok("add project boardSpec", {
  setting <- od_get_project_setting()
  if (is.null(setting$issueSetting) || !is.list(setting$issueSetting)) {
    setting$issueSetting <- list()
  }
  # Empty/null baseQuery = all issues; identify by State.
  setting$issueSetting$boardSpecs <- list(list(
    name = "Smoke Board",
    backlogBaseQuery = "\"State\" is \"Open\"",
    identifyField = "State",
    columns = list("Open", "Closed")
  ))
  od_request("POST", paste0("/projects/", pid, "/setting"), body = setting)
})

ok("create pull request", {
  created <- od_create_pull_request(
    title = paste("Smoke PR", stamp),
    source_branch = pr_branch,
    target_branch = branch_default,
    description = "Seeded by scripts/seed-playground.R for export smoke coverage."
  )
  # POST /pulls returns the internal id; resolve UI number for the summary.
  number <- if (is.list(created) && !is.null(created$number)) {
    created$number
  } else {
    od_get_pull_request(as.integer(created)[1], use_internal_id = TRUE)$number
  }
  cat("      PR #", number, "\n", sep = "")
})

ok("run Smoke job", {
  od_run_job("Smoke", branch = branch_default, reason = paste("seed playground", stamp))
})

# Optional: attach iteration to newest open issue
ok("attach iteration to an issue", {
  issues <- od_query_issues(count = 5L, as_tibble = FALSE)
  if (!length(issues)) {
    issue <- od_create_issue(title = paste("Smoke seed issue", stamp), description = "seed")
    number <- issue$number
  } else {
    number <- issues[[1]]$number
  }
  od_add_issue_iterations(number, iter_name)
})

cat("\n--- after seed ---\n")
cat("branches:", paste(od_list_branches(), collapse = ", "), "\n")
cat("tags:", paste(od_list_tags(), collapse = ", "), "\n")
cat("iterations:", paste(od_list_iterations()$name, collapse = ", "), "\n")
cat("boards:", paste(od_list_boards()$name, collapse = ", "), "\n")
cat("prs:", nrow(od_query_pull_requests(count = 20L)), "\n")
cat("builds:", nrow(od_query_builds(count = 20L)), "\n")
packs <- od_query_packages(count = 20L)
cat("packages:", nrow(packs), "\n")
if (nrow(packs) < 1L) {
  cat("No packages yet. With packManagement already on, publish via registry protocol, e.g.:\n")
  cat("  Rscript scripts/seed-npm-package.R\n")
}
