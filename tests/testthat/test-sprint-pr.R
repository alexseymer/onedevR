# Pull requests from forks (#105) and reading assignees and labels (#106).

fork_conn <- function() {
  list(
    host = "https://git.example.test",
    api_base_url = "https://git.example.test/~api",
    auth = "bearer",
    token = "t",
    insecure_ssl = FALSE,
    project_id = "42"
  )
}

# Project 42 is a fork of 7 unless `source` says otherwise.
fork_server <- function(source = list(id = 42L, path = "me/fork", forkedFromId = 7L),
                        env = parent.frame()) {
  local_fake_server(function(method, endpoint, query, body) {
    if (method == "POST") return(36L)
    switch(endpoint,
      "/projects/42" = source,
      "/projects/7" = list(id = 7L, path = "group/parent"),
      "/projects/ids/other/project" = 9L,
      "/repositories/7/default-branch" = "develop",
      "/repositories/9/default-branch" = "trunk",
      "/repositories/42/default-branch" = "main",
      "/pulls/36" = list(id = 36L, number = 6L, title = "T")
    )
  }, env = env)
}

endpoints <- function(server) vapply(server$calls, function(x) paste(x$method, x$endpoint), "")

posted <- function(server) Filter(function(x) x$method == "POST", server$calls)[[1]]$body

test_that("a pull request from a fork targets the parent and its default branch", {
  server <- fork_server()
  od_create_pull_request("T", "feature", conn = fork_conn())
  expect_identical(posted(server)$targetProjectId, 7L)
  expect_identical(posted(server)$sourceProjectId, 42L)
  expect_identical(posted(server)$targetBranch, "develop")
})

test_that("a given target branch does not keep the fork as target", {
  server <- fork_server()
  od_create_pull_request("T", "feature", "release", conn = fork_conn())
  expect_identical(posted(server)$targetProjectId, 7L)
  expect_identical(posted(server)$targetBranch, "release")
})

test_that("a project that is no fork is its own target", {
  server <- fork_server(list(id = 42L, path = "group/proj", forkedFromId = NULL))
  od_create_pull_request("T", "feature", conn = fork_conn())
  expect_identical(posted(server)$targetProjectId, 42L)
  expect_identical(posted(server)$targetBranch, "main")
})

test_that("an explicit target_project wins and the fork is not looked up", {
  server <- fork_server()
  od_create_pull_request("T", "feature", target_project = "other/project", conn = fork_conn())
  expect_identical(posted(server)$targetProjectId, 9L)
  expect_identical(posted(server)$targetBranch, "trunk")
  expect_false("GET /projects/42" %in% endpoints(server))

  server <- fork_server()
  od_create_pull_request("T", "feature", target_project = 42, conn = fork_conn())
  expect_identical(posted(server)$targetProjectId, 42L)
})

test_that("nothing is created when the target cannot be determined", {
  for (source in list(NULL, list(path = "x"), list(id = 8L), list(id = 42L, forkedFromId = "x"))) {
    server <- fork_server(source)
    expect_error(od_create_pull_request("T", "feature", "main", conn = fork_conn()), "target_project")
    expect_false(any(startsWith(endpoints(server), "POST")))
  }
  server <- fork_server()
  expect_error(od_create_pull_request("T", "f", target_project = "", conn = fork_conn()), "target_project")
  expect_length(server$calls, 0L)
})

test_that("the attachments path targets the parent of a fork", {
  server <- fork_server()
  sent <- new.env()
  httr2::local_mocked_responses(function(req) {
    sent$url <- req$url
    sent$data <- jsonlite::parse_json(rawToChar(req$body$data$data$value))
    httr2::response(
      status_code = 200L, url = req$url,
      headers = list("Content-Type" = "application/json"),
      body = charToRaw('{"number":3}')
    )
  })
  file <- withr::local_tempfile(fileext = ".png")
  writeLines("x", file)
  od_create_pull_request("T", "feature", conn = fork_conn(), attachments = file)
  expect_match(sent$url, "sourceProject=group%2Fproj&targetProject=group%2Fparent", fixed = TRUE)
  expect_identical(sent$data$targetBranch, "develop")
})

# ---- assignees and labels ----

test_that("assignees are returned with login names", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    switch(endpoint,
      "/pulls/900/assignments" = list(list(id = 1L, userId = 5L), list(id = 2L, userId = 6L)),
      "/users/5" = list(name = "alice"),
      "/users/6" = list(name = "bob")
    )
  })
  out <- od_get_pull_request_assignees(3, conn = list())
  expect_identical(out, tibble::tibble(userId = c(5L, 6L), name = c("alice", "bob")))
  expect_identical(
    od_get_pull_request_assignees(3, as_tibble = FALSE, conn = list())[[1]],
    list(id = 1L, userId = 5L, name = "alice")
  )
  expect_true(all(startsWith(endpoints(server), "GET ")))
})

test_that("an unreadable user gives NA and a warning, not another name", {
  local_fake_server(function(method, endpoint, query, body) {
    if (endpoint == "/pulls/900/assignments") return(list(list(userId = 5L), list(userId = 6L)))
    if (endpoint == "/users/5") stop("HTTP 403")
    list(name = "bob")
  })
  expect_warning(out <- od_get_pull_request_assignees(3, conn = list()), "user 5 .*403")
  expect_identical(out$name, c(NA, "bob"))
})

test_that("labels are returned with the names of their specs", {
  local_fake_server(function(method, endpoint, query, body) {
    switch(endpoint,
      "/pulls/900/labels" = list(list(id = 11L, specId = 4L), list(id = 12L, specId = 99L)),
      "/label-specs" = list(list(id = 3L, name = "bug"), list(id = 4L, name = "urgent"))
    )
  })
  out <- od_get_pull_request_labels(3, conn = list())
  expect_identical(out, tibble::tibble(specId = c(4L, 99L), name = c("urgent", NA)))
  expect_identical(
    od_get_pull_request_labels(3, as_tibble = FALSE, conn = list())[[1]],
    list(id = 11L, specId = 4L, name = "urgent")
  )
})

test_that("no assignees and no labels give empty results", {
  server <- local_fake_server(function(...) list())
  expect_identical(nrow(od_get_pull_request_assignees(3, conn = list())), 0L)
  expect_identical(nrow(od_get_pull_request_labels(3, conn = list())), 0L)
  expect_length(od_get_pull_request_labels(3, as_tibble = FALSE, conn = list()), 0L)
  expect_false("GET /label-specs" %in% endpoints(server))
})
