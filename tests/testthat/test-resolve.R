# Runs a resolver against stubbed queries; `hits` is what the query returns.
resolve_with <- function(resolver, query_fn, hits, number, conn = list(project_id = "42")) {
  seen <- new.env()
  bindings <- list(
    od_request = function(method, endpoint, ..., conn = NULL) {
      expect_equal(endpoint, "/projects/42")
      list(id = 42L, path = "group/proj")
    }
  )
  bindings[[query_fn]] <- function(query, count, offset, as_tibble = NULL, conn = NULL) {
    seen$queries <- c(seen$queries, query)
    hits
  }
  do.call(local_mocked_bindings, c(bindings, list(.package = "onedevr", .env = environment())))
  list(id = resolver(number, conn = conn), queries = seen$queries)
}

test_that("issue numbers are looked up in the connection project only", {
  out <- resolve_with(
    od_resolve_issue_id, "od_query_issues",
    list(list(id = 283, projectId = 42)), "#145"
  )
  expect_equal(out$id, "283")
  expect_equal(out$queries, '"Project" is "group/proj" and "Number" is "#145"')
})

test_that("pull request numbers are looked up by target project", {
  out <- resolve_with(
    od_resolve_pull_request_id, "od_query_pull_requests",
    list(list(id = 900, targetProjectId = 42)), 42
  )
  expect_equal(out$id, "900")
  expect_equal(out$queries, '"Target Project" is "group/proj" and "Number" is "#42"')
})

test_that("a hit from another project is never used", {
  expect_error(
    resolve_with(od_resolve_issue_id, "od_query_issues", list(list(id = 7, projectId = 55)), 1),
    "issue #1 was not found in project 'group/proj'"
  )
  expect_error(
    resolve_with(od_resolve_build_id, "od_query_builds", list(list(id = 7, projectId = 55)), 1),
    "build #1 was not found"
  )
  expect_error(
    resolve_with(
      od_resolve_pull_request_id, "od_query_pull_requests",
      list(list(id = 7, targetProjectId = 55, sourceProjectId = 42)), 1
    ),
    "pull request #1 was not found"
  )
  # no project id in the hit: rejected, not trusted
  expect_error(
    resolve_with(od_resolve_issue_id, "od_query_issues", list(list(id = 7)), 1),
    "was not found"
  )
})

test_that("empty and ambiguous results are errors", {
  expect_error(
    resolve_with(od_resolve_issue_id, "od_query_issues", list(), 999),
    "issue #999 was not found"
  )
  expect_error(
    resolve_with(
      od_resolve_issue_id, "od_query_issues",
      list(list(id = 1, projectId = 42), list(id = 2, projectId = 42)), 5
    ),
    "ambiguous"
  )
})

test_that("without a project id the path is resolved to one", {
  local_mocked_bindings(
    od_request = function(method, endpoint, ..., conn = NULL) {
      expect_equal(endpoint, "/projects/ids/group/proj")
      42L
    },
    od_query_issues = function(query, ...) list(list(id = 283, projectId = 42)),
    .package = "onedevr"
  )
  expect_equal(od_resolve_issue_id(145, conn = list(project_path = "group/proj")), "283")
})

test_that("anything but a number is rejected before a request is made", {
  expect_error(od_resolve_issue_id('1" or "Number" is "2', conn = list()), "must look like 145")
  expect_error(od_resolve_issue_id("other/project#5", conn = list()), "must look like 145")
})

test_that("a failing query is passed on, not retried without the project", {
  calls <- 0L
  local_mocked_bindings(
    od_request = function(...) list(path = "group/proj"),
    od_query_issues = function(...) {
      calls <<- calls + 1L
      stop("HTTP 406", call. = FALSE)
    },
    .package = "onedevr"
  )
  expect_error(od_resolve_issue_id(5, conn = list(project_id = "42")), "HTTP 406")
  expect_equal(calls, 1L)
})

test_that("od_resolve_project_path uses conn fields", {
  expect_equal(
    od_resolve_project_path(conn = list(project_path = "group/proj")),
    "group/proj"
  )
  expect_equal(
    od_resolve_project_path(conn = list(
      project_path = "",
      repo_url = "https://git.example.test/a/b.git"
    )),
    "a/b"
  )
  expect_error(
    od_resolve_project_path(conn = list(project_path = "", repo_url = "")),
    "No project path"
  )
})

test_that("od_resolve_project_id returns cached project_id without network", {
  id <- od_resolve_project_id(conn = list(project_id = "42", project_path = "x"))
  expect_equal(id, "42")
})

test_that("od_resolve_project_id treats numeric project as id", {
  expect_equal(
    od_resolve_project_id(project = "99", conn = list(project_id = "")),
    "99"
  )
})
