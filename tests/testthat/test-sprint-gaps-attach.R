# Editing with attachments: no text appends (as `tod`), `""` empties the text.

# One function per editor, with the item fixed and the JSON key it sends.
gap_editors <- list(
  description = list(
    function(...) od_issue_set_description(145, ...),
    function(...) od_pull_request_set_description(6, ...)
  ),
  content = list(
    function(...) od_edit_issue_comment(7, ...),
    function(...) od_edit_pull_request_comment(8, ...)
  )
)

gap_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(.local_envir = env)
  writeLines("x", path)
  path
}

# Records the JSON `data` field of every upload.
gap_uploads <- function(env = parent.frame()) {
  log <- new.env()
  log$data <- character()
  httr2::local_mocked_responses(function(req) {
    log$data <- c(log$data, rawToChar(req$body$data$data$value))
    httr2::response(
      status_code = 200L, url = req$url,
      headers = list("Content-Type" = "application/json"),
      body = charToRaw("{}")
    )
  }, env = env)
  log
}

gap_conn <- function() {
  list(
    host = "https://git.example.test",
    api_base_url = "https://git.example.test/~api",
    auth = "bearer", token = "t", insecure_ssl = FALSE
  )
}

test_that("attachments without new text send no text key", {
  file <- gap_file()
  local_fake_server()
  log <- gap_uploads()
  for (edit in unlist(gap_editors, use.names = FALSE)) {
    edit(conn = gap_conn(), attachments = file)
    edit(NULL, gap_conn(), file)
  }
  expect_identical(log$data, rep("{}", 8L))
})

test_that("with attachments, an empty or new text is sent", {
  file <- gap_file()
  local_fake_server()
  log <- gap_uploads()
  for (key in names(gap_editors)) {
    for (edit in gap_editors[[key]]) {
      log$data <- character()
      edit("", conn = gap_conn(), attachments = file)
      edit("new", gap_conn(), file)
      expect_identical(
        log$data,
        paste0('{"', key, '":', c('""', '"new"'), "}")
      )
    }
  }
})

test_that("without attachments the text is still required", {
  server <- local_fake_server()
  for (key in names(gap_editors)) {
    for (edit in gap_editors[[key]]) {
      expect_error(edit(conn = list()), key)
      expect_error(edit(conn = list(), attachments = character()), key)
    }
  }
  expect_length(server$calls, 0L)
})
