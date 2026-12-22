# These tests are about the request; the target branch default is tested in
# test-tod-defaults.R.
local_mocked_bindings(
  od_get_default_branch = function(project = NULL, conn = NULL) "main",
  .package = "onedevr"
)

wave2_conn <- function() {
  list(
    host = "https://git.example.test",
    api_base_url = "https://git.example.test/~api",
    auth = "bearer",
    token = "t",
    insecure_ssl = FALSE
  )
}

specs <- list(list(id = 3L, name = "bug"), list(id = 4L, name = "urgent"))

# Fake server that knows the label specs; `extra` answers everything else.
label_server <- function(extra = function(method, endpoint, query, body) NULL,
                         env = parent.frame()) {
  local_fake_server(function(method, endpoint, query, body) {
    if (endpoint == "/label-specs") specs else extra(method, endpoint, query, body)
  }, env = env)
}

posts <- function(server, endpoint) {
  Filter(function(x) x$method == "POST" && x$endpoint == endpoint, server$calls)
}

upload <- function(env = parent.frame()) {
  path <- file.path(withr::local_tempdir(.local_envir = env), "shot.png")
  writeLines("x", path)
  path
}

# Records the multipart requests; everything else goes to the fake server.
record_uploads <- function(body = '{"number":3}', env = parent.frame()) {
  log <- new.env()
  log$requests <- list()
  httr2::local_mocked_responses(function(req) {
    log$requests <- c(log$requests, list(req))
    httr2::response(
      status_code = 200L,
      url = req$url,
      headers = list("Content-Type" = "application/json"),
      body = charToRaw(body)
    )
  }, env = env)
  log
}

sent_data <- function(req) {
  jsonlite::parse_json(rawToChar(req$body$data$data$value))
}

# ---- labels, merge strategy, auto-merge ----

test_that("adding a label resolves the name to a spec id", {
  server <- label_server()
  od_pull_request_add_label(6, "urgent", conn = list())
  post <- posts(server, "/pull-request-labels")
  expect_length(post, 1L)
  expect_equal(post[[1]]$body, list(requestId = 900, specId = 4))
})

test_that("an unknown label is an error and nothing is written", {
  server <- label_server()
  expect_error(od_pull_request_add_label(6, "Bug", conn = list()), "Unknown label 'Bug'.*'bug', 'urgent'")
  expect_error(od_pull_request_remove_label(6, "no", conn = list()), "Unknown label")
  expect_true(all(vapply(server$calls, function(x) x$method == "GET", logical(1))))
})

test_that("removing a label deletes the label of that pull request", {
  server <- label_server(function(method, endpoint, query, body) {
    if (endpoint == "/pulls/900/labels") {
      list(list(id = 11L, specId = 3L, requestId = 900L), list(id = 12L, specId = 4L, requestId = 900L))
    }
  })
  od_pull_request_remove_label(6, "urgent", conn = list())
  last <- server$calls[[length(server$calls)]]
  expect_identical(c(last$method, last$endpoint), c("DELETE", "/pull-request-labels/12"))
})

test_that("removing a label the pull request does not have deletes nothing", {
  server <- label_server(function(method, endpoint, query, body) list())
  expect_error(od_pull_request_remove_label(6, "bug", conn = list()), "does not have the label")
  expect_false("DELETE" %in% vapply(server$calls, `[[`, "", "method"))
})

test_that("merge strategy is sent as a JSON string and validated", {
  server <- local_fake_server()
  od_pull_request_set_merge_strategy(6, "SQUASH_SOURCE_BRANCH_COMMITS", conn = list())
  call <- server$calls[[1]]
  expect_identical(call$endpoint, "/pulls/900/merge-strategy")
  expect_identical(rawToChar(.od_encode_body(call$body)), '"SQUASH_SOURCE_BRANCH_COMMITS"')
  expect_error(od_pull_request_set_merge_strategy(6, "squash", conn = list()), "merge_strategy")
  expect_length(server$calls, 1L)
})

test_that("auto-merge posts enabled and an optional commit message", {
  server <- local_fake_server()
  od_pull_request_set_auto_merge(6, TRUE, "feat: x", conn = list())
  od_pull_request_set_auto_merge(6, FALSE, conn = list())
  expect_identical(server$calls[[1]]$endpoint, "/pulls/900/auto-merge")
  expect_identical(server$calls[[1]]$body, list(enabled = TRUE, commitMessage = "feat: x"))
  expect_identical(server$calls[[2]]$body, list(enabled = FALSE))
  expect_error(od_pull_request_set_auto_merge(6, NA, conn = list()), "enabled")
})

# ---- create pull request ----

pr_server <- function(label_fails = FALSE, fetch_fails = FALSE, env = parent.frame()) {
  label_server(function(method, endpoint, query, body) {
    if (startsWith(endpoint, "/projects/ids/")) return(20L)
    if (endpoint == "/projects/20") return(list(id = 20L))
    if (method == "POST" && endpoint == "/pulls") return(36L)
    if (endpoint == "/pull-request-labels") {
      if (label_fails) stop("HTTP 500")
      return(1L)
    }
    if (endpoint == "/pulls/36") {
      if (fetch_fails) stop("HTTP 504")
      return(list(id = 36L, number = 6L, title = "T"))
    }
  }, env = env)
}

test_that("create fetches the pull request behind the returned internal id", {
  server <- pr_server()
  pr <- od_create_pull_request("T", "feature", source_project = "20", conn = list())
  expect_identical(pr$number, 6L)
  expect_length(posts(server, "/pulls"), 1L)
  body <- posts(server, "/pulls")[[1]]$body
  expect_null(body$mergeStrategy)
  expect_false(any(vapply(server$calls, function(x) x$endpoint == "/label-specs", logical(1))))
})

test_that("create warns with the id and does not retry when the fetch fails", {
  server <- pr_server(fetch_fails = TRUE)
  expect_warning(
    pr <- od_create_pull_request("T", "feature", source_project = "20", conn = list()),
    "internal id 36.*Do not retry"
  )
  expect_identical(pr, list(id = 36L))
  expect_length(posts(server, "/pulls"), 1L)
})

test_that("create sends the merge strategy and adds labels by spec id", {
  server <- pr_server()
  od_create_pull_request(
    "T", "feature", source_project = "20", conn = list(),
    labels = c("bug", "urgent"), merge_strategy = "REBASE_SOURCE_BRANCH_COMMITS"
  )
  expect_identical(posts(server, "/pulls")[[1]]$body$mergeStrategy, "REBASE_SOURCE_BRANCH_COMMITS")
  labelled <- posts(server, "/pull-request-labels")
  expect_equal(lapply(labelled, `[[`, "body"), list(
    list(requestId = 36, specId = 3), list(requestId = 36, specId = 4)
  ))
})

test_that("a label failure warns with the number and does not duplicate the pull request", {
  server <- pr_server(label_fails = TRUE)
  expect_warning(
    pr <- od_create_pull_request(
      "T", "feature", source_project = "20", conn = list(), labels = c("bug", "urgent")
    ),
    "#6 was created.*'bug'.*'urgent'.*Do not retry"
  )
  expect_identical(pr$number, 6L)
  expect_length(posts(server, "/pulls"), 1L)
  expect_length(posts(server, "/pull-request-labels"), 2L)
})

test_that("an unknown label or merge strategy creates no pull request", {
  server <- pr_server()
  expect_error(
    od_create_pull_request("T", "f", source_project = "20", conn = list(), labels = "nope"),
    "Unknown label"
  )
  expect_error(
    od_create_pull_request("T", "f", source_project = "20", conn = list(), merge_strategy = "x"),
    "merge_strategy"
  )
  expect_length(posts(server, "/pulls"), 0L)
})

# ---- attachments ----

test_that("create pull request with attachments sends paths, logins and labels", {
  file <- upload()
  server <- local_fake_server(function(method, endpoint, query, body) {
    switch(endpoint,
      "/projects/20" = list(id = 20L, path = "group/src"),
      "/users/5" = list(name = "alice"),
      "/users/6" = list(name = "bob")
    )
  })
  log <- record_uploads()
  pr <- od_create_pull_request(
    "T", "feature", source_project = "20", reviewer_ids = 5, assignee_ids = 6,
    conn = wave2_conn(), labels = "bug", attachments = file
  )
  expect_identical(pr$number, 3L)
  req <- log$requests[[1]]
  expect_match(req$url, "/tod/create-pull-request?sourceProject=group%2Fsrc&targetProject=group%2Fsrc", fixed = TRUE)
  expect_identical(sent_data(req), list(
    title = "T", sourceBranch = "feature", targetBranch = "main",
    assignees = list("bob"), reviewers = list("alice"), labels = list("bug")
  ))
  expect_false("/pulls" %in% vapply(server$calls, `[[`, "", "endpoint"))
})

test_that("an internal id from tod create-pull-request is fetched and checked", {
  file <- upload()
  local_fake_server(function(method, endpoint, query, body) {
    if (endpoint == "/projects/42") return(list(id = 42L, path = "group/proj"))
    list(id = 36L, number = 6L, title = if (endpoint == "/pulls/36") "T")
  })
  log <- record_uploads("36")
  pr <- od_create_pull_request("T", "f", source_project = "42", conn = wave2_conn(), attachments = file)
  expect_identical(pr$number, 6L)
  # A number that names a pull request with another title is not returned.
  expect_warning(
    other <- od_create_pull_request(
      "Other", "f", source_project = "42", conn = wave2_conn(), attachments = file
    ),
    "another title.*Do not retry"
  )
  expect_identical(other, list(id = 36L))
  expect_length(log$requests, 2L)
})

test_that("comments with attachments go to tod, without a REST id lookup", {
  file <- upload()
  server <- local_fake_server()
  log <- record_uploads()
  od_add_issue_comment(145, "", conn = wave2_conn(), attachments = file)
  od_add_pull_request_comment("g/p#6", "hi", conn = wave2_conn(), attachments = file)
  expect_match(log$requests[[1]]$url, "/tod/add-issue-comment?currentProject=group%2Fproj&reference=145", fixed = TRUE)
  expect_match(log$requests[[2]]$url, "/tod/add-pull-request-comment?reference=g%2Fp%236", fixed = TRUE)
  expect_identical(sent_data(log$requests[[2]]), list(content = "hi"))
  expect_length(server$calls, 0L)
  expect_error(
    od_add_issue_comment(145, "x", conn = wave2_conn(), user = "a", attachments = file),
    "`user` cannot be used"
  )
  expect_length(log$requests, 2L)
})

test_that("descriptions, edits and code comments use their tod operations", {
  file <- upload()
  local_fake_server()
  log <- record_uploads()
  conn <- wave2_conn()
  od_issue_set_description(145, "", conn = conn, attachments = file)
  od_pull_request_set_description(6, "d", conn = conn, attachments = file)
  od_edit_issue_comment(7, "c", conn = conn, attachments = file)
  od_edit_pull_request_comment(8, "c", conn = conn, attachments = file)
  od_add_pull_request_code_comment(6, "c", "R/a.R", 2, conn = conn, attachments = file)
  od_reply_code_comment(9, "c", conn = conn, attachments = file)
  od_set_code_comment_resolved(9, conn = conn, attachments = file)
  od_set_code_comment_resolved(9, FALSE, "why", conn = conn, attachments = file)

  paths <- vapply(log$requests, function(r) sub("^.*/tod/", "", r$url), "")
  expect_identical(paths, c(
    "edit-issue?currentProject=group%2Fproj&reference=145",
    "edit-pull-request?currentProject=group%2Fproj&reference=6",
    "edit-issue-comment?commentId=7",
    "edit-pull-request-comment?commentId=8",
    paste0(
      "add-pull-request-code-comment?currentProject=group%2Fproj&reference=6",
      "&filePath=R%2Fa.R&fromLineNumber=2&toLineNumber=2"
    ),
    "add-code-comment-reply?commentId=9",
    "resolve-code-comment?commentId=9",
    "unresolve-code-comment?commentId=9"
  ))
  expect_identical(sent_data(log$requests[[1]]), list(description = ""))
  expect_identical(sent_data(log$requests[[8]]), list(content = "why"))
})

test_that("reviews with attachments go to the same update id", {
  file <- upload()
  server <- local_fake_server(function(method, endpoint, query, body) list(list(id = 55L)))
  log <- record_uploads()
  od_approve_pull_request(6, conn = wave2_conn(), update_id = 55, attachments = file)
  od_request_pull_request_changes(
    6, conn = wave2_conn(), summary = "s", update_id = 55, attachments = file
  )
  expect_match(log$requests[[1]]$url, "/tod/approve-pull-request?updateId=55", fixed = TRUE)
  expect_match(log$requests[[2]]$url, "/tod/request-changes-on-pull-request?updateId=55", fixed = TRUE)
  expect_false("POST" %in% vapply(server$calls, `[[`, "", "method"))
})

test_that("create issue with attachments sends names, fields and options", {
  file <- upload()
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (endpoint == "/projects/42/iterations") list(list(id = 17L, name = "v1"))
  })
  testthat::local_mocked_bindings(
    od_resolve_project_id = function(project = NULL, conn = NULL) "42"
  )
  log <- record_uploads('"done"')
  out <- od_create_issue(
    "T", fields = list(Type = "Bug", Tags = list("a"), Skip = NA),
    iteration_ids = c("17", "v2"), conn = wave2_conn(),
    confidential = TRUE, attachments = file
  )
  expect_identical(out, list(reply = "done"))
  expect_match(log$requests[[1]]$url, "/tod/create-issue?currentProject=group%2Fproj", fixed = TRUE)
  expect_identical(sent_data(log$requests[[1]]), list(
    title = "T", Type = "Bug", Tags = list("a"),
    iterations = list("v1", "v2"), confidential = TRUE
  ))
  expect_error(
    od_create_issue("T", conn = wave2_conn(), own_estimated_time = 1.5, attachments = file),
    "own_estimated_time"
  )
  expect_error(
    od_create_issue("T", fields = list(title = "x"), conn = wave2_conn(), attachments = file),
    "custom field"
  )
  expect_error(
    od_create_issue("T", iteration_ids = 99, conn = wave2_conn(), attachments = file),
    "No iteration with id 99"
  )
  expect_length(log$requests, 1L)
})

test_that("a missing attachment fails before any request", {
  server <- local_fake_server()
  log <- record_uploads()
  missing <- tempfile()
  expect_error(od_create_issue("T", conn = list(), attachments = missing), "no such file")
  expect_error(od_create_pull_request("T", "f", conn = list(), attachments = missing), "no such file")
  expect_error(od_approve_pull_request(6, conn = list(), attachments = missing), "no such file")
  expect_error(od_set_code_comment_resolved(9, conn = list(), attachments = missing), "no such file")
  expect_length(server$calls, 0L)
  expect_length(log$requests, 0L)
})
