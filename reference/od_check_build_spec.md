# Validate and upgrade a build-spec YAML document

Posts the YAML as `text/plain` to `POST /~api/tod/check-build-spec`
(`tod build check-spec`). Returns the validated (and possibly upgraded)
YAML; writing it back to disk is the caller's job.

## Usage

``` r
od_check_build_spec(content, branch, project = NULL, conn = NULL)
```

## Arguments

- content:

  character Build-spec YAML text.

- branch:

  character Branch name used for validation context.

- project:

  character Project path; defaults to the connection project. Default:
  `NULL`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

character Validated YAML text.

## See also

Other builds:
[`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md),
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
[`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
[`od_rebuild_job()`](https://alexseymer.github.io/onedevR/reference/od_rebuild_job.md),
[`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md),
[`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md),
[`od_run_job_local()`](https://alexseymer.github.io/onedevR/reference/od_run_job_local.md)

## Examples

``` r
if (FALSE) { # \dontrun{
yaml <- paste(readLines(".onedev-buildspec.yml"), collapse = "\n")
upgraded <- od_check_build_spec(yaml, branch = "main")
writeLines(upgraded, ".onedev-buildspec.yml")
} # }
```
