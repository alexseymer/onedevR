test_that(".od_tod drops empty parameters and sends text as text/plain", {
  server <- local_fake_server()
  onedevr:::.od_tod(
    "log-work", query = list(a = "x", b = "", c = NULL, d = NA, e = 2L),
    body = "note", method = "POST", conn = list()
  )
  call <- server$calls[[1]]
  expect_equal(call$endpoint, "/tod/log-work")
  expect_equal(call$query, list(a = "x", e = 2L))
  expect_equal(onedevr:::.od_content_type(call$body), "text/plain")
  expect_equal(onedevr:::.od_content_type(list(a = 1)), "application/json")
})

test_that(".od_post_value keeps arrays and scalars apart", {
  server <- local_fake_server()
  onedevr:::.od_post_value(1, "issue", "/confidential", TRUE, conn = list())
  onedevr:::.od_post_value(1, "issue", "/iterations", 5L, conn = list(), array = TRUE)
  encode <- function(i) rawToChar(onedevr:::.od_encode_body(server$calls[[i]]$body))
  expect_equal(encode(1), "true")
  expect_equal(encode(2), "[5]")
})

test_that("od_get_server_version calls check-version", {
  server <- local_fake_server(function(...) list(serverVersion = "17.2.11"))
  expect_equal(od_get_server_version(conn = list())$serverVersion, "17.2.11")
  expect_equal(server$calls[[1]]$endpoint, "/tod/check-version")
})

test_that("a plain-text reply that names a file stays text", {
  path <- withr::local_tempfile()
  writeLines('{"secret": 1}', path)
  local_mocked_bindings(resp_body_string = function(resp, ...) path, .package = "httr2")
  expect_identical(onedevr:::.od_parse_response_body(NULL), path)
})
