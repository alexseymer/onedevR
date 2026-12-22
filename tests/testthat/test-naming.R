# Naming rules for the exported functions (decided 2026-12-21).
#
#   R1  od_<verb>_<rest>, or od_<object>_(set|add|remove)_<field> with object
#       `issue` or `pull_request`; the verb comes from a fixed list.
#   R2  the first word of the Rd title agrees with the verb of the name.
#   R3  the HTTP method agrees with the verb (reads only read, deletes delete).
#   R4  `resolve`/`unresolve` never change state.
#   Deprecated aliases (renames, see CONTRIBUTING.md) are skipped by R1-R4.
#
# Every exception is data with a reason. A stale exception (the function no
# longer exists, or no longer needs it) fails the test, so exceptions leave
# together with the rename that makes them unnecessary.

.naming_verbs <- c(
  "get", "list", "query", "create", "add", "edit", "set", "delete", "remove",
  "link", "unlink", "resolve", "unresolve", "download", "checkout", "run",
  "cancel", "rebuild", "promote", "approve", "request", "merge", "discard",
  "log", "wait", "stream", "ensure", "check", "enable", "disable", "clear",
  "with", "map", "parallel", "batch", "chunked", "concurrent", "paginate",
  "connection", "whoami", "write", "as"
)

.naming_objects <- c("issue", "pull_request")
.naming_object_verbs <- c("set", "add", "remove")

# R1 exceptions: name, verb (the verb the later rules use; NA = none), reason.
.naming_form_exceptions <- data.frame(
  name = c(
    "od_whoami", "od_request", "od_download", "od_connection", "od_paginate",
    "od_reply_code_comment", "od_issue_transition_state"
  ),
  verb = c(
    NA, "request", "download", NA, "paginate",
    "reply", NA
  ),
  reason = c(
    "verb without a rest: a pure query for the current login",
    "verb without a rest: the low-level request function, name kept from the first release",
    "verb without a rest: downloads one markdown-referenced resource",
    "noun without a verb: constructor of the connection object",
    "verb without a rest: generic pager over any list/query helper",
    "verb `reply` is not on the list: no other function replies to anything",
    "object-first form with `transition`, which is not set/add/remove"
  ),
  stringsAsFactors = FALSE
)

# R2: first words of the Rd title that agree with a verb. Verbs that are not
# listed (utility verbs such as with, map, batch) have no title rule.
.naming_title_words <- list(
  get = c("Get", "Fetch", "Read", "List"),
  list = "List",
  query = "Query",
  create = "Create",
  add = "Add",
  edit = "Edit",
  set = "Set",
  delete = "Delete",
  remove = "Remove",
  link = "Link",
  unlink = c("Unlink", "Remove"),
  resolve = "Resolve",
  unresolve = c("Unresolve", "Resolve"),
  download = "Download",
  checkout = "Check",
  run = "Run",
  cancel = "Cancel",
  rebuild = "Rebuild",
  promote = "Promote",
  approve = "Approve",
  request = "Request",
  merge = "Merge",
  discard = "Discard",
  log = "Log",
  wait = "Wait",
  stream = "Stream",
  ensure = c("Ensure", "Create"),
  check = c("Check", "Validate"),
  enable = "Enable",
  disable = "Disable",
  clear = "Clear",
  paginate = "Paginate",
  write = "Write",
  reply = "Reply"
)

.naming_title_exceptions <- data.frame(
  name = c(
    "od_get_issue_field_specs", "od_get_issue_link_names", "od_get_unix_timestamp",
    "od_list_projects", "od_request",
    "od_pull_request_remove_assignee", "od_pull_request_remove_reviewer",
    "od_pull_request_remove_label", "od_pull_request_set_auto_merge",
    "od_issue_set_confidential"
  ),
  reason = c(
    "title is a noun phrase (\"Issue fields a project accepts\")",
    "title is a noun phrase (\"Names of the issue links the server offers\")",
    "converts a datetime locally and asks the server; title says \"Convert\"",
    "title says \"Query\" for a list function (duplicate of od_query_projects)",
    "title is \"Low-level OneDev REST request\"",
    "shares one Rd page with the add function: title is \"Add or remove ...\"",
    "shares one Rd page with the add function: title is \"Add or remove ...\"",
    "shares one Rd page with the add function: title is \"Add or remove ...\"",
    "title is \"Enable or disable auto-merge ...\"",
    "title is \"Make an issue confidential or public\""
  ),
  stringsAsFactors = FALSE
)

# R3/R4: functions that legitimately break the method-versus-verb rule.
.naming_method_exceptions <- data.frame(
  name = character(),
  reason = character(),
  stringsAsFactors = FALSE
)

# Deprecated aliases keep their old name for two minor versions (see
# CONTRIBUTING.md). They are skipped by R1-R4 and must be exactly this set.
.naming_deprecated_aliases <- c(
  "od_get_pack", "od_get_pack_blobs", "od_get_pack_labels",
  "od_resolve_code_comment", "od_unresolve_code_comment"
)

# ---- helpers ---------------------------------------------------------------

.naming_is_deprecated <- function(name) {
  fn <- get(name, envir = asNamespace("onedevr"))
  is.function(fn) && ".od_deprecated" %in% all.names(body(fn))
}

# Exported od_* functions that follow the rules (deprecated aliases excluded).
.naming_exports <- function() {
  ex <- sort(getNamespaceExports("onedevr"))
  ex <- ex[grepl("^od_", ex)]
  ex[!vapply(ex, .naming_is_deprecated, logical(1))]
}

# Split a name into form and verb. `ok` is FALSE for names outside both forms.
.naming_parse <- function(name) {
  obj <- paste(.naming_objects, collapse = "|")
  m <- regmatches(name, regexec(
    paste0("^od_(", obj, ")_(set|add|remove)_(.+)$"), name
  ))[[1]]
  if (length(m)) {
    return(list(ok = TRUE, form = "object-first", verb = m[[3]], object = m[[2]]))
  }
  m <- regmatches(name, regexec("^od_([a-z]+)_(.+)$", name))[[1]]
  if (length(m) && m[[2]] %in% .naming_verbs) {
    return(list(ok = TRUE, form = "verb-first", verb = m[[2]], object = NA_character_))
  }
  list(ok = FALSE, form = NA_character_, verb = NA_character_, object = NA_character_)
}

# The verb that rules R2-R4 use: from the name, or from the exceptions table.
.naming_verb_of <- function(name, form_exceptions = .naming_form_exceptions) {
  if (name %in% form_exceptions$name) {
    return(form_exceptions$verb[form_exceptions$name == name])
  }
  p <- .naming_parse(name)
  if (p$ok) p$verb else NA_character_
}

# TRUE when the first word of `title` agrees with the verb of `name`.
.naming_title_agrees <- function(name, title, verb, title_exceptions) {
  if (name %in% title_exceptions) return(TRUE)
  if (is.na(verb) || is.null(.naming_title_words[[verb]])) return(TRUE)
  first <- sub("[[:space:]].*$", "", trimws(title))
  first %in% .naming_title_words[[verb]]
}

# Read titles of all aliases: installed help database, or man/ as a fallback
# (devtools::test() loads the sources without installing help).
.naming_titles <- function() {
  title_of <- function(rd) {
    trimws(paste(as.character(tools:::.Rd_get_title(rd)), collapse = " "))
  }
  alias_of <- function(rd) tools:::.Rd_get_metadata(rd, "alias")
  db <- try(tools::Rd_db("onedevr"), silent = TRUE)
  if (inherits(db, "try-error")) {
    dir <- testthat::test_path("..", "..", "man")
    files <- if (dir.exists(dir)) list.files(dir, "\\.Rd$", full.names = TRUE) else character()
    if (!length(files)) return(db)
    db <- lapply(files, function(f) suppressWarnings(tools::parse_Rd(f)))
  }
  out <- character()
  for (rd in db) {
    al <- alias_of(rd)
    if (length(al)) out[al] <- title_of(rd)
  }
  out
}

# Method literals and writing helpers. `internal_writers` are the internal
# functions whose own body names a write method or that change data via GET.
.naming_write_literals <- c("POST", "PUT", "PATCH", "DELETE")

.naming_body_text <- function(fn) paste(deparse(body(fn)), collapse = "\n")

.naming_literals <- function(fn) {
  txt <- .naming_body_text(fn)
  hits <- regmatches(txt, gregexpr('"(POST|PUT|PATCH|DELETE)"', txt))[[1]]
  unique(gsub('"', "", hits))
}

# Exported functions that are generic transports: calling them says nothing
# about the method, because the method is an argument.
.naming_transport <- c("od_request", "od_paginate", "od_download")

# Direct facts per function: write-method literals and data-changing tod GETs.
.naming_direct <- function(fn) {
  list(
    literals = .naming_literals(fn),
    tod_write = grepl("changes_data = TRUE", .naming_body_text(fn), fixed = TRUE),
    calls = unique(all.names(body(fn)))
  )
}

# For every function in the namespace: the methods it can use, following calls
# to other package functions to any depth (transitive closure).
.naming_internal_writers <- function(ns) {
  nm <- setdiff(ls(ns, all.names = TRUE), .naming_transport)
  fns <- Filter(is.function, mget(nm, envir = ns))
  direct <- lapply(fns, .naming_direct)
  methods <- lapply(direct, function(d) {
    c(d$literals, if (d$tod_write) "GET-write")
  })
  repeat {
    changed <- FALSE
    for (n in names(direct)) {
      callees <- intersect(direct[[n]]$calls, names(direct))
      callees <- setdiff(callees, n)
      new <- unique(c(methods[[n]], unlist(methods[callees], use.names = FALSE)))
      if (length(new) != length(methods[[n]])) {
        methods[[n]] <- new
        changed <- TRUE
      }
    }
    if (!changed) break
  }
  methods
}

# What a function does over HTTP, including what its helpers do. `closure` is
# the result of `.naming_internal_writers()`.
.naming_http <- function(fn, closure) {
  d <- .naming_direct(fn)
  callees <- intersect(d$calls, names(closure))
  methods <- unique(c(
    d$literals, if (d$tod_write) "GET-write",
    unlist(closure[callees], use.names = FALSE)
  ))
  list(
    literals = d$literals,
    writes = length(methods) > 0L,
    methods = methods
  )
}

# Violations of R3 for one function; character(0) when it is fine.
.naming_method_problem <- function(verb, http) {
  if (is.na(verb)) return(character())
  if (verb %in% c("get", "list", "query", "resolve", "unresolve") && http$writes) {
    return(paste0(verb, " must only GET but uses ", paste(http$methods, collapse = "/")))
  }
  if (verb %in% c("delete", "remove", "unlink")) {
    if (any(c("PUT", "PATCH") %in% http$methods)) {
      return(paste0(verb, " may only use DELETE or POST but uses ",
                    paste(http$methods, collapse = "/")))
    }
    if (!http$writes) {
      return(paste0(verb, " must DELETE or POST but never writes"))
    }
  }
  character()
}

.naming_ns <- function() asNamespace("onedevr")

# ---- R1: form of the name --------------------------------------------------

test_that("R1: every od_ export is od_<verb>_<rest> or od_<object>_(set|add|remove)_<field>", {
  ex <- .naming_exports()
  expect_gt(length(ex), 100L)
  bad <- ex[!vapply(ex, function(n) .naming_parse(n)$ok, logical(1))]
  bad <- setdiff(bad, .naming_form_exceptions$name)
  expect_equal(bad, character(0))
})

test_that("R1: the form exceptions are real, necessary and explained", {
  ex <- .naming_exports()
  tab <- .naming_form_exceptions
  expect_true(all(nzchar(tab$reason)))
  expect_false(anyDuplicated(tab$name) > 0L)
  expect_equal(setdiff(tab$name, ex), character(0))
  # an exception is stale as soon as the name follows the rule
  stale <- tab$name[vapply(tab$name, function(n) .naming_parse(n)$ok, logical(1))]
  expect_equal(stale, character(0))
})

test_that("R1: the parser accepts both forms and rejects others", {
  expect_equal(.naming_parse("od_get_issue")$verb, "get")
  expect_equal(.naming_parse("od_issue_set_title")$form, "object-first")
  expect_equal(.naming_parse("od_pull_request_add_label")$verb, "add")
  expect_false(.naming_parse("od_frobnicate_issue")$ok)
  expect_false(.naming_parse("od_issue_get_title")$ok)
  expect_false(.naming_parse("od_whoami")$ok)
})

# ---- R2: title agrees with the verb ---------------------------------------

test_that("R2: the title check fails for od_add_* with a title starting with Set", {
  none <- character()
  expect_false(.naming_title_agrees("od_add_widget", "Set a widget", "add", none))
  expect_true(.naming_title_agrees("od_add_widget", "Add a widget", "add", none))
  expect_false(.naming_title_agrees("od_get_widget", "Convert a widget", "get", none))
  expect_true(.naming_title_agrees("od_get_widget", "Convert a widget", "get", "od_get_widget"))
  expect_true(.naming_title_agrees("od_map_widget", "Apply to widgets", "map", none))
})

test_that("R2: the first word of the Rd title agrees with the verb", {
  titles <- .naming_titles()
  skip_if(inherits(titles, "try-error"))
  ex <- .naming_exports()
  expect_equal(setdiff(ex, names(titles)), character(0))
  bad <- character()
  for (n in ex) {
    verb <- .naming_verb_of(n)
    if (!.naming_title_agrees(n, titles[[n]], verb, .naming_title_exceptions$name)) {
      bad <- c(bad, paste0(n, " -> ", titles[[n]]))
    }
  }
  expect_equal(bad, character(0))
})

test_that("R2: the title exceptions are real, necessary and explained", {
  titles <- .naming_titles()
  skip_if(inherits(titles, "try-error"))
  tab <- .naming_title_exceptions
  expect_true(all(nzchar(tab$reason)))
  expect_false(anyDuplicated(tab$name) > 0L)
  expect_equal(setdiff(tab$name, .naming_exports()), character(0))
  stale <- tab$name[vapply(tab$name, function(n) {
    .naming_title_agrees(n, titles[[n]], .naming_verb_of(n), character())
  }, logical(1))]
  expect_equal(stale, character(0))
})

# ---- R3: HTTP method agrees with the verb ----------------------------------

test_that("R3: get/list/query/resolve only read, delete/remove/unlink only delete or post", {
  ns <- .naming_ns()
  writers <- .naming_internal_writers(ns)
  bad <- character()
  for (n in .naming_exports()) {
    if (n %in% .naming_method_exceptions$name) next
    fn <- get(n, envir = ns)
    if (!is.function(fn)) next
    problem <- .naming_method_problem(.naming_verb_of(n), .naming_http(fn, writers))
    if (length(problem)) bad <- c(bad, paste0(n, ": ", problem))
  }
  expect_equal(bad, character(0))
})

test_that("R3: the method check catches a writing read and a read-only delete", {
  http_post <- list(literals = "POST", writes = TRUE, methods = "POST")
  http_get <- list(literals = character(), writes = FALSE, methods = character())
  http_put <- list(literals = "PUT", writes = TRUE, methods = "PUT")
  expect_length(.naming_method_problem("get", http_post), 1L)
  expect_length(.naming_method_problem("resolve", http_post), 1L)
  expect_length(.naming_method_problem("get", http_get), 0L)
  expect_length(.naming_method_problem("remove", http_get), 1L)
  expect_length(.naming_method_problem("delete", http_put), 1L)
  expect_length(.naming_method_problem("delete", http_post), 0L)
  expect_length(.naming_method_problem("add", http_post), 0L)
})

test_that("R3: the closure follows helpers of helpers and reports their real methods", {
  ns <- new.env()
  assign(".c", function() "x", ns)
  assign(".b", function() .c(), ns)
  assign(".leaf", function() httr2::req_method(req, "PUT"), ns)
  assign(".mid", function() .leaf(), ns)
  assign(".top", function() .mid(), ns)
  cl <- .naming_internal_writers(ns)
  expect_equal(cl[[".top"]], "PUT")
  expect_equal(cl[[".b"]], character())
  fn_del <- function() .top()
  http <- .naming_http(fn_del, cl)
  expect_equal(http$methods, "PUT")
  expect_length(.naming_method_problem("delete", http), 1L)
  fn_get <- function() .top()
  expect_length(.naming_method_problem("get", .naming_http(fn_get, cl)), 1L)
  fn_ok <- function() .b()
  expect_length(.naming_method_problem("get", .naming_http(fn_ok, cl)), 0L)
})

test_that("R3: the method exceptions are real, necessary and explained", {
  ns <- .naming_ns()
  writers <- .naming_internal_writers(ns)
  tab <- .naming_method_exceptions
  expect_true(all(nzchar(tab$reason)))
  expect_false(anyDuplicated(tab$name) > 0L)
  expect_equal(setdiff(tab$name, .naming_exports()), character(0))
  stale <- tab$name[vapply(tab$name, function(n) {
    length(.naming_method_problem(
      .naming_verb_of(n), .naming_http(get(n, envir = ns), writers)
    )) == 0L
  }, logical(1))]
  expect_equal(stale, character(0))
})

# ---- R4: resolve never changes state ---------------------------------------

test_that("R4: no resolve/unresolve export changes state", {
  ns <- .naming_ns()
  writers <- .naming_internal_writers(ns)
  ex <- .naming_exports()
  verbs <- vapply(ex, .naming_verb_of, character(1))
  resolvers <- ex[!is.na(verbs) & verbs %in% c("resolve", "unresolve")]
  changing <- resolvers[vapply(resolvers, function(n) {
    .naming_http(get(n, envir = ns), writers)$writes
  }, logical(1))]
  expect_equal(changing, character(0))
})

# ---- deprecated aliases ----------------------------------------------------

test_that("the deprecated aliases are exactly the documented renames", {
  all_ex <- getNamespaceExports("onedevr")
  all_ex <- all_ex[grepl("^od_", all_ex)]
  found <- sort(all_ex[vapply(all_ex, .naming_is_deprecated, logical(1))])
  expect_equal(found, sort(.naming_deprecated_aliases))
})
