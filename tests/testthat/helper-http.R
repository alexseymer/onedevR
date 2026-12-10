# A fake server for offline tests: no resolver lookups, every request recorded.
#
#   server <- local_fake_server(function(method, endpoint, query, body) list())
#   od_something(145, conn = list())
#   expect_equal(server$calls[[1]]$endpoint, "/issues/900/x")
#
# `respond` returns the parsed reply. References resolve to `id` without a
# request; the connection project is "group/proj" (id 42).
local_fake_server <- function(respond = function(method, endpoint, query, body) NULL,
                              id = "900", env = parent.frame()) {
  server <- new.env(parent = emptyenv())
  server$calls <- list()
  testthat::local_mocked_bindings(
    od_request = function(method = "GET", endpoint, query = NULL, body = NULL, conn = NULL) {
      server$calls[[length(server$calls) + 1L]] <- list(
        method = method, endpoint = endpoint, query = query, body = body
      )
      respond(method, endpoint, query, body)
    },
    .od_resolve_number_id = function(kind, number, conn, label) id,
    .od_connection_project = function(conn) list(id = "42", path = "group/proj"),
    .package = "onedevr",
    .env = env
  )
  server
}
