# Offline tests for #107 (od_wait_for_build), #109 (od_get_current_branch) and
# #111 (tod config file and variables).
od_wait_for_build <- onedevr:::od_wait_for_build
od_get_current_branch <- onedevr:::od_get_current_branch

# ---- #107 --------------------------------------------------------------------

frame_len <- function(n) writeBin(as.integer(n), raw(), size = 4L, endian = "big")
status_frame <- function(status) c(frame_len(-nchar(status)), charToRaw(status))
log_frame <- function(...) {
  messages <- lapply(c(...), function(text) list(text = text))
  json <- charToRaw(as.character(
    jsonlite::toJSON(list(messages = messages), auto_unbox = TRUE)
  ))
  c(frame_len(length(json)), json)
}

reader <- function(bytes) {
  pos <- 0L
  function(n) {
    take <- min(n, length(bytes) - pos)
    out <- bytes[pos + seq_len(take)]
    pos <<- pos + take
    out
  }
}

test_that(".od_follow_build_log passes lines on and stops at a final status", {
  lines <- character()
  status <- onedevr:::.od_follow_build_log(
    reader(c(
      status_frame("RUNNING"), log_frame("one"), frame_len(0), log_frame("tw", "o"),
      status_frame("FAILED"), log_frame("never read")
    )),
    function(line) lines <<- c(lines, line)
  )
  expect_equal(status, "FAILED")
  expect_equal(lines, c("one", "two"))
})

test_that(".od_follow_build_log returns NULL if the stream ends early", {
  follow <- onedevr:::.od_follow_build_log
  expect_null(follow(reader(raw())))
  expect_null(follow(reader(status_frame("RUNNING"))))
  expect_null(follow(reader(c(log_frame("a"), frame_len(50), charToRaw("{")))))
  # a log line is not mistaken for a status
  expect_null(follow(reader(log_frame("[status] SUCCESSFUL"))))
})

# Replace the connection by one that serves `bytes`
local_build_stream <- function(bytes, status_code = 200L, env = parent.frame()) {
  seen <- new.env(parent = emptyenv())
  read <- reader(bytes)
  testthat::local_mocked_bindings(
    req_perform_connection = function(req, ...) {
      seen$req <- req
      httr2::response(status_code = status_code, url = req$url)
    },
    resp_stream_raw = function(resp, kb = 32) read(round(kb * 1024)),
    .package = "httr2",
    .env = env
  )
  testthat::local_mocked_bindings(
    close.httr2_response = function(con, ...) seen$closed <- TRUE,
    .package = "httr2",
    .env = env
  )
  seen
}

stream_conn <- function() {
  od_connection(host = "https://git.example.test", token = "t", project_path = "p")
}

test_that("od_wait_for_build takes the result of od_run_job_local()", {
  seen <- local_build_stream(c(log_frame("hello"), status_frame("SUCCESSFUL")))
  lines <- character()
  out <- od_wait_for_build(
    list(id = 501, number = 7),
    callback = function(line) lines <<- c(lines, line),
    timeout = 120,
    conn = stream_conn()
  )
  expect_equal(out, "SUCCESSFUL")
  expect_equal(lines, "hello")
  expect_equal(seen$req$url, "https://git.example.test/~api/streaming/build-logs/501")
  expect_equal(seen$req$options$timeout_ms, 120000)
})

test_that("od_wait_for_build takes an internal id, a build number and no limit", {
  seen <- local_build_stream(status_frame("CANCELLED"))
  out <- od_wait_for_build(9, use_internal_id = TRUE, timeout = Inf, conn = stream_conn())
  expect_equal(out, "CANCELLED")
  expect_match(seen$req$url, "/build-logs/9$")
  expect_equal(seen$req$options$timeout_ms, 0)

  local_mocked_bindings(od_resolve_build_id = function(...) "900")
  seen <- local_build_stream(status_frame("TIMED_OUT"))
  expect_equal(od_wait_for_build("#12", conn = stream_conn()), "TIMED_OUT")
  expect_match(seen$req$url, "/build-logs/900$")
})

test_that("od_wait_for_build errors on a cut stream, an HTTP error and a bad callback", {
  local_build_stream(log_frame("a"))
  expect_error(
    od_wait_for_build(9, use_internal_id = TRUE, conn = stream_conn()),
    class = "od_stream_error"
  )

  local_build_stream(charToRaw("no such build"), status_code = 404L)
  err <- expect_error(
    od_wait_for_build(9, use_internal_id = TRUE, conn = stream_conn()),
    class = "od_http_error"
  )
  expect_equal(err$status, 404L)
  expect_match(conditionMessage(err), "no such build")

  local_build_stream(c(log_frame("a"), status_frame("SUCCESSFUL")))
  expect_error(
    od_wait_for_build(
      9, callback = function(line) stop("stop here"),
      use_internal_id = TRUE, conn = stream_conn()
    ),
    "stop here"
  )
})

test_that("od_wait_for_build checks its arguments", {
  expect_error(od_wait_for_build(1, callback = "x", conn = list()), "callback")
  expect_error(od_wait_for_build(1, timeout = 0, conn = list()), "timeout")
  expect_error(od_wait_for_build(list(number = 3), conn = list()), "`id`")
  expect_error(od_wait_for_build(list(id = "../x"), conn = list()), "numeric id")
})

# ---- #109 --------------------------------------------------------------------

test_that("od_get_current_branch returns the branch and rejects a detached HEAD", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  dir <- withr::local_tempdir()
  git <- function(...) {
    system2("git", c("-C", shQuote(dir), ...), stdout = TRUE, stderr = TRUE)
  }
  git("init", "-q")
  git("symbolic-ref", "HEAD", "refs/heads/feature/issue-5")
  expect_equal(od_get_current_branch(dir), "feature/issue-5")

  git("-c", "user.name=a", "-c", "user.email=a@example.test",
      "-c", "commit.gpgsign=false", "commit", "-q", "--allow-empty", "-m", "x")
  git("checkout", "-q", "--detach")
  expect_error(od_get_current_branch(dir), "detached HEAD")

  expect_error(od_get_current_branch(withr::local_tempdir()), "not inside a Git")
})

# ---- #111 --------------------------------------------------------------------

# Clean environment with a temporary home; `file` is the tod config file
local_config <- function(..., file = NULL, xdg_file = NULL, env = parent.frame()) {
  home <- withr::local_tempdir(.local_envir = env)
  write_config <- function(dir, lines) {
    dir.create(file.path(dir, "tod"), recursive = TRUE)
    writeLines(lines, file.path(dir, "tod", "config"))
  }
  if (!is.null(file)) write_config(file.path(home, ".config"), file)
  xdg <- NA
  if (!is.null(xdg_file)) {
    xdg <- file.path(home, "xdg")
    write_config(xdg, xdg_file)
  }
  names <- paste0("ONEDEV_", c(
    "HOST", "API_TOKEN", "TOKEN", "ISSUE_REPORTER_API_KEY", "USERNAME",
    "PASSWORD", "AUTH", "SERVER_URL", "ACCESS_TOKEN", "TRUST_CERTS_FILE"
  ))
  vars <- stats::setNames(rep(NA_character_, length(names)), names)
  vars <- c(vars, HOME = home, USERPROFILE = home, XDG_CONFIG_HOME = xdg)
  given <- c(...)
  vars[names(given)] <- given
  withr::local_envvar(vars, .local_envir = env)
  home
}

tod_file <- c(
  "server-url=https://file.example.test", "access-token=file-token"
)

test_that("the tod variables are used when ONEDEV_HOST is unset", {
  local_config(
    ONEDEV_SERVER_URL = "https://tod.example.test/",
    ONEDEV_ACCESS_TOKEN = "tod-token",
    file = tod_file
  )
  cfg <- od_get_config()
  expect_equal(cfg$host, "https://tod.example.test")
  expect_equal(cfg$token, "tod-token")
  expect_equal(cfg$auth, "bearer")
})

test_that("the tod config file is the last fallback and is not written", {
  home <- local_config(file = tod_file)
  path <- file.path(home, ".config", "tod", "config")
  before <- tools::md5sum(path)
  cfg <- od_get_config()
  expect_equal(cfg$host, "https://file.example.test")
  expect_equal(cfg$token, "file-token")
  expect_equal(cfg$ca_file, "")
  expect_equal(tools::md5sum(path), before)
})

test_that("XDG_CONFIG_HOME wins over ~/.config", {
  local_config(
    file = tod_file,
    xdg_file = c("server-url=https://xdg.example.test", "access-token=xdg-token")
  )
  cfg <- od_get_config()
  expect_equal(c(cfg$host, cfg$token), c("https://xdg.example.test", "xdg-token"))
})

test_that("the file is read like an INI file", {
  home <- local_config(file = c(
    "﻿# server-url=https://comment.example.test",
    "; access-token=comment",
    "server-url : \"https://ini.example.test\"",
    "access-token = old",
    "access-token = abc=def  # a comment",
    "junk",
    "[other]",
    "access-token = other-section"
  ))
  cfg <- od_get_config()
  expect_equal(cfg$host, "https://ini.example.test")
  expect_equal(cfg$token, "abc=def")
})

test_that("a token is never combined with the host of another source", {
  # ONEDEV_HOST: neither the tod variable nor the file may supply the token
  local_config(
    ONEDEV_HOST = "https://own.example.test",
    ONEDEV_ACCESS_TOKEN = "tod-token",
    file = tod_file
  )
  expect_error(od_get_config(), "No OneDev token found")
  expect_equal(od_get_config(validate = FALSE)$token, "")

  # ONEDEV_SERVER_URL: no token of onedevr, no password, no token of the file
  local_config(
    ONEDEV_SERVER_URL = "https://tod.example.test",
    ONEDEV_API_TOKEN = "own-token",
    ONEDEV_USERNAME = "alice",
    ONEDEV_PASSWORD = "secret",
    ONEDEV_AUTH = "basic",
    file = tod_file
  )
  expect_error(od_get_config(), "needs ONEDEV_ACCESS_TOKEN")
  cfg <- od_get_config(validate = FALSE)
  expect_equal(c(cfg$token, cfg$username, cfg$password), c("", "", ""))
  expect_equal(cfg$auth, "bearer")

  # file host: no token, user or password from the environment
  local_config(
    ONEDEV_API_TOKEN = "own-token",
    ONEDEV_ACCESS_TOKEN = "tod-token",
    ONEDEV_USERNAME = "alice",
    ONEDEV_PASSWORD = "secret",
    file = tod_file[1]
  )
  expect_error(od_get_config(), "`access-token` is missing in")
  cfg <- od_get_config(validate = FALSE)
  expect_equal(cfg$host, "https://file.example.test")
  expect_equal(c(cfg$token, cfg$username, cfg$password), c("", "", ""))

  # a token without a server in the file is not sent to a tod variable's server
  local_config(ONEDEV_SERVER_URL = "https://tod.example.test", file = tod_file[2])
  expect_equal(od_get_config(validate = FALSE)$token, "")

  # no server anywhere: the file token does not show up
  local_config(file = tod_file[2])
  expect_error(od_get_config(), "ONEDEV_HOST is missing")
  expect_equal(od_get_config(validate = FALSE)$token, "")
})

test_that("a username for od_whoami() is kept with ONEDEV_AUTH=bearer", {
  local_config(ONEDEV_USERNAME = "alice", ONEDEV_AUTH = "bearer", file = tod_file)
  cfg <- od_get_config()
  expect_equal(c(cfg$username, cfg$auth, cfg$token), c("alice", "bearer", "file-token"))
})

test_that("trust-certs-file comes from the file only with its server", {
  ca <- withr::local_tempfile(lines = "x")
  other <- withr::local_tempfile(lines = "y")
  lines <- c(tod_file, paste0("trust-certs-file=", ca))

  local_config(file = lines)
  expect_equal(od_get_config()$ca_file, ca)

  local_config(file = lines, ONEDEV_TRUST_CERTS_FILE = other)
  expect_equal(od_get_config()$ca_file, other)

  local_config(
    file = lines, ONEDEV_HOST = "https://own.example.test", ONEDEV_API_TOKEN = "t"
  )
  expect_equal(od_get_config()$ca_file, "")
})
