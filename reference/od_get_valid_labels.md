# List valid label names on this OneDev server

Calls `GET /~api/tod/get-valid-labels` (`tod get-valid-labels`). Useful
when choosing labels for
[`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md).

## Usage

``` r
od_get_valid_labels(conn = NULL)
```

## Arguments

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

character Label names.

## See also

Other utilities:
[`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md),
[`od_download()`](https://alexseymer.github.io/onedevR/reference/od_download.md),
[`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md),
[`od_get_server_version()`](https://alexseymer.github.io/onedevR/reference/od_get_server_version.md),
[`od_get_unix_timestamp()`](https://alexseymer.github.io/onedevR/reference/od_get_unix_timestamp.md),
[`od_paginate()`](https://alexseymer.github.io/onedevR/reference/od_paginate.md),
[`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_valid_labels()
} # }
```
