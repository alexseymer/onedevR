#' Build a per-item error result
#'
#' Failed items in the mapping helpers are returned as a list with
#' `error = TRUE` (kept for backward compatibility), `message` and, when given,
#' `item`, classed as `od_error`. Test with `inherits(x, "od_error")`.
#'
#' @param e {condition} The caught condition.
#' @param item Optional input item that failed.
#' @return {list} Classed as `od_error`.
#' @noRd
.od_error_item <- function(e, item = NULL) {
  out <- list(error = TRUE, message = conditionMessage(e))
  if (!is.null(item)) {
    out$item <- item
  }
  structure(out, class = "od_error")
}

#' Warn that a "parallel" helper never ran in parallel
#'
#' Versions up to 0.7.6 evaluated every item with `future::sequential`, so
#' `od_parallel_query()`, `od_map_parallel()` and `od_concurrent_stream()` ran
#' one item after the other, and `max_workers` had no effect (verified live:
#' one and four workers took the same time).
#'
#' @param fn {character} Name of the deprecated function.
#' @param replacement {character} What to use instead.
#' @noRd
.od_deprecated_parallel <- function(fn, replacement) {
  .Deprecated(
    msg = paste0(
      "`", fn, "()` is deprecated and will be removed. It never ran in parallel: ",
      "every item was processed one after the other. ", replacement
    )
  )
}

#' Run multiple queries
#'
#' **Deprecated.** Despite the name this never ran in parallel: the queries are
#' executed one after the other. It will be removed; call the query functions
#' directly, for example with [lapply()].
#'
#' Each query spec is a list containing a function name and its arguments. A
#' query that fails does not stop the others.
#'
#' @param queries {list} List of query specifications. Each element should be
#'   a list with `fn` (function name as string) and named arguments for that
#'   function. Example: `list(list(fn = "od_query_issues", state = "Open"),
#'   list(fn = "od_query_builds", status = "successful"))`. Default: `list()`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#'
#' @return {list} A list of results in the same order as the input queries.
#'   If a query fails, an `od_error` object (see `inherits()`) is returned in its position.
#' @family concurrent
#' @examples
#' \dontrun{
#' results <- od_parallel_query(
#'   queries = list(
#'     list(fn = "od_query_issues", state = "Open", count = 50L),
#'     list(fn = "od_query_issues", state = "Closed", count = 50L),
#'     list(fn = "od_query_builds", status = "successful")
#'   ),
#'   conn = conn
#' )
#' }
#' @export
od_parallel_query <- function(queries = list(), conn = NULL) {
  conn <- .od_conn(conn)

  # Validate queries
  if (!is.list(queries) || length(queries) == 0) {
    return(list())
  }

  .od_deprecated_parallel(
    "od_parallel_query",
    "Call the query functions directly, for example with `lapply()`."
  )
  .od_sequential_queries(queries, conn)
}

#' Apply a function to items
#'
#' **Deprecated.** Despite the name this never ran in parallel: the items are
#' processed one after the other. It will be removed; use [lapply()] with
#' `tryCatch()` if you need to keep going after a failure.
#'
#' The function is called once per item in the list/vector with that item and
#' any additional arguments passed via `...`. Results maintain the same order as
#' input items. If a single item fails, that position in the result list contains
#' an `od_error` object (a list with `message`), while the other items are still
#' processed.
#'
#' @param FUN {function} Function to apply to each item. Called as
#'   `FUN(item, ..., conn = conn)`.
#' @param items {list|vector} Items to process. Each will be passed as the
#'   first argument to `FUN`. Default: `list()`.
#' @param ... Additional arguments passed to `FUN` for every item.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#'
#' @return {list} Results from applying `FUN` to each item, in the same order.
#'   Failed items are `od_error` objects with a `message` field.
#' @family concurrent
#' @examples
#' \dontrun{
#' # Fetch multiple issues
#' issues <- od_map_parallel(
#'   FUN = od_get_issue,
#'   items = c(1, 2, 3, 4, 5),
#'   conn = conn
#' )
#' }
#' @export
od_map_parallel <- function(FUN, items = list(), ..., conn = NULL) {
  conn <- .od_conn(conn)

  # Validate inputs
  if (!is.function(FUN)) {
    stop("`FUN` must be a function.", call. = FALSE)
  }

  if (length(items) == 0) {
    return(list())
  }

  # Convert single values to list
  if (!is.list(items)) {
    items <- as.list(items)
  }

  .od_deprecated_parallel(
    "od_map_parallel",
    "Use `lapply()` over the items; wrap the call in `tryCatch()` to keep going after a failure."
  )
  .od_sequential_map(FUN, items, ..., conn = conn)
}

#' Process a list of items
#'
#' **Deprecated.** Despite the name this never used workers: the items are
#' processed one after the other, and `max_workers` had no effect (one and four
#' workers took the same time when checked live). It will be removed; use
#' [lapply()] and add [Sys.sleep()] if the server needs a pause between requests.
#'
#' Applies `FUN` to every item. Called as `FUN(item, ..., conn = conn)`; a
#' failing item becomes an `od_error` object and the others are still processed.
#'
#' @param items {list|vector} Items to process.
#' @param FUN {function} Function to apply to each item.
#' @param max_workers {integer} Ignored; kept so that existing calls keep working.
#'   Must be at least 1. Default: `4`.
#' @param ... Additional arguments passed to `FUN` for every item.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#'
#' @return {list} Results in the same order as `items`; failed items are
#'   `od_error` objects.
#' @family concurrent
#' @examples
#' \dontrun{
#' results <- od_concurrent_stream(
#'   items = 1:10,
#'   FUN = function(issue_num, conn) od_get_issue(issue_num, conn = conn),
#'   conn = conn
#' )
#' }
#' @export
od_concurrent_stream <- function(
  items,
  FUN,
  max_workers = 4L,
  ...,
  conn = NULL
) {
  conn <- .od_conn(conn)

  # Validate inputs
  if (!is.function(FUN)) {
    stop("`FUN` must be a function.", call. = FALSE)
  }

  if (length(items) == 0) {
    return(list())
  }

  max_workers <- as.integer(max_workers[1])
  if (max_workers < 1) {
    stop("`max_workers` must be at least 1.", call. = FALSE)
  }

  # Convert single values to list
  if (!is.list(items)) {
    items <- as.list(items)
  }

  .od_deprecated_parallel(
    "od_concurrent_stream",
    "`max_workers` had no effect; use `lapply()` over the items."
  )
  .od_sequential_map(FUN, items, ..., conn = conn)
}

#' Sequential query execution
#' @noRd
.od_sequential_queries <- function(queries, conn) {
  lapply(queries, function(query_spec) {
    tryCatch(
      {
        fn_name <- query_spec$fn
        fn_args <- query_spec[names(query_spec) != "fn"]
        fn_args$conn <- conn

        fn <- getNamespace("onedevr")[[fn_name]]
        if (is.null(fn) || !is.function(fn)) {
          stop(paste0("Function '", fn_name, "' not found in onedevr"), call. = FALSE)
        }

        do.call(fn, fn_args)
      },
      error = function(e) {
        .od_error_item(e)
      }
    )
  })
}

#' Sequential map execution
#' @noRd
.od_sequential_map <- function(FUN, items, ..., conn) {
  dots <- list(...)
  lapply(items, function(item) {
    tryCatch(
      {
        call_args <- c(list(item), dots, list(conn = conn))
        do.call(FUN, call_args)
      },
      error = function(e) {
        .od_error_item(e, item = item)
      }
    )
  })
}
