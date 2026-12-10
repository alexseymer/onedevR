
test_that("insecure TLS warns once per session", {
  conn <- list(host = "https://git.example.test", auth = "bearer", token = "t", insecure_ssl = TRUE)
  .onedevr_env$insecure_warned <- FALSE
  withr::defer(.onedevr_env$insecure_warned <- FALSE)
  expect_warning(.od_prepare_request("GET", "https://git.example.test/~api/x", conn), "TLS certificate verification is disabled")
  expect_no_warning(.od_prepare_request("GET", "https://git.example.test/~api/x", conn))
})

test_that("secure connections do not warn", {
  conn <- list(host = "https://git.example.test", auth = "bearer", token = "t", insecure_ssl = FALSE)
  .onedevr_env$insecure_warned <- FALSE
  expect_no_warning(.od_prepare_request("GET", "https://git.example.test/~api/x", conn))
})

test_that(".od_encode_body sends raw text unchanged and everything else as JSON", {
  text <- 'He said "hi" \\ ä'
  expect_identical(rawToChar(.od_encode_body(.od_raw_text(text))), text)
  expect_identical(.od_encode_body(.od_raw_text(text)), charToRaw(enc2utf8(text)))
  # unchanged behaviour for the other bodies
  expect_identical(rawToChar(.od_encode_body(list(a = 1, b = "x"))), '{"a":1,"b":"x"}')
  expect_identical(rawToChar(.od_encode_body("x")), '"x"')
  expect_identical(rawToChar(.od_encode_body(list(17L, 18L))), "[17,18]")
})

test_that(".od_raw_text keeps a single string and has its own class", {
  x <- .od_raw_text(c("a", "b"))
  expect_s3_class(x, "od_raw_text")
  expect_identical(as.vector(unclass(x)), "a")
})
