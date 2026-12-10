test_that(".od_list_query parenthesises the body and keeps order by outside", {
  expect_equal(.od_list_query("", character()), "")
  expect_equal(.od_list_query('"Type" is "Bug"', character()), '"Type" is "Bug"')
  expect_equal(
    .od_list_query('"Type" is "Bug"', '"State" is "Open"'),
    '("Type" is "Bug") and "State" is "Open"'
  )
  expect_equal(
    .od_list_query(
      '"Type" is "Bug" order by "Number" desc',
      c('"State" is "Open"', '"Project" is "g/p"')
    ),
    '("Type" is "Bug") and "State" is "Open" and "Project" is "g/p" order by "Number" desc'
  )
  expect_equal(
    .od_list_query('order by "Number" asc', '"State" is "Open"'),
    '"State" is "Open" order by "Number" asc'
  )
  expect_equal(
    .od_list_query("~x~ ORDER BY \"Submit Date\" desc", "open"),
    '(~x~) and open ORDER BY "Submit Date" desc'
  )
})

test_that("od_query_issues combines state, project and order by", {
  server <- local_fake_server(function(...) list())

  od_query_issues(
    query = '"Type" is "Bug" order by "Number" desc',
    state = "Open",
    project = "group/proj",
    conn = list()
  )
  expect_equal(
    server$calls[[1]]$query$query,
    '("Type" is "Bug") and "State" is "Open" and "Project" is "group/proj" order by "Number" desc'
  )

  od_query_issues(project = "group/proj", conn = list(default_issue_state = ""))
  expect_equal(
    server$calls[[2]]$query$query,
    '"Project" is "group/proj"'
  )
})

test_that("od_query_pull_requests uses Target Project criterion", {
  server <- local_fake_server(function(...) list())
  od_query_pull_requests(
    query = '"Title" contains "fix"',
    status = "open",
    project = "group/proj",
    conn = list()
  )
  expect_equal(
    server$calls[[1]]$query$query,
    '("Title" contains "fix") and open and "Target Project" is "group/proj"'
  )
})

test_that("od_query_builds combines status and Project criterion", {
  server <- local_fake_server(function(...) list())
  od_query_builds(
    query = '"Job" is "CI" order by "Number" desc',
    status = "successful",
    project = "group/proj",
    conn = list()
  )
  expect_equal(
    server$calls[[1]]$query$query,
    '("Job" is "CI") and successful and "Project" is "group/proj" order by "Number" desc'
  )
})

test_that("numeric project id is resolved to a path for the list clause", {
  server <- local_fake_server(function(method, endpoint, query, body) {
    if (identical(endpoint, "/projects/42")) {
      return(list(id = 42, path = "group/from-id"))
    }
    list()
  })
  od_query_issues(project = 42, state = "Open", conn = list())
  expect_equal(server$calls[[1]]$endpoint, "/projects/42")
  expect_equal(
    server$calls[[2]]$query$query,
    '"State" is "Open" and "Project" is "group/from-id"'
  )
})

test_that("od_connection and od_get_config store ca_file", {
  ca <- withr::local_tempfile(fileext = ".pem")
  writeLines(
    c("-----BEGIN CERTIFICATE-----", "MIIB", "-----END CERTIFICATE-----"),
    ca
  )

  conn <- od_connection(
    host = "https://git.example.test",
    token = "tok",
    ca_file = ca
  )
  expect_equal(conn$ca_file, ca)

  expect_error(
    od_connection(
      host = "https://git.example.test",
      token = "tok",
      ca_file = file.path(tempdir(), "missing-onedevr-ca.pem")
    ),
    "CA certificate file not found"
  )

  withr::local_envvar(
    ONEDEV_HOST = "https://git.example.test",
    ONEDEV_API_TOKEN = "tok",
    ONEDEV_TRUST_CERTS_FILE = ca,
    ONEDEV_CURL_INSECURE = ""
  )
  cfg <- od_get_config()
  expect_equal(cfg$ca_file, ca)

  withr::local_envvar(ONEDEV_TRUST_CERTS_FILE = file.path(tempdir(), "no-such-ca.pem"))
  expect_error(od_get_config(), "CA certificate file not found")
})

test_that(".od_prepare_request applies cainfo from ca_file", {
  ca <- withr::local_tempfile(fileext = ".pem")
  writeLines(
    c("-----BEGIN CERTIFICATE-----", "MIIB", "-----END CERTIFICATE-----"),
    ca
  )
  conn <- list(
    host = "https://git.example.test",
    auth = "bearer",
    token = "t",
    ca_file = ca,
    insecure_ssl = FALSE
  )
  req <- .od_prepare_request("GET", "https://git.example.test/~api/x", conn)
  # added to the system bundle, as tod does
  expect_equal(tail(readLines(req$options$cainfo), 3), readLines(ca))

  bad <- conn
  bad$ca_file <- file.path(tempdir(), "missing-prepare-ca.pem")
  expect_error(
    .od_prepare_request("GET", "https://git.example.test/~api/x", bad),
    "CA certificate file not found"
  )
})

test_that("order by inside quoted or fuzzy text is not split off", {
  q <- onedevr:::.od_list_query
  expect_equal(q("~order by~", '"State" is "Open"'), '(~order by~) and "State" is "Open"')
  expect_equal(
    q('"Title" is "a \\" order by b" order by "Number" asc', "open"),
    '("Title" is "a \\" order by b") and open order by "Number" asc'
  )
})

test_that("project does not replace the default issue state, and count stays positional", {
  server <- local_fake_server(function(...) list())
  od_query_issues(project = "g/p", conn = list(default_issue_state = "Open"))
  expect_equal(server$calls[[1]]$query$query, '"State" is "Open" and "Project" is "g/p"')
  od_query_issues(NULL, "Open", 5L, conn = list())
  expect_equal(server$calls[[2]]$query$count, 5L)
})

