# Promote a build to a new status/environment

**Availability:** the OneDev instance used to verify this package does
not list `POST /builds/{buildId}/promotions` in its REST API description
(`/~api/help`), so this function can fail with HTTP 404 or 405 on other
instances too. It is not verified against a live server; such a failure
carries a hint.

## Usage

``` r
od_promote_build(build_number, status, conn = NULL, use_internal_id = FALSE)
```

## Arguments

- build_number:

  UI build number (`100` or `"#100"`).

- status:

  Target promotion status name (e.g., `"staging"`, `"production"`).

- conn:

  Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).

- use_internal_id:

  If `TRUE`, treat `build_number` as the internal REST id.

## Value

Parsed API response.

## Details

Transitions a build to a new promotion status (e.g., "staging",
"production").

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
[`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
[`od_rebuild_job()`](https://alexseymer.github.io/onedevR/reference/od_rebuild_job.md),
[`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md),
[`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md),
[`od_run_job_local()`](https://alexseymer.github.io/onedevR/reference/od_run_job_local.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_promote_build(100, status = "production")
} # }
```
