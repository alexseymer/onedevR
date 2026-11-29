# The helpers od_parallel_query(), od_map_parallel() and od_concurrent_stream()
# never ran in parallel (every item was evaluated one after the other,
# max_workers had no effect). They are deprecated; they still work.

test_that("the three helpers announce their deprecation", {
  expect_warning(od_map_parallel(function(x, ...) x, items = list(1), conn = list()), class = "deprecatedWarning")
  expect_warning(od_concurrent_stream(list(1), function(x, ...) x, conn = list()), class = "deprecatedWarning")
  expect_warning(
    od_parallel_query(list(list(fn = "od_no_such_function")), conn = list()),
    class = "deprecatedWarning"
  )
  expect_warning(
    od_map_parallel(function(x, ...) x, items = list(1), conn = list()),
    "never ran in parallel"
  )
})

test_that("empty input returns an empty list without a warning", {
  expect_no_warning(expect_equal(od_parallel_query(queries = list(), conn = list()), list()))
  expect_no_warning(expect_equal(od_map_parallel(function(x, ...) x, items = list(), conn = list()), list()))
  expect_no_warning(expect_equal(od_concurrent_stream(items = list(), FUN = function(x, ...) x, conn = list()), list()))
})

test_that("od_map_parallel keeps the order, converts a vector and passes arguments and conn", {
  seen <- NULL
  FUN <- function(x, add = 0, conn = NULL) {
    seen <<- conn
    x * 10 + add
  }
  out <- suppressWarnings(od_map_parallel(FUN, items = c(3, 1, 2), add = 1, conn = list(host = "h")))
  expect_equal(unlist(out), c(31, 11, 21))
  expect_equal(seen$host, "h")
})

test_that("od_map_parallel requires FUN to be a function", {
  expect_error(od_map_parallel("not a function", items = list(1), conn = list()), "`FUN` must be a function")
})

test_that("a failing item becomes an od_error and the others still run", {
  FUN <- function(x, ...) {
    if (x == 2) stop("boom")
    x
  }
  result <- suppressWarnings(od_map_parallel(FUN, items = list(1, 2, 3), conn = list()))
  expect_false(inherits(result[[1]], "od_error"))
  expect_true(inherits(result[[2]], "od_error"))
  expect_true(result[[2]]$error)
  expect_match(result[[2]]$message, "boom")
  expect_equal(result[[2]]$item, 2)
  expect_equal(result[[3]], 3)
})

test_that("od_concurrent_stream validates input and ignores max_workers", {
  expect_error(od_concurrent_stream(list(1), "x", conn = list()), "`FUN` must be a function")
  expect_error(od_concurrent_stream(list(1), function(x, ...) x, max_workers = 0, conn = list()), "at least 1")
  FUN <- function(x, ...) x^2
  one <- suppressWarnings(od_concurrent_stream(1:5, FUN, max_workers = 1, conn = list()))
  many <- suppressWarnings(od_concurrent_stream(1:5, FUN, max_workers = 4, conn = list()))
  expect_equal(unlist(one), c(1, 4, 9, 16, 25))
  expect_identical(one, many)
})

test_that("od_concurrent_stream passes extra arguments, handles many items and keeps failures", {
  FUN <- function(x, p, conn = NULL) {
    if (x == 7) stop("seven")
    x + p
  }
  out <- suppressWarnings(od_concurrent_stream(1:30, FUN, p = 100, conn = list()))
  expect_length(out, 30)
  expect_equal(out[[1]], 101)
  expect_true(inherits(out[[7]], "od_error"))
  expect_equal(out[[30]], 130)
})

test_that("od_parallel_query reports an unknown function per query and keeps the order", {
  result <- suppressWarnings(od_parallel_query(
    list(list(fn = "od_no_such_function"), list(fn = "od_also_missing")),
    conn = list()
  ))
  expect_length(result, 2)
  expect_true(all(vapply(result, inherits, NA, what = "od_error")))
  expect_match(result[[1]]$message, "od_no_such_function")
  expect_match(result[[2]]$message, "od_also_missing")
})

test_that("od_parallel_query calls the named function with its arguments and conn", {
  skip_if_not(utils::packageVersion("testthat") >= "3.2.0")
  testthat::local_mocked_bindings(
    od_query_issues = function(...) list(args = list(...)),
    .package = "onedevr"
  )
  conn <- list(host = "h")
  out <- suppressWarnings(od_parallel_query(
    list(list(fn = "od_query_issues", state = "Open", count = 5L)),
    conn = conn
  ))
  expect_equal(out[[1]]$args$state, "Open")
  expect_equal(out[[1]]$args$count, 5L)
  expect_equal(out[[1]]$args$conn$host, "h")
})

test_that(".od_sequential_map processes items in order and keeps failures", {
  FUN <- function(x, conn = NULL) {
    if (x == 2) stop("Test error for x=2")
    list(id = x)
  }
  result <- onedevr:::.od_sequential_map(FUN, items = list(1, 2, 3), conn = list())
  expect_equal(length(result), 3)
  expect_equal(result[[1]]$id, 1)
  expect_true(result[[2]]$error)
  expect_match(result[[2]]$message, "Test error")
  expect_equal(result[[3]]$id, 3)
})
