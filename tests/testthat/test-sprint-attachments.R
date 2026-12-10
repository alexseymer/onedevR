attach_conn <- function() {
  list(
    host = "https://git.example.test",
    api_base_url = "https://git.example.test/~api",
    auth = "bearer",
    token = "s3cret-token-value",
    insecure_ssl = FALSE
  )
}

# Records every request and answers with the given status and body.
record_requests <- function(status = 200L, body = '{"id":7}', env = parent.frame()) {
  log <- new.env()
  log$requests <- list()
  httr2::local_mocked_responses(function(req) {
    log$requests <- c(log$requests, list(req))
    httr2::response(
      status_code = status,
      url = req$url,
      headers = list("Content-Type" = "application/json"),
      body = charToRaw(body)
    )
  }, env = env)
  log
}

temp_file <- function(name, content = "test bytes", env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  path <- file.path(dir, name)
  writeLines(content, path)
  path
}

multipart_parts <- function(req) req$body$data

test_that("attachments are sent as a data field and one part per file", {
  first <- temp_file("shot.png")
  second <- temp_file("report.txt")
  log <- record_requests()

  out <- .od_markdown_post(
    "add-issue-comment",
    query = list(currentProject = "group/app", reference = "#5", other = NULL, empty = ""),
    content_or_data = "See ![x](attachment:shot.png)",
    attachments = c(first, second),
    conn = attach_conn()
  )

  expect_identical(out$id, 7L)
  expect_length(log$requests, 1L)
  req <- log$requests[[1]]
  expect_identical(req$method, "POST")
  expect_identical(
    req$url,
    "https://git.example.test/~api/tod/add-issue-comment?currentProject=group%2Fapp&reference=%235"
  )
  expect_identical(req$body$type, "multipart")
  parts <- multipart_parts(req)
  expect_identical(names(parts), c("data", "attachment", "attachment"))
  expect_identical(
    rawToChar(parts[[1]]$value),
    '{"content":"See ![x](attachment:shot.png)"}'
  )
  expect_identical(parts[[2]]$name, .od_attachment_name(first))
  expect_identical(parts[[3]]$name, .od_attachment_name(second))
  expect_identical(parts[[2]]$type, "application/octet-stream")
  expect_identical(parts[[3]]$path, enc2native(normalizePath(second)))
})

test_that("the bytes on the wire are what tod sends", {
  skip_if_not_installed("httpuv")
  path <- temp_file("my report.txt", "file content here")
  log <- record_requests()
  .od_markdown_post(
    "add-issue-comment", content_or_data = "hello", attachments = path,
    conn = attach_conn()
  )

  sent <- httr2::req_dry_run(log$requests[[1]], quiet = TRUE)
  body <- rawToChar(sent$body)
  expect_match(sent$headers[["content-type"]], "^multipart/form-data; boundary=")
  expect_match(body, 'name="data"\r\n\r\n{"content":"hello"}\r\n', fixed = TRUE)
  expect_match(
    body,
    paste0('name="attachment"; filename="', .od_attachment_name(path), '"'),
    fixed = TRUE
  )
  expect_match(body, "Content-Type: application/octet-stream", fixed = TRUE)
  expect_match(body, "file content here", fixed = TRUE)
  expect_lt(regexpr('name="data"', body), regexpr('name="attachment"', body))
})

test_that("the filename is the query-escaped path, as Go's url.QueryEscape()", {
  expect_identical(
    .od_attachment_name("/tmp/a b+c%20 [x].png"),
    "%2Ftmp%2Fa+b%2Bc%2520+%5Bx%5D.png"
  )
  expect_identical(.od_attachment_name("A-z_0.9~"), "A-z_0.9~")
  expect_identical(.od_attachment_name("ä.png"), "%C3%A4.png")
})

test_that("a relative path keeps its spelling in the filename", {
  dir <- withr::local_tempdir()
  withr::local_dir(dir)
  writeLines("x", "a.txt")
  log <- record_requests()
  .od_markdown_post("add-code-comment-reply", attachments = "./a.txt", conn = attach_conn())
  expect_identical(multipart_parts(log$requests[[1]])[[2]]$name, ".%2Fa.txt")
})

test_that("a duplicate path is uploaded once", {
  first <- temp_file("a.txt")
  second <- temp_file("b.txt")
  log <- record_requests()
  .od_markdown_post(
    "add-issue-comment", content_or_data = "x",
    attachments = c(first, second, first), conn = attach_conn()
  )
  parts <- multipart_parts(log$requests[[1]])
  expect_identical(names(parts), c("data", "attachment", "attachment"))
  expect_identical(
    unname(vapply(parts[-1], function(p) p$name, character(1))),
    c(.od_attachment_name(first), .od_attachment_name(second))
  )
})

test_that("the data field takes a payload list, or is an empty object", {
  path <- temp_file("a.txt")
  log <- record_requests()
  .od_markdown_post(
    "edit-issue",
    content_or_data = list(description = "", labels = list("bug"), title = NULL),
    attachments = path, conn = attach_conn()
  )
  .od_markdown_post("resolve-code-comment", content_or_data = "", attachments = path, conn = attach_conn())
  .od_markdown_post("approve-pull-request", attachments = path, conn = attach_conn())

  sent <- vapply(
    log$requests,
    function(req) rawToChar(multipart_parts(req)$data$value),
    character(1)
  )
  expect_identical(sent, c('{"description":"","labels":["bug"]}', "{}", "{}"))
})

test_that("without attachments the request is the plain one of tod", {
  log <- record_requests()
  conn <- attach_conn()
  .od_markdown_post("add-issue-comment", content_or_data = "plain \"text\"", conn = conn)
  .od_markdown_post("edit-issue", content_or_data = list(title = "t"), attachments = character(), conn = conn)
  .od_markdown_post("resolve-code-comment", query = list(commentId = 3), conn = conn)

  text <- log$requests[[1]]
  expect_identical(text$method, "POST")
  expect_identical(text$headers[["Content-Type"]], "text/plain")
  expect_identical(rawToChar(text$body$data), "plain \"text\"")
  expect_identical(log$requests[[2]]$headers[["Content-Type"]], "application/json")
  expect_identical(rawToChar(log$requests[[2]]$body$data), '{"title":"t"}')
  expect_identical(
    log$requests[[3]]$url,
    "https://git.example.test/~api/tod/resolve-code-comment?commentId=3"
  )
  expect_identical(log$requests[[3]]$headers[["Content-Type"]], "text/plain")
})

test_that("a missing file or a directory fails before any request", {
  path <- temp_file("a.txt")
  dir <- withr::local_tempdir()
  log <- record_requests()
  post <- function(attachments) {
    .od_markdown_post(
      "add-issue-comment", content_or_data = "x",
      attachments = attachments, conn = attach_conn()
    )
  }
  expect_error(post(c(path, file.path(dir, "nope.png"))), "no such file: .*nope\\.png")
  expect_error(post(c(path, dir)), "must be a regular file, not a directory")
  for (bad in list(NA_character_, "", 1L, list(path))) {
    expect_error(post(bad), "character vector of file paths")
  }
  expect_length(log$requests, 0L)
})

test_that("invalid payloads are rejected", {
  path <- temp_file("a.txt")
  log <- record_requests()
  for (bad in list(c("a", "b"), NA_character_, list("unnamed"), 1)) {
    expect_error(
      .od_markdown_post("edit-issue", content_or_data = bad, attachments = path, conn = attach_conn()),
      "must be a"
    )
  }
  expect_length(log$requests, 0L)
})

test_that("HTTP errors keep their class and never show the token", {
  path <- temp_file("a.txt")
  record_requests(status = 413L, body = '{"message":"upload too large"}')
  err <- tryCatch(
    .od_markdown_post("add-issue-comment", attachments = path, conn = attach_conn()),
    od_http_error = function(e) e
  )
  expect_s3_class(err, "od_http_error")
  expect_identical(err$status, 413L)
  expect_identical(err$method, "POST")
  expect_match(conditionMessage(err), "upload too large")
  shown <- paste(c(conditionMessage(err), format(err), err$url), collapse = " ")
  expect_false(grepl("s3cret-token-value", shown, fixed = TRUE))
})

test_that("HTTP 404 gets the server version hint", {
  path <- temp_file("a.txt")
  record_requests(status = 404L, body = "")
  expect_error(
    .od_markdown_post("add-issue-comment", attachments = path, conn = attach_conn()),
    "od_get_server_version",
    class = "od_http_error"
  )
})
