# Adversarial review of number resolution and request paths (.sprint/review.md).
# All offline: httr2::req_perform() is replaced by a recording stub.

review_conn <- od_connection(
  "https://git.example.test", token = "SECRET-TOKEN", project_id = "42"
)

# Records "METHOD /path" of every request; `reply(method, path)` returns the
# JSON text of the answer. Dot segments are left in the recorded URL.
local_server <- function(reply = function(method, path) "{}", env = parent.frame()) {
  log <- new.env()
  log$sent <- character()
  testthat::local_mocked_bindings(
    req_perform = function(req, ...) {
      path <- sub("\\?.*$", "", sub("^https://git.example.test/~api", "", req$url))
      method <- req$method %||% "GET"
      log$sent <- c(log$sent, paste(method, path))
      httr2::response(
        200L,
        headers = list("Content-Type" = "application/json"),
        body = charToRaw(reply(method, path))
      )
    },
    .package = "httr2", .env = env
  )
  log
}

# --- response cache ----------------------------------------------------------

test_that("a number is not resolved from the response cache", {
  od_disable_cache()
  withr::defer(od_disable_cache())
  od_enable_cache()

  current <- 283L
  local_server(function(method, path) {
    if (path == "/projects/42") return('{"id":42,"path":"group/proj"}')
    # issue #5 was moved away and the number now belongs to another item
    sprintf('[{"id":%d,"projectId":42,"number":5}]', current)
  })

  expect_equal(od_resolve_issue_id(5, conn = review_conn), "283")
  current <- 999L
  expect_equal(od_resolve_issue_id(5, conn = review_conn), "999")
  # the cache stays on for everything else
  expect_true(.onedevr_cache_env$cache_options$enabled)
})

test_that("different requests never share a cache entry", {
  one <- .od_make_cache_key("u", "GET", list(revision = "main&file=a", file = "b"))
  two <- .od_make_cache_key("u", "GET", list(revision = "main", file = "a&file=b"))
  expect_false(identical(one, two))
})

# --- resolution --------------------------------------------------------------

test_that("a hit with another number is not used", {
  local_server(function(method, path) {
    if (path == "/projects/42") return('{"id":42,"path":"group/proj"}')
    '[{"id":7,"projectId":42,"number":1}]'
  })
  expect_error(od_resolve_issue_id(145, conn = review_conn), "was not found")
  expect_equal(od_resolve_issue_id("001", conn = review_conn), "7")
})

test_that("a fractional number is not rounded to another item", {
  expect_error(.od_ref(1234567.5), "must look like")
  expect_error(.od_ref(145.0000001), "must look like")
  expect_equal(.od_ref(100000)$number, "100000")
})

test_that("a numeric project path is a path, not a project id", {
  log <- local_server(function(method, path) "7")
  conn <- od_connection("https://git.example.test", token = "t", project_path = "2024")
  expect_equal(od_resolve_project_id(conn = conn), "7")
  expect_equal(log$sent, "GET /projects/ids/2024")
  # an explicit numeric argument is still an id
  expect_equal(od_resolve_project_id(2024, conn = conn), "2024")
})

test_that("iteration names are looked up in the project of the issue", {
  log <- local_server(function(method, path) {
    switch(
      path,
      "/projects/ids/other/proj" = "55",
      "/issues" = '[{"id":900,"projectId":55,"number":5}]',
      "/projects/42/iterations" = '[{"id":1,"name":"Sprint 1"}]',
      "/projects/55/iterations" = '[{"id":2,"name":"Sprint 1"}]',
      "{}"
    )
  })
  sent_body <- NULL
  real_encode <- .od_encode_body
  local_mocked_bindings(.od_encode_body = function(body) {
    sent_body <<- body
    real_encode(body)
  })
  od_add_issue_iterations("other/proj#5", "Sprint 1", conn = review_conn)
  expect_equal(sent_body, list(2L))
  expect_true("POST /issues/900/iterations" %in% log$sent)
  expect_false("GET /projects/42/iterations" %in% log$sent)
})

# --- request paths -----------------------------------------------------------

test_that("ids cannot walk to another endpoint", {
  log <- local_server()
  bad <- "../../../issues/283"
  expect_error(od_delete_user_ssh_key("../issues/283", conn = review_conn), "numeric")
  expect_error(od_delete_webhook(bad, conn = review_conn), "numeric")
  expect_error(od_get_webhook(bad, conn = review_conn), "numeric")
  expect_error(od_get_package(bad, conn = review_conn), "numeric")
  expect_error(od_get_package_blobs(bad, conn = review_conn), "numeric")
  expect_error(od_get_package_labels(bad, conn = review_conn), "numeric")
  expect_equal(log$sent, character())
})

test_that("internal ids must be numbers", {
  log <- local_server()
  expect_error(
    od_cancel_job("../issues/283", conn = review_conn, use_internal_id = TRUE),
    "numeric"
  )
  expect_error(
    od_get_issue("1/../../users/me", conn = review_conn, use_internal_id = TRUE),
    "numeric"
  )
  expect_equal(log$sent, character())
  od_get_issue("#283", conn = review_conn, use_internal_id = TRUE)
  expect_equal(log$sent, "GET /issues/283")
})

test_that("dot segments in paths and hashes are refused", {
  log <- local_server()
  expect_error(od_resolve_issue_id("../../users/me#5", conn = review_conn), "\\.\\.")
  expect_error(od_get_project("x/../../../issues/283", conn = review_conn), "\\.\\.")
  expect_error(
    od_download_build_artifact(
      "283", "../../900/contents/key", tempfile(), conn = review_conn,
      use_internal_id = TRUE
    ),
    "\\.\\."
  )
  expect_error(
    od_set_commit_status("../../../issues/283", "success", "ci", conn = review_conn),
    "commit"
  )
  expect_error(od_get_commit("..", conn = review_conn), "commit")
  expect_equal(log$sent, character())
})

# --- users -------------------------------------------------------------------

test_that("a missing user is not the user named NA", {
  log <- local_server(function(method, path) "3")
  expect_error(od_add_group_member(1, NA, conn = review_conn), "missing")
  expect_equal(log$sent, character())
})

# --- secrets -----------------------------------------------------------------

test_that("printing a connection read from the environment hides secrets", {
  withr::local_envvar(
    ONEDEV_HOST = "https://git.example.test",
    ONEDEV_API_TOKEN = "SECRET-TOKEN",
    ONEDEV_PASSWORD = "SECRET-PASSWORD"
  )
  conn <- od_get_config()
  shown <- paste(
    c(capture.output(print(conn)), capture.output(str(conn))),
    collapse = "\n"
  )
  expect_false(grepl("SECRET", shown))
})

# --- host, files, shared helpers ---------------------------------------------

test_that("a host without a scheme is not contacted over plain http", {
  conn <- od_connection("git.example.test", token = "t")
  expect_equal(conn$api_base_url, "https://git.example.test/~api")
  expect_equal(
    od_connection("http://localhost:6610", token = "t")$host,
    "http://localhost:6610"
  )
  withr::local_envvar(ONEDEV_HOST = "git.example.test:6610", ONEDEV_API_TOKEN = "t")
  expect_equal(od_get_config()$host, "https://git.example.test:6610")
})

test_that("a large numeric project_id is not turned into 1e+05", {
  conn <- od_connection("https://h", token = "t", project_id = 100000)
  expect_equal(conn$project_id, "100000")
})

test_that("a failed log download leaves the existing file alone", {
  local_server(function(method, path) {
    if (path == "/projects/42") return('{"id":42,"path":"group/proj"}')
    "[]"
  })
  file <- withr::local_tempfile(lines = "keep me")
  expect_error(od_write_log_file(100, file, conn = review_conn), "was not found")
  expect_equal(readLines(file), "keep me")
})

test_that("shared helpers do not silently drop or reshape values", {
  log <- local_server()
  expect_error(
    .od_tod("x", query = list(ids = c("1", "2")), conn = review_conn),
    "single value"
  )
  expect_error(
    .od_tod("x", body = c("a", "b"), method = "POST", conn = review_conn),
    "single string"
  )
  expect_equal(log$sent, character())

  sent_body <- NULL
  real_encode <- .od_encode_body
  local_mocked_bindings(
    od_resolve_issue_id = function(...) "283",
    .od_encode_body = function(body) {
      sent_body <<- body
      real_encode(body)
    }
  )
  .od_post_value(5, "issue", "/x", c(a = 1L), conn = review_conn, array = TRUE)
  expect_null(names(sent_body))
})

# --- confirmed, left open ----------------------------------------------------
# These fail today. They need a decision on behaviour, see .sprint/review.md.

test_that("board issues stay in the board's project", {
  seen <- NULL
  local_mocked_bindings(
    od_request = function(method, endpoint, query = NULL, ...) {
      seen <<- query$query
      list()
    },
    .od_connection_project = function(conn) list(id = "42", path = "group/proj")
  )
  board <- list(baseQuery = '"State" is "Open" order by "Number" desc')
  od_query_board_issues(board, conn = review_conn)
  expect_equal(seen, '("State" is "Open") and "Project" is "group/proj" order by "Number" desc')
  od_query_board_issues(board, conn = review_conn, all_projects = TRUE)
  expect_equal(seen, '"State" is "Open" order by "Number" desc')
})

test_that("a failed create is not sent a second time", {
  posts <- 0L
  local_mocked_bindings(
    od_request = function(...) {
      posts <<- posts + 1L
      stop("Timeout was reached")
    }
  )
  expect_error(od_create_issue("t", conn = review_conn))
  expect_equal(posts, 1L)
})

test_that("a write drops cached reads", {
  od_disable_cache()
  withr::defer(od_disable_cache())
  od_enable_cache()
  title <- "old"
  local_server(function(method, path) {
    if (method == "POST") title <<- "new"
    sprintf('{"title":"%s"}', title)
  })
  od_get_issue(283, conn = review_conn, use_internal_id = TRUE)
  od_request("POST", "/issues/283/title", body = "new", conn = review_conn)
  after <- od_get_issue(283, conn = review_conn, use_internal_id = TRUE)
  expect_equal(after$title, "new")
})
