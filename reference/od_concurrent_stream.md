# Process a list of items

**Deprecated.** Despite the name this never used workers: the items are
processed one after the other, and `max_workers` had no effect (one and
four workers took the same time when checked live). It will be removed;
use [`lapply()`](https://rdrr.io/r/base/lapply.html) and add
[`Sys.sleep()`](https://rdrr.io/r/base/Sys.sleep.html) if the server
needs a pause between requests.

## Usage

``` r
od_concurrent_stream(items, FUN, max_workers = 4L, ..., conn = NULL)
```

## Arguments

- items:

  list\|vector Items to process.

- FUN:

  function Function to apply to each item.

- max_workers:

  integer Ignored; kept so that existing calls keep working. Must be at
  least 1. Default: `4`.

- ...:

  Additional arguments passed to `FUN` for every item.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

list Results in the same order as `items`; failed items are `od_error`
objects.

## Details

Applies `FUN` to every item. Called as `FUN(item, ..., conn = conn)`; a
failing item becomes an `od_error` object and the others are still
processed.

## See also

Other concurrent:
[`od_map_parallel()`](https://alexseymer.github.io/onedevR/reference/od_map_parallel.md),
[`od_parallel_query()`](https://alexseymer.github.io/onedevR/reference/od_parallel_query.md)

## Examples

``` r
if (FALSE) { # \dontrun{
results <- od_concurrent_stream(
  items = 1:10,
  FUN = function(issue_num, conn) od_get_issue(issue_num, conn = conn),
  conn = conn
)
} # }
```
