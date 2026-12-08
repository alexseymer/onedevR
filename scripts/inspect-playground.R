#!/usr/bin/env Rscript
source("scripts/_load_env.R")
pkgload::load_all(".", quiet = TRUE)
cfg <- od_get_config()
od_set_connection(od_connection(
  host = cfg$host,
  token = cfg$token,
  project_path = cfg$project_path,
  project_id = cfg$project_id,
  repo_url = cfg$repo_url
))
cat("project:", od_resolve_project_path(), "id=", od_resolve_project_id(), "\n")
cat("branches:", paste(od_list_branches(), collapse = ", "), "\n")
cat("default:", as.character(od_get_default_branch())[1], "\n")
cat("tags:", paste(od_list_tags(), collapse = ", "), "\n")
cat("issues:", nrow(od_query_issues(count = 20L)), "\n")
cat("builds:", nrow(od_query_builds(count = 20L)), "\n")
cat("prs:", nrow(od_query_pull_requests(count = 20L)), "\n")
cat("iterations:", nrow(od_list_iterations()), "\n")
cat("boards:", nrow(od_list_boards()), "\n")
cat("packages:", nrow(od_query_packages(count = 20L)), "\n")
branch <- as.character(od_get_default_branch())[1]
entries <- tryCatch(
  od_request(
    "GET",
    paste0(
      "/repositories/", od_resolve_project_id(),
      "/directories/", utils::URLencode(branch, reserved = TRUE)
    )
  ),
  error = function(e) e
)
if (inherits(entries, "error")) {
  cat("dir error:", conditionMessage(entries), "\n")
} else {
  cat("root entries:", length(entries), "\n")
  for (e in entries) {
    cat(" -", e$path %||% e$name, "file=", isTRUE(e$isFile), "\n")
  }
}
