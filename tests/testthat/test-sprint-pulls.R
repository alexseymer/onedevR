paths <- function(server) vapply(server$calls, function(x) x$endpoint, "")
body_text <- function(call) as.vector(unclass(call$body))

# get-pull-request is read past the response cache, through .od_request_raw()
local_latest_update <- function(json, env = parent.frame()) {
  seen <- new.env(parent = emptyenv())
  testthat::local_mocked_bindings(
    .od_request_raw = function(method = "GET", endpoint, query = NULL, ...) {
      seen$endpoint <- endpoint
      seen$query <- query
      charToRaw(json)
    },
    .package = "onedevr",
    .env = env
  )
  seen
}

test_that("approve and request changes POST to the latest update id", {
  server <- local_fake_server()
  seen <- local_latest_update('{"id": 900, "latestUpdateId": 100000}')

  od_approve_pull_request("#42", conn = list())
  od_request_pull_request_changes("group/other#42", list(), summary = "No tests")

  expect_equal(seen$endpoint, "/tod/get-pull-request")
  expect_equal(seen$query, list(currentProject = "group/proj", reference = "group/other#42"))
  expect_equal(paths(server), c("/pulls/100000/approve", "/pulls/100000/request-for-changes"))
  expect_null(server$calls[[1]]$body)
  expect_identical(body_text(server$calls[[2]]), "No tests")
})

test_that("a pinned update must belong to the pull request", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (method == "GET") list(list(id = 5), list(id = 6))
  })
  od_approve_pull_request(42, conn = list(), update_id = 5, summary = "ok")
  expect_equal(paths(server), c("/pulls/900/updates", "/pulls/5/approve"))

  server$calls <- list()
  expect_error(od_approve_pull_request(42, conn = list(), update_id = 900), "does not belong")
  expect_equal(paths(server), "/pulls/900/updates")
})

test_that("a review is not sent without a usable update id or summary", {
  server <- local_fake_server()
  local_latest_update('{"id": 900}')
  expect_error(od_approve_pull_request(42, conn = list()), "latestUpdateId")
  expect_error(od_approve_pull_request(42, conn = list(), update_id = "5/x"), "update_id")
  expect_error(od_approve_pull_request(42, conn = list(), summary = NA), "summary")
  expect_error(od_approve_pull_request(c(42, 43), conn = list()), "single")
  expect_length(server$calls, 0L)
})

test_that("merge and discard send the text unchanged, and no body without it", {
  server <- local_fake_server()
  od_merge_pull_request(42, conn = list())
  od_discard_pull_request(42, conn = list())
  od_merge_pull_request(42, list(), commit_message = 'fix: "quoted"')
  od_discard_pull_request(42, list(), comment = "superseded")
  expect_equal(paths(server), rep(c("/pulls/900/merge", "/pulls/900/discard"), 2))
  expect_null(server$calls[[1]]$body)
  expect_null(server$calls[[2]]$body)
  expect_identical(body_text(server$calls[[3]]), 'fix: "quoted"')
  expect_identical(body_text(server$calls[[4]]), "superseded")
  expect_error(od_discard_pull_request(42, list(), comment = NA), "comment")
})

test_that("assignees and reviewers are added and removed one at a time", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (startsWith(endpoint, "/users/ids/")) 7L
  })
  od_pull_request_add_assignee(42, "alice", conn = list())
  od_pull_request_remove_assignee(42, 100000, conn = list())
  od_pull_request_add_reviewer(42, "alice", conn = list())
  od_pull_request_remove_reviewer(42, "8", conn = list())
  sent <- Filter(function(x) x$method != "GET", server$calls)
  expect_equal(
    vapply(sent, function(x) paste(x$method, x$endpoint), ""),
    c(
      "POST /pulls/900/assignees/7", "DELETE /pulls/900/assignees/100000",
      "POST /pulls/900/reviewers/7", "DELETE /pulls/900/reviewers/8"
    )
  )
  expect_error(od_pull_request_add_reviewer(42, NA, conn = list()), "user")
  expect_error(od_pull_request_add_reviewer(42, c("a", "b"), conn = list()), "user")
})

test_that("pull request builds come from tod and may be empty", {
  server <- local_fake_server(function(...) list(list(number = 3, status = "SUCCESSFUL")))
  builds <- od_get_pull_request_builds(42, conn = list())
  expect_s3_class(builds, "tbl_df")
  expect_equal(builds$status, "SUCCESSFUL")
  expect_equal(paths(server), "/tod/get-pull-request-builds")
  expect_equal(server$calls[[1]]$query, list(currentProject = "group/proj", reference = "42"))

  local_fake_server(function(...) list())
  expect_equal(nrow(od_get_pull_request_builds(42, conn = list())), 0L)
})

test_that("code comments are listed and added through tod", {
  server <- local_fake_server(function(...) list())
  expect_equal(nrow(od_get_pull_request_code_comments("PROJ-42", conn = list())), 0L)
  od_add_pull_request_code_comment(42, "why?", "R/a b.R", 100000, conn = list())
  od_add_pull_request_code_comment(42, "why?", "R/a.R", 3, 5, conn = list())

  expect_equal(server$calls[[1]]$endpoint, "/tod/get-pull-request-code-comments")
  expect_equal(server$calls[[1]]$query$reference, "PROJ-42")
  add <- server$calls[[2]]
  expect_equal(add$method, "POST")
  expect_equal(add$endpoint, "/tod/add-pull-request-code-comment")
  expect_equal(add$query, list(
    currentProject = "group/proj", reference = "42", filePath = "R/a b.R",
    fromLineNumber = "100000", toLineNumber = "100000"
  ))
  expect_identical(body_text(add), "why?")
  expect_equal(attr(add$body, "content_type"), "text/plain")
  expect_equal(server$calls[[3]]$query$toLineNumber, "5")
})

test_that("invalid code comments are not sent", {
  server <- local_fake_server()
  add <- function(...) od_add_pull_request_code_comment(42, ..., conn = list())
  expect_error(add("x", "a.R", 0), "from_line")
  expect_error(add("x", "a.R", 1.5), "from_line")
  expect_error(add("x", "a.R", "3"), "from_line")
  expect_error(add("x", "a.R", 5, 4), "to_line")
  expect_error(add("x", "", 1), "file")
  expect_error(add("", "a.R", 1), "content")
  expect_length(server$calls, 0L)
})

test_that("code comments are replied to, resolved and unresolved", {
  server <- local_fake_server()
  od_reply_code_comment(100000, "done", conn = list())
  od_set_code_comment_resolved(7, conn = list())
  od_set_code_comment_resolved("7", FALSE, "still open", conn = list())
  expect_equal(
    paths(server),
    c("/code-comment-replies", "/code-comments/7/resolve", "/code-comments/7/unresolve")
  )
  expect_equal(server$calls[[1]]$body, list(commentId = 100000, content = "done"))
  expect_null(server$calls[[2]]$body)
  expect_identical(body_text(server$calls[[3]]), "still open")
  expect_error(od_set_code_comment_resolved("7/../8", conn = list()), "comment_id")
  expect_error(od_reply_code_comment(NA, "x", conn = list()), "comment_id")
  expect_length(server$calls, 3L)
})

test_that("requirement texts: parameter mapping and empty replies", {
  server <- local_fake_server()
  expect_identical(od_get_pull_request_description_requirement("feat", conn = list()), "")
  expect_identical(
    od_get_pull_request_commit_requirement("feat", "main", "a/src", "a/dst", conn = list()),
    ""
  )
  expect_identical(od_get_commit_message_requirement("main", conn = list()), "")
  expect_equal(paths(server), c(
    "/tod/get-pull-request-title-and-description-requirement",
    "/tod/get-pull-request-commit-message-requirement",
    "/tod/get-commit-message-requirement"
  ))
  expect_equal(server$calls[[1]]$query, list(currentProject = "group/proj", sourceBranch = "feat"))
  expect_equal(server$calls[[2]]$query, list(
    sourceProject = "a/src", targetProject = "a/dst", currentProject = "group/proj",
    sourceBranch = "feat", targetBranch = "main"
  ))
  expect_equal(server$calls[[3]]$query, list(project = "group/proj", branch = "main"))

  local_fake_server(function(...) "Use conventional commits")
  expect_identical(
    od_get_commit_message_requirement("main", "x/y", conn = list()),
    "Use conventional commits"
  )
})
