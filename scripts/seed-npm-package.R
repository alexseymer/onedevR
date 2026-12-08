#!/usr/bin/env Rscript
# Publish a tiny scoped npm package into the playground registry.
source("scripts/_load_env.R")
cfg_host <- sub("/+$", "", Sys.getenv("ONEDEV_HOST"))
cfg_token <- Sys.getenv("ONEDEV_API_TOKEN")
cfg_project <- Sys.getenv("ONEDEV_PROJECT_PATH")
if (!nzchar(cfg_host) || !nzchar(cfg_token) || !nzchar(cfg_project)) {
  stop("ONEDEV_HOST, ONEDEV_API_TOKEN, ONEDEV_PROJECT_PATH required", call. = FALSE)
}

dir <- file.path(tempdir(), paste0("onedevr-smoke-npm-", as.integer(Sys.time())))
dir.create(dir, recursive = TRUE)
writeLines(c(
  "{",
  '  "name": "@onedevr/smoke",',
  '  "version": "0.0.1",',
  '  "description": "Disposable smoke package for onedevr playground",',
  '  "license": "MIT",',
  '  "main": "index.js"',
  "}"
), file.path(dir, "package.json"))
writeLines("module.exports = { ok: true };", file.path(dir, "index.js"))

# Host without scheme for npm auth line; with scheme for registry URL.
host_no_scheme <- sub("^https?://", "", cfg_host)
registry <- paste0(cfg_host, "/", cfg_project, "/~npm/")
auth_line <- paste0("//", host_no_scheme, "/", cfg_project, "/~npm/:_authToken=", cfg_token)
writeLines(c(
  paste0("@onedevr:registry=", registry),
  auth_line
), file.path(dir, ".npmrc"))

cat("Publishing to", registry, "from", dir, "\n")
status <- withr::with_dir(dir, system2(
  "npm",
  c("publish", "--access", "public"),
  stdout = TRUE,
  stderr = TRUE,
  wait = TRUE
))
code <- attr(status, "status")
if (is.null(code)) code <- 0L
# Redact token if npm echoed config paths only; never print .npmrc.
cat(paste(status, collapse = "\n"), "\n")
if (!identical(as.integer(code), 0L)) {
  quit(status = 1)
}

pkgload::load_all(".", quiet = TRUE)
od_set_connection(od_connection(
  host = cfg_host,
  token = cfg_token,
  project_path = cfg_project,
  project_id = Sys.getenv("ONEDEV_PROJECT_ID")
))
packs <- od_query_packages(count = 20L)
print(packs)
quit(status = if (nrow(packs) >= 1L) 0L else 1L)
