test_that("lists default to the connection project, all_projects lists everything", {
  server <- local_fake_server(function(...) list())
  conn <- list(project_id = "42")
  od_query_issues(state = "Open", conn = conn)
  od_query_pull_requests(conn = conn)
  od_query_builds(conn = conn)
  od_query_issues(state = "Open", conn = conn, all_projects = TRUE)
  od_query_issues(state = "Open", conn = list())
  q <- vapply(server$calls, function(x) x$query$query %||% "", "")
  expect_equal(q, c(
    '"State" is "Open" and "Project" is "group/proj"',
    '"Target Project" is "group/proj"',
    '"Project" is "group/proj"',
    '"State" is "Open"',
    '"State" is "Open"'
  ))
  expect_error(od_query_issues(conn = conn, project = "a/b", all_projects = TRUE), "either")
})

test_that("pull request create targets the default branch and takes login names", {
  body <- NULL
  local_mocked_bindings(
    od_resolve_project_id = function(project = NULL, conn = NULL) "42",
    od_get_default_branch = function(project = NULL, conn = NULL) "develop",
    od_resolve_user_id = function(user, conn = NULL) if (user == "alice") "7" else user,
    od_request = function(method, endpoint, query = NULL, body = NULL, conn = NULL) {
      if (method == "POST") body <<- body
      if (endpoint == "/projects/42") return(list(id = 42))
      list(id = 1, number = 5)
    },
    .package = "onedevr"
  )
  od_create_pull_request("t", "feature", reviewer_ids = c("alice", 9), assignee_ids = "alice", conn = list())
  expect_equal(body$targetBranch, "develop")
  expect_equal(body$reviewerIds, list(7L, 9L))
  expect_equal(body$assigneeIds, list(7L))
})

test_that("set_assignees adds the missing and removes the others", {
  server <- local_fake_server(function(method, endpoint, ...) {
    if (method == "GET") list(list(userId = 1L), list(userId = 2L))
  })
  local_mocked_bindings(od_resolve_user_id = function(user, conn = NULL) user, .package = "onedevr")
  out <- od_pull_request_set_assignees(3, c(2, 5), conn = list())
  calls <- vapply(server$calls, function(x) paste(x$method, x$endpoint), "")
  expect_equal(calls, c(
    "GET /pulls/900/assignments", "POST /pulls/900/assignees/5", "DELETE /pulls/900/assignees/1"
  ))
  expect_equal(out, list(added = 5L, removed = 1L))
})

test_that("the CA file is added to the system bundle", {
  ca <- withr::local_tempfile(fileext = ".pem")
  writeLines("CUSTOM", ca)
  sys <- withr::local_tempfile(fileext = ".pem")
  writeLines("SYSTEM", sys)
  withr::local_envvar(CURL_CA_BUNDLE = sys)
  bundle <- onedevr:::.od_ca_bundle(ca)
  expect_equal(readLines(bundle), c("SYSTEM", "CUSTOM"))
})
