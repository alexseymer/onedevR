# New exports are not in NAMESPACE until the coordinator runs document(); bind
# them from the package namespace so offline tests can call them.
od_get_build_code_problems <- onedevr:::od_get_build_code_problems
od_get_build_unit_test_report <- onedevr:::od_get_build_unit_test_report
od_download_unit_test_artifact <- onedevr:::od_download_unit_test_artifact
od_get_valid_labels <- onedevr:::od_get_valid_labels
od_get_unix_timestamp <- onedevr:::od_get_unix_timestamp
od_get_build_spec_schema <- onedevr:::od_get_build_spec_schema
od_check_build_spec <- onedevr:::od_check_build_spec
od_get_pull_request_patch <- onedevr:::od_get_pull_request_patch
od_get_build_changes_since_success <- onedevr:::od_get_build_changes_since_success

test_that("od_get_build_code_problems uses tod query params and match.arg", {
  server <- local_fake_server(function(...) {
    list(list(severity = "HIGH", message = "bug"))
  })
  out <- od_get_build_code_problems(
    100,
    "spotbugs",
    severity = "HIGH",
    as_tibble = FALSE,
    conn = list()
  )
  expect_equal(out[[1]]$severity, "HIGH")
  call <- server$calls[[1]]
  expect_equal(call$endpoint, "/tod/get-build-code-problems")
  expect_equal(
    call$query[c("currentProject", "reference", "reportName", "severityLevel")],
    list(
      currentProject = "group/proj",
      reference = "100",
      reportName = "spotbugs",
      severityLevel = "HIGH"
    )
  )
  expect_error(
    od_get_build_code_problems(100, "spotbugs", severity = "NOPE", conn = list()),
    "arg"
  )
})

test_that("od_get_build_unit_test_report requests report without artifactPath", {
  server <- local_fake_server(function(...) {
    list(list(name = "test_a", status = "SUCCESS"))
  })
  out <- od_get_build_unit_test_report(
    "#12",
    "jest",
    as_tibble = FALSE,
    conn = list()
  )
  expect_equal(out[[1]]$name, "test_a")
  call <- server$calls[[1]]
  expect_equal(call$endpoint, "/tod/get-build-unit-test-report")
  expect_equal(call$query$reportName, "jest")
  expect_equal(call$query$reference, "#12")
  expect_null(call$query$artifactPath)
})

test_that("od_download_unit_test_artifact writes bytes with artifactPath", {
  skip_if_not_installed("mockery")
  f <- od_download_unit_test_artifact
  mockery::stub(f, ".od_current_project", function(...) "group/proj")
  mockery::stub(
    f,
    ".od_request_raw",
    function(method, endpoint, query = NULL, ...) {
      expect_equal(method, "GET")
      expect_equal(endpoint, "/tod/get-build-unit-test-report")
      expect_equal(query$artifactPath, "output.xml")
      expect_equal(query$reportName, "jest")
      charToRaw("<xml/>")
    }
  )
  tmp <- withr::local_tempfile(fileext = ".xml")
  path <- f(5, "jest", "output.xml", tmp, conn = list())
  expect_equal(readChar(path, 20), "<xml/>")
})

test_that("od_get_valid_labels and od_get_unix_timestamp hit tod endpoints", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (identical(endpoint, "/tod/get-valid-labels")) {
      return(list("bug", "enhancement"))
    }
    if (identical(endpoint, "/tod/get-unix-timestamp")) {
      expect_equal(query$dateTimeDescription, "today")
      return(1735689600000)
    }
    NULL
  })
  expect_equal(od_get_valid_labels(conn = list()), c("bug", "enhancement"))
  ms <- od_get_unix_timestamp("today", conn = list())
  expect_type(ms, "double")
  expect_false(is.integer(ms))
  expect_equal(ms, 1735689600000)
  expect_equal(server$calls[[1]]$endpoint, "/tod/get-valid-labels")
  expect_equal(server$calls[[2]]$endpoint, "/tod/get-unix-timestamp")
})

test_that("od_get_unix_timestamp keeps millisecond values as double", {
  local_fake_server(function(...) "4102444800000")
  ms <- od_get_unix_timestamp("2100-01-01", conn = list())
  expect_type(ms, "double")
  expect_equal(ms, 4102444800000)
})

test_that("build spec text passes through and does not ask for JSON", {
  seen <- list()
  local_mocked_bindings(
    .od_request_raw = function(method, endpoint, query = NULL, body = NULL, conn = NULL,
                              accept = "*/*", timeout = 60) {
      seen[[length(seen) + 1L]] <<- list(method = method, endpoint = endpoint, query = query,
                                         accept = accept)
      charToRaw("version: 42\n")
    },
    .od_connection_project = function(conn) list(id = "42", path = "group/proj"),
    .package = "onedevr"
  )
  expect_equal(od_get_build_spec_schema(conn = list()), "version: 42\n")
  expect_equal(od_check_build_spec("version: 1\n", branch = "main", conn = list()), "version: 42\n")
  expect_equal(seen[[2]]$endpoint, "/tod/check-build-spec")
  expect_equal(seen[[2]]$query, list(project = "group/proj", branch = "main"))
  expect_equal(c(seen[[1]]$accept, seen[[2]]$accept), c("*/*", "*/*"))
})

test_that(".od_patch builds downloads URL with old-commit and new-commit", {
  skip_if_not_installed("mockery")
  captured <- new.env(parent = emptyenv())
  f <- onedevr:::.od_patch
  mockery::stub(f, ".od_request_raw", function(method, endpoint, query = NULL, ...) {
    captured$method <- method
    captured$endpoint <- endpoint
    captured$query <- query
    charToRaw("diff --git a/f b/f\n")
  })
  out <- f(
    "42",
    "aaa",
    "bbb",
    for_code_review = TRUE,
    conn = list(host = "https://git.example.test", token = "t")
  )
  expect_equal(out, "diff --git a/f b/f\n")
  expect_equal(captured$endpoint, "https://git.example.test/~downloads/projects/42/patch")
  expect_equal(captured$query$`old-commit`, "aaa")
  expect_equal(captured$query$`new-commit`, "bbb")
  expect_equal(captured$query$`for-code-review`, "true")
})

test_that("od_get_pull_request_patch uses patch info commits", {
  skip_if_not_installed("mockery")
  server <- local_fake_server(function(method, endpoint, query, body) {
    expect_equal(endpoint, "/tod/get-pull-request-patch-info")
    expect_equal(query$reference, "7")
    list(projectId = "42", oldCommitHash = "oldsha", newCommitHash = "newsha")
  })
  f <- od_get_pull_request_patch
  mockery::stub(
    f,
    ".od_patch",
    function(project_id, old, new, for_code_review = NULL, conn = NULL) {
      expect_equal(project_id, "42")
      expect_equal(old, "oldsha")
      expect_equal(new, "newsha")
      expect_true(isTRUE(for_code_review))
      "patch-body"
    }
  )
  expect_equal(f(7, for_code_review = TRUE, conn = list()), "patch-body")
  expect_equal(length(server$calls), 1L)
})

test_that("od_get_build_changes_since_success composes get-build, previous, patch", {
  skip_if_not_installed("mockery")
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (identical(endpoint, "/tod/get-build")) {
      return(list(projectId = 42, commitHash = "newsha"))
    }
    if (identical(endpoint, "/tod/get-previous-successful-similar-build")) {
      return(list(commitHash = "oldsha", number = 99))
    }
    NULL
  })
  f <- od_get_build_changes_since_success
  mockery::stub(
    f,
    ".od_patch",
    function(project_id, old, new, for_code_review = NULL, conn = NULL) {
      expect_equal(as.character(project_id), "42")
      expect_equal(old, "oldsha")
      expect_equal(new, "newsha")
      expect_null(for_code_review)
      "changes"
    }
  )
  expect_equal(f(100, conn = list()), "changes")
  expect_equal(
    vapply(server$calls, function(c) c$endpoint, character(1)),
    c("/tod/get-build", "/tod/get-previous-successful-similar-build")
  )
})

test_that("od_get_build_changes_since_success errors when no previous build", {
  local_fake_server(function(method, endpoint, query, body) {
    if (identical(endpoint, "/tod/get-build")) {
      return(list(projectId = 42, commitHash = "newsha"))
    }
    if (identical(endpoint, "/tod/get-previous-successful-similar-build")) {
      return(NULL)
    }
    NULL
  })
  expect_error(
    od_get_build_changes_since_success(100, conn = list()),
    "No previous successful similar build"
  )
})
