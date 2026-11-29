# Apply a function to items

**Deprecated.** Despite the name this never ran in parallel: the items
are processed one after the other. It will be removed; use
[`lapply()`](https://rdrr.io/r/base/lapply.html) with
[`tryCatch()`](https://rdrr.io/r/base/conditions.html) if you need to
keep going after a failure.

## Usage

``` r
od_map_parallel(FUN, items = list(), ..., conn = NULL)
```

## Arguments

- FUN:

  function Function to apply to each item. Called as
  `FUN(item, ..., conn = conn)`.

- items:

  list\|vector Items to process. Each will be passed as the first
  argument to `FUN`. Default:
  [`list()`](https://rdrr.io/r/base/list.html).

- ...:

  Additional arguments passed to `FUN` for every item.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

list Results from applying `FUN` to each item, in the same order. Failed
items are `od_error` objects with a `message` field.

## Details

The function is called once per item in the list/vector with that item
and any additional arguments passed via `...`. Results maintain the same
order as input items. If a single item fails, that position in the
result list contains an `od_error` object (a list with `message`), while
the other items are still processed.

## See also

Other concurrent:
[`od_concurrent_stream()`](https://alexseymer.github.io/onedevR/reference/od_concurrent_stream.md),
[`od_parallel_query()`](https://alexseymer.github.io/onedevR/reference/od_parallel_query.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Fetch multiple issues
issues <- od_map_parallel(
  FUN = od_get_issue,
  items = c(1, 2, 3, 4, 5),
  conn = conn
)
} # }
```
