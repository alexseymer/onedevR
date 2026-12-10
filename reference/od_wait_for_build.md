# Wait for a build to finish, following its log

Reads `GET /streaming/build-logs/{buildId}` while the build runs, hands
each log line to `callback` as it arrives and returns the final status,
as `tod build run` does after queueing a build. A failed build is a
result, not an error: check the returned status.

## Usage

``` r
od_wait_for_build(
  build,
  callback = NULL,
  timeout = 3600,
  use_internal_id = FALSE,
  conn = NULL
)
```

## Arguments

- build:

  list\|character\|numeric The build: the result of
  [`od_run_job_local()`](https://alexseymer.github.io/onedevR/reference/od_run_job_local.md)
  (or any build record with an `id`), or a UI build number (`100` or
  `"#100"`). For the internal id that
  [`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md)
  returns, set `use_internal_id = TRUE`.

- callback:

  function Called as `callback(line)` for each log line, for example
  `message`. An error in it ends the wait. Default: `NULL` (the log is
  discarded).

- timeout:

  numeric Seconds to wait in total; `Inf` for no limit. Default: `3600`.

- use_internal_id:

  logical If `TRUE`, treat a number given as `build` as the internal
  REST id. Default: `FALSE`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

character The final status: `"SUCCESSFUL"`, `"FAILED"`, `"CANCELLED"` or
`"TIMED_OUT"` (the build's own time limit). Reaching `timeout` is an
error of class `od_timeout_error`, and a log that ends without a final
status one of class `od_stream_error`.

## Details

Interrupting the wait, or reaching `timeout`, does not stop the build;
use
[`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md)
for that.

**Experimental:** not verified against a live server.

## See also

Other streaming:
[`od_chunked_foreach()`](https://alexseymer.github.io/onedevR/reference/od_chunked_foreach.md),
[`od_stream_build_log()`](https://alexseymer.github.io/onedevR/reference/od_stream_build_log.md),
[`od_stream_query_results()`](https://alexseymer.github.io/onedevR/reference/od_stream_query_results.md),
[`od_write_log_file()`](https://alexseymer.github.io/onedevR/reference/od_write_log_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
id <- od_run_job("CI", branch = "main")
status <- od_wait_for_build(id, callback = message, use_internal_id = TRUE)

status <- od_wait_for_build(od_run_job_local("CI"), callback = message)
stopifnot(status == "SUCCESSFUL")
} # }
```
