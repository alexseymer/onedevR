test_that("a table with only a title column keeps the titles", {
  titles <- character()
  testthat::local_mocked_bindings(
    od_create_issue = function(title, ...) {
      titles <<- c(titles, as.character(title))
      list(number = length(titles))
    },
    .package = "onedevr"
  )
  od_batch_create_issues(tibble::tibble(title = c("A", "B")), progress = FALSE, conn = list())
  od_batch_create_issues(data.frame(title = "C"), progress = FALSE, conn = list())
  expect_equal(titles, c("A", "B", "C"))
})

test_that("the positional arguments of od_connection() are those of 0.7.8", {
  expect_equal(
    names(formals(od_connection))[1:11],
    c(
      "host", "token", "username", "password", "auth", "project_path",
      "project_id", "repo_url", "default_issue_state", "insecure_ssl", "validate"
    )
  )
})

test_that("a missing project is not the project named NA", {
  server <- local_fake_server()
  for (query in list(od_query_issues, od_query_builds, od_query_pull_requests)) {
    expect_error(query(project = NA, conn = list()), "`project`")
    expect_error(query(project = c("a", "b"), conn = list()), "`project`")
  }
  expect_length(server$calls, 0L)
})

test_that("a large numeric `project` is looked up as an id", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (startsWith(endpoint, "/projects/")) list(path = "group/big") else list()
  })
  od_query_issues(project = 100000, conn = list())
  expect_equal(server$calls[[1]]$endpoint, "/projects/100000")
})

test_that("NA is not accepted as a required value", {
  server <- local_fake_server()
  expect_error(od_get_build_code_problems(1, NA, conn = list()), "report_name")
  expect_error(od_get_unix_timestamp(NA, conn = list()), "description")
  expect_length(server$calls, 0L)
})

test_that("a one-cell table still works as a reference", {
  expect_equal(onedevr:::.od_ref(tibble::tibble(number = 145L))$number, "145")
  expect_error(onedevr:::.od_ref(tibble::tibble(number = 1:2)), "single number")
  expect_error(onedevr:::.od_ref(tibble::tibble(number = 1L, id = 2L)), "single number")
})

