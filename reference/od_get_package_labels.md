# Get labels for a package

Get labels for a package

## Usage

``` r
od_get_package_labels(package_id, as_tibble = NULL, conn = NULL)
```

## Arguments

- package_id:

  Package id.

- as_tibble:

  If `TRUE` (default via `options(onedevr.as_tibble)`), return a tibble
  via
  [`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md).

- conn:

  Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).

## Value

A tibble of labels (default), or a list when `as_tibble = FALSE`.

## See also

Other packages:
[`od_get_pack()`](https://alexseymer.github.io/onedevR/reference/od_get_pack.md),
[`od_get_package()`](https://alexseymer.github.io/onedevR/reference/od_get_package.md),
[`od_get_package_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_package_blobs.md),
[`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_package_labels(1)
} # }
```
