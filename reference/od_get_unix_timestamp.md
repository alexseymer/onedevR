# Convert a natural-language datetime to Unix milliseconds

Calls `GET /~api/tod/get-unix-timestamp` (`tod get-unix-timestamp`). The
result is a double so millisecond values beyond 32-bit integers are
safe.

## Usage

``` r
od_get_unix_timestamp(description, conn = NULL)
```

## Arguments

- description:

  character Datetime description (e.g. `"today"`,
  `"2025-01-01 12:00:00"`).

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

numeric Unix timestamp in milliseconds (double).

## See also

Other utilities:
[`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md),
[`od_download()`](https://alexseymer.github.io/onedevR/reference/od_download.md),
[`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md),
[`od_get_server_version()`](https://alexseymer.github.io/onedevR/reference/od_get_server_version.md),
[`od_get_valid_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_valid_labels.md),
[`od_paginate()`](https://alexseymer.github.io/onedevR/reference/od_paginate.md),
[`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_unix_timestamp("today")
} # }
```
