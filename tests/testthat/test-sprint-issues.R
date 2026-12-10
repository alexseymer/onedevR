# Offline tests for the issue features of the tod parity sprint (#68 - #75).

endpoints <- function(server) vapply(server$calls, function(x) x$endpoint, "")
json <- function(body) rawToChar(onedevr:::.od_encode_body(body))
created <- list(id = 1, number = 10)

test_that("od_create_issue sends only the options that are given", {
  server <- local_fake_server(function(...) created)
  od_create_issue("T", conn = list(project_id = "42"))
  expect_identical(names(server$calls[[1]]$body), c("projectId", "title", "description"))

  od_create_issue(
    "T", confidential = FALSE, own_estimated_time = 1.5, iteration_ids = 7,
    fields = list(Assignees = list("alice")), conn = list(project_id = "42")
  )
  body <- server$calls[[2]]$body
  expect_false(body$confidential)
  expect_identical(body$ownEstimatedTime, 90L)
  expect_match(json(body), '"iterationIds":[7]', fixed = TRUE)
  expect_match(json(body), '"Assignees":["alice"]', fixed = TRUE)
})

test_that("od_create_issue resolves the project and its iteration names there", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    switch(
      endpoint,
      "/projects/ids/group/other" = 55L,
      "/projects/55/iterations" = list(list(id = 3L, name = "Sprint 1")),
      created
    )
  })
  od_create_issue("T", project = "group/other", iteration_ids = "Sprint 1", conn = list(project_id = "42"))
  expect_identical(
    endpoints(server),
    c("/projects/ids/group/other", "/projects/55/iterations", "/issues")
  )
  expect_identical(server$calls[[3]]$body$projectId, 55L)
  expect_identical(server$calls[[3]]$body$iterationIds, list(3L))
})

test_that("od_create_issue rejects invalid input before any request", {
  server <- local_fake_server()
  expect_error(od_create_issue("", conn = list()), "title")
  expect_error(od_create_issue("T", description = NA, conn = list()), "description")
  expect_error(od_create_issue("T", fields = list("x"), conn = list()), "named list")
  expect_error(od_create_issue("T", project = c("a", "b"), conn = list()), "project")
  expect_error(od_create_issue("T", confidential = NA, conn = list()), "confidential")
  expect_error(od_create_issue("T", own_estimated_time = 0.001, conn = list()), "own_estimated_time")
  expect_error(od_create_issue("T", own_estimated_time = -1, conn = list()), "own_estimated_time")
  expect_error(od_create_issue("T", iteration_ids = NA, conn = list()), "iteration_ids")
  expect_length(server$calls, 0L)
})

test_that("batch creation unwraps list columns and drops missing optional values", {
  server <- local_fake_server(function(...) created)
  issues <- tibble::tibble(
    title = c("A", "B"),
    description = c("d", NA),
    fields = list(list(Priority = "High"), list()),
    iteration_ids = list(c(1, 2), NULL)
  )
  result <- od_batch_create_issues(issues, progress = FALSE, conn = list(project_id = "42"))
  expect_length(result$errors, 0L)
  expect_identical(server$calls[[1]]$body$fields, list(Priority = "High"))
  expect_identical(server$calls[[1]]$body$iterationIds, list(1L, 2L))
  expect_identical(server$calls[[2]]$body$description, "")
  expect_null(server$calls[[2]]$body$fields)
  expect_null(server$calls[[2]]$body$iterationIds)
})

test_that("the issue setters send the documented body types", {
  server <- local_fake_server()
  od_issue_set_confidential(145, TRUE, conn = list())
  od_issue_set_own_estimated_time(145, 0, conn = list())
  od_issue_set_iterations(145, 7, conn = list())
  od_issue_set_iterations(145, integer(0), conn = list())
  expect_identical(
    endpoints(server),
    paste0("/issues/900/", c("confidential", "own-estimated-time", "iterations", "iterations"))
  )
  expect_identical(
    vapply(server$calls, function(x) json(x$body), ""),
    c("true", "0", "[7]", "[]")
  )
})

test_that("iteration names are looked up in the project of the issue", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    switch(
      endpoint,
      "/projects/ids/group/other" = 55L,
      "/projects/55/iterations" = list(list(id = 3L, name = "S1")),
      "/issues/900" = list(id = 900L, projectId = 55L),
      NULL
    )
  })
  od_issue_set_iterations("group/other#5", "S1", conn = list(project_id = "42"))
  od_issue_set_iterations("KEY-5", "S1", conn = list(project_id = "42"))
  posts <- Filter(function(x) x$method == "POST", server$calls)
  expect_identical(lapply(posts, function(x) x$body), list(list(3L), list(3L)))
  expect_false("/projects/42/iterations" %in% endpoints(server))
})

test_that("the issue setters reject invalid input before any request", {
  server <- local_fake_server()
  expect_error(od_issue_set_confidential(1, "yes", conn = list()), "confidential")
  expect_error(od_issue_set_own_estimated_time(1, "2", conn = list()), "own_estimated_time")
  expect_error(od_issue_set_own_estimated_time(1, NULL, conn = list()), "own_estimated_time")
  expect_error(od_issue_set_iterations(1, NULL, conn = list()), "iteration_ids")
  expect_error(od_issue_set_iterations(1, c("a", NA), conn = list()), "iteration_ids")
  expect_error(od_issue_set_iterations(1, 1.5, conn = list()), "iteration_ids")
  expect_error(od_issue_set_iterations("nope", "S1", conn = list()), "reference")
  expect_length(server$calls, 0L)
})

test_that("a state transition omits missing comment and fields", {
  server <- local_fake_server()
  od_issue_transition_state(145, "Closed", conn = list())
  od_issue_transition_state(145, "Closed", comment = "", fields = list(), conn = list())
  od_issue_transition_state(145, "Closed", "done", list(Resolution = "Fixed"), conn = list())
  expect_identical(server$calls[[1]]$endpoint, "/issues/900/state-transitions")
  expect_identical(server$calls[[1]]$body, list(state = "Closed"))
  expect_identical(server$calls[[2]]$body, list(state = "Closed"))
  expect_identical(
    server$calls[[3]]$body,
    list(state = "Closed", fields = list(Resolution = "Fixed"), comment = "done")
  )
  expect_error(od_issue_transition_state(1, "", conn = list()), "state")
  expect_error(od_issue_transition_state(1, "Closed", comment = NA, conn = list()), "comment")
  expect_error(od_issue_transition_state(1, "Closed", fields = list(1), conn = list()), "named list")
  expect_length(server$calls, 3L)
})

test_that("linking bypasses the cache and unlinking posts", {
  server <- local_fake_server()
  raw_calls <- list()
  testthat::local_mocked_bindings(
    .od_request_raw = function(method, endpoint, query = NULL, ...) {
      raw_calls[[length(raw_calls) + 1L]] <<- list(method = method, endpoint = endpoint, query = query)
      charToRaw("Linked")
    },
    .package = "onedevr"
  )
  expect_identical(od_link_issues("#145", "Child Issue", 100000, conn = list()), "Linked")
  expect_length(server$calls, 0L)
  expect_identical(raw_calls[[1]]$method, "GET")
  expect_identical(raw_calls[[1]]$endpoint, "/tod/link-issues")
  expect_identical(
    raw_calls[[1]]$query,
    list(currentProject = "group/proj", sourceReference = "145",
         linkName = "Child Issue", targetReference = "100000")
  )

  od_unlink_issues("group/a#1", "Related", "KEY-2", conn = list())
  expect_length(raw_calls, 1L)
  expect_identical(server$calls[[1]]$method, "POST")
  expect_identical(server$calls[[1]]$endpoint, "/tod/unlink-issues")
  expect_identical(server$calls[[1]]$query$sourceReference, "group/a#1")
  expect_identical(server$calls[[1]]$query$targetReference, "KEY-2")

  expect_error(od_link_issues(1, "", 2, conn = list()), "link_name")
  expect_error(od_link_issues(c(1, 2), "x", 3, conn = list()), "single")
  expect_error(od_unlink_issues(1, "x", NULL, conn = list()), "single")
  expect_length(raw_calls, 1L)
  expect_length(server$calls, 1L)
})

test_that("od_get_issue_link_names returns a character vector", {
  server <- local_fake_server(function(...) list("Child Issue", "Related"))
  expect_identical(od_get_issue_link_names(conn = list()), c("Child Issue", "Related"))
  expect_identical(server$calls[[1]]$endpoint, "/tod/get-valid-issue-links")
})

test_that("comment edits send the raw text", {
  server <- local_fake_server()
  od_edit_issue_comment(12, "a \"b\"\n", conn = list())
  od_edit_pull_request_comment("100000", "x", conn = list())
  expect_identical(endpoints(server), c("/issue-comments/12", "/pull-request-comments/100000"))
  expect_identical(json(server$calls[[1]]$body), "a \"b\"\n")
  expect_error(od_edit_issue_comment("abc", "x", conn = list()), "comment_id")
  expect_error(od_edit_issue_comment(NULL, "x", conn = list()), "comment_id")
  expect_error(od_edit_pull_request_comment(1, "", conn = list()), "content")
  expect_length(server$calls, 2L)
})

test_that("od_log_issue_work posts hours as a query and the note as text", {
  server <- local_fake_server()
  od_log_issue_work(145, 2, "note", conn = list())
  od_log_issue_work("#145", 1, conn = list())
  expect_identical(server$calls[[1]]$endpoint, "/tod/log-work")
  expect_identical(
    server$calls[[1]]$query,
    list(currentProject = "group/proj", reference = "145", spentHours = "2")
  )
  expect_identical(json(server$calls[[1]]$body), "note")
  expect_identical(attr(server$calls[[1]]$body, "content_type"), "text/plain")
  expect_identical(json(server$calls[[2]]$body), "")
  for (bad in list(0, -1, 1.5, NA_real_, "2", c(1, 2), NULL)) {
    expect_error(od_log_issue_work(145, bad, conn = list()), "hours")
  }
  expect_length(server$calls, 2L)
})

test_that("od_ensure_issue_branch returns the branch name", {
  server <- local_fake_server(function(...) "issue-145")
  expect_identical(od_ensure_issue_branch(145, conn = list()), "issue-145")
  expect_identical(server$calls[[1]]$method, "POST")
  expect_identical(server$calls[[1]]$endpoint, "/tod/ensure-issue-branch")
  expect_identical(server$calls[[1]]$query, list(currentProject = "group/proj", reference = "145"))
})

test_that("od_ensure_issue_branch fails on an empty reply", {
  local_fake_server()
  expect_error(od_ensure_issue_branch(145, conn = list()), "no branch name")
})

test_that("od_get_issue_field_specs returns the named list or a tibble", {
  # Assumed shape, not recorded from a server.
  specs <- list(
    Type = list(type = "string", enum = list("Bug"), description = "kind", requiredOnCreate = TRUE),
    Assignees = list(type = "array", items = list(type = "string", enum = list("a", "b")))
  )
  server <- local_fake_server(function(...) specs)
  expect_identical(od_get_issue_field_specs(conn = list()), specs)
  expect_identical(server$calls[[1]]$endpoint, "/tod/get-valid-issue-fields")
  expect_identical(server$calls[[1]]$query, list(project = "group/proj"))

  tbl <- od_get_issue_field_specs("group/other", as_tibble = TRUE, conn = list())
  expect_identical(server$calls[[2]]$query, list(project = "group/other"))
  expect_identical(tbl$name, c("Type", "Assignees"))
  expect_identical(tbl$enum, list("Bug", c("a", "b")))
  expect_identical(tbl$requiredOnCreate, c(TRUE, NA))
  expect_identical(tbl$description, c("kind", NA))
})

test_that("od_get_issue_field_specs handles an empty catalogue", {
  local_fake_server()
  expect_identical(od_get_issue_field_specs(conn = list()), list())
  expect_identical(nrow(od_get_issue_field_specs(as_tibble = TRUE, conn = list())), 0L)
})

test_that("conn stays in its old position for create and state change", {
  expect_equal(names(formals(od_create_issue))[5], "conn")
  expect_equal(names(formals(od_issue_transition_state))[3], "conn")
})
