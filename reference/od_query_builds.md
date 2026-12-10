# Query OneDev builds

Not limited to the connection project: with `project = NULL` (the
default) this returns the matching builds of the whole instance. Pass
`project` (path or numeric id) to add `'"Project" is "…"'` (verified
live). An `order by ...` suffix in `query` stays outside any parentheses
added for filters.

## Usage

``` r
od_query_builds(
  query = NULL,
  status = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL,
  project = NULL,
  all_projects = FALSE
)
```

## Arguments

- query:

  character Raw OneDev build query string (see
  [`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md)
  with `kind = "build"`, or `tod build get-query-description`). Example:
  `'"Project" is "group/project" and "Number" is "#100"'`. Default:
  `NULL`.

- status:

  character Optional status filter. OneDev uses keyword criteria - pass
  `"successful"`, `"failed"`, `"cancelled"`, `"timed out"`,
  `"finished"`, `"running"`, `"waiting"`, or `"pending"` (enum spellings
  like `"SUCCESSFUL"` are accepted and mapped). Combined with `query`
  via `and`. Default: `NULL`.

- count:

  integer Maximum number of results (default `100`). OneDev returns at
  most 100 per request; larger values are fetched in several requests.

- offset:

  integer Result offset (default `0`).

- as_tibble:

  logical If `TRUE` (default via `options(onedevr.as_tibble)`), return a
  tibble via
  [`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md).
  Default: `NULL`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

- project:

  character\|numeric Project path or id. Default: `NULL`, the connection
  project; with no project in the connection, the whole instance.

- all_projects:

  logical `TRUE` lists the whole instance that the token may see; issue
  numbers are then not unique. Default: `FALSE`.

## Value

tibble\|list A tibble of builds (default), or a list when
`as_tibble = FALSE`.

## See also

Other builds:
[`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md),
[`od_check_build_spec()`](https://alexseymer.github.io/onedevR/reference/od_check_build_spec.md),
[`od_download_build_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_build_artifact.md),
[`od_download_unit_test_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_unit_test_artifact.md),
[`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md),
[`od_get_build_changes_since_success()`](https://alexseymer.github.io/onedevR/reference/od_get_build_changes_since_success.md),
[`od_get_build_code_problems()`](https://alexseymer.github.io/onedevR/reference/od_get_build_code_problems.md),
[`od_get_build_log()`](https://alexseymer.github.io/onedevR/reference/od_get_build_log.md),
[`od_get_build_params()`](https://alexseymer.github.io/onedevR/reference/od_get_build_params.md),
[`od_get_build_spec_schema()`](https://alexseymer.github.io/onedevR/reference/od_get_build_spec_schema.md),
[`od_get_build_unit_test_report()`](https://alexseymer.github.io/onedevR/reference/od_get_build_unit_test_report.md),
[`od_list_build_artifacts()`](https://alexseymer.github.io/onedevR/reference/od_list_build_artifacts.md),
[`od_promote_build()`](https://alexseymer.github.io/onedevR/reference/od_promote_build.md),
[`od_rebuild_job()`](https://alexseymer.github.io/onedevR/reference/od_rebuild_job.md),
[`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md),
[`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md),
[`od_run_job_local()`](https://alexseymer.github.io/onedevR/reference/od_run_job_local.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_query_builds(status = "successful", count = 10L)
od_query_builds(project = "group/my-project", status = "successful")
} # }
```
