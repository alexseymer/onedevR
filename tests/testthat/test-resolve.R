test_that(".od_number_query_variants prefers path then bare forms", {
  variants <- onedevr:::.od_number_query_variants("group/proj", "#145")
  expect_equal(
    variants,
    c(
      '"Number" is "group/proj#145"',
      '"Number" is "#145"',
      '"Number" is "145"'
    )
  )
})

test_that("od_resolve_issue_id tries path then bare Number queries", {
  skip_if_not_installed("mockery")

  seen <- character()
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_issues = function(query, count, offset, as_tibble = NULL, conn = NULL) {
      seen <<- c(seen, query)
      if (grepl("my-project#", query, fixed = TRUE)) {
        stop("Invalid number: my-project#145", call. = FALSE)
      }
      expect_equal(count, 1L)
      expect_false(isTRUE(as_tibble))
      list(list(id = 283, number = 145))
    },
    {
      issue_id <- od_resolve_issue_id("#145", conn = list(host = "https://git.example.test"))
      expect_equal(issue_id, "283")
    },
    .package = "onedevr"
  )
  expect_equal(seen[[1]], '"Number" is "my-project#145"')
  expect_true(any(grepl('and "Project" is "my-project"', seen, fixed = TRUE)))
})

test_that("od_resolve_issue_id never falls back to a bare Number after a scoped miss", {
  seen <- character()
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_issues = function(query, count, offset, as_tibble = NULL, conn = NULL) {
      seen <<- c(seen, query)
      if (grepl("my-project#", query, fixed = TRUE)) {
        stop("Invalid number", call. = FALSE)
      }
      if (grepl('"Project" is', query, fixed = TRUE)) {
        return(list())
      }
      list(list(id = 999))
    },
    {
      expect_error(
        od_resolve_issue_id(208, conn = list(host = "https://git.example.test")),
        "not found in project my-project"
      )
    },
    .package = "onedevr"
  )
  expect_false(any(seen == '"Number" is "208"'))
})

test_that("od_resolve_issue_id falls back to bare forms when the scoped query errors", {
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_issues = function(query, count, offset, as_tibble = NULL, conn = NULL) {
      if (grepl("my-project#|\"Project\" is", query)) stop("Invalid query", call. = FALSE)
      list(list(id = 5))
    },
    {
      expect_equal(od_resolve_issue_id(1, conn = list(host = "https://git.example.test")), "5")
    },
    .package = "onedevr"
  )
})

test_that(".od_number_query_variants adds the Project-scoped form only when scoped", {
  v <- onedevr:::.od_number_query_variants("g/p", "7", scoped = TRUE)
  expect_equal(v[[2]], '"Number" is "7" and "Project" is "g/p"')
  expect_length(onedevr:::.od_number_query_variants("g/p", "7"), 3L)
})

test_that("od_resolve_issue_id errors when issue not found", {
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_issues = function(...) list(),
    {
      expect_error(od_resolve_issue_id("#999", conn = list()), "#999 was not found")
    },
    .package = "onedevr"
  )
})

test_that("od_resolve_build_id falls back to bare Number query", {
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_builds = function(query, count, offset, as_tibble = NULL, conn = NULL) {
      if (grepl("my-project#", query, fixed = TRUE)) {
        stop("Invalid number", call. = FALSE)
      }
      list(list(id = 501, number = 100))
    },
    {
      expect_equal(od_resolve_build_id("#100", conn = list()), "501")
    },
    .package = "onedevr"
  )
})

test_that("od_resolve_build_id errors when build not found", {
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_builds = function(...) list(),
    {
      expect_error(od_resolve_build_id("#999", conn = list()), "build #999 was not found")
    },
    .package = "onedevr"
  )
})

test_that("od_resolve_pull_request_id falls back to bare Number query", {
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_pull_requests = function(query, count, offset, as_tibble = NULL, conn = NULL) {
      if (grepl("my-project#", query, fixed = TRUE)) {
        stop("Invalid number", call. = FALSE)
      }
      list(list(id = 900, number = 42))
    },
    {
      expect_equal(od_resolve_pull_request_id("#42", conn = list()), "900")
    },
    .package = "onedevr"
  )
})

test_that("od_resolve_pull_request_id errors when PR not found", {
  with_mocked_bindings(
    od_resolve_project_path = function(conn = NULL) "my-project",
    od_query_pull_requests = function(...) list(),
    {
      expect_error(
        od_resolve_pull_request_id("#999", conn = list()),
        "pull request #999 was not found"
      )
    },
    .package = "onedevr"
  )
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
