test_that("estimates are given in hours and sent in minutes", {
  server <- local_fake_server()
  od_issue_set_own_estimated_time(145, 1.5, conn = list())
  od_issue_set_own_estimated_time(145, 0, conn = list())
  expect_equal(vapply(server$calls, function(x) x$body, integer(1)), c(90L, 0L))
  expect_equal(onedevr:::.od_estimate_minutes(2), 120L)
  expect_equal(onedevr:::.od_estimate_minutes(0.25), 15L)
  for (bad in list(-1, NA, "2", c(1, 2), Inf, 0.001, NULL)) {
    expect_error(onedevr:::.od_estimate_minutes(bad), "number of hours")
  }
})

test_that("set_labels sends the whole set in one call, also when empty", {
  server <- local_fake_server()
  od_pull_request_set_labels(3, c("a", "b", "a"), conn = list())
  od_pull_request_set_labels(3, character(0), conn = list())
  expect_equal(server$calls[[1]]$endpoint, "/tod/edit-pull-request")
  encode <- function(i) rawToChar(onedevr:::.od_encode_body(server$calls[[i]]$body))
  expect_equal(encode(1), '{"labels":["a","b"]}')
  expect_equal(encode(2), '{"labels":[]}')
  expect_error(od_pull_request_set_labels(3, NULL, conn = list()), "required")
  expect_error(od_pull_request_set_labels(3, NA_character_, conn = list()), "label names")
})
