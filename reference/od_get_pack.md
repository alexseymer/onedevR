# Deprecated package functions

`od_get_pack()`, `od_get_pack_blobs()` and `od_get_pack_labels()` are
deprecated since onedevr 0.11.0 and will be removed in 0.13.0. Use
[`od_get_package()`](https://alexseymer.github.io/onedevR/reference/od_get_package.md),
[`od_get_package_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_package_blobs.md)
and
[`od_get_package_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_package_labels.md).

## Usage

``` r
od_get_pack(pack_id, conn = NULL)

od_get_pack_blobs(pack_id, as_tibble = NULL, conn = NULL)

od_get_pack_labels(pack_id, as_tibble = NULL, conn = NULL)
```

## Arguments

- pack_id:

  Package id.

- conn:

  Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).

- as_tibble:

  See
  [`od_get_package_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_package_blobs.md).

## Value

See the replacement functions.

## See also

Other packages:
[`od_get_package()`](https://alexseymer.github.io/onedevR/reference/od_get_package.md),
[`od_get_package_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_package_blobs.md),
[`od_get_package_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_package_labels.md),
[`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md)
